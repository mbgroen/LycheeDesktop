#!/usr/bin/env python3
"""Settings: the Control Centre of Lychee Desktop.

The window is QML (qml/Main.qml). Settings that need root go through our
helpers in /usr/libexec/lychee (lychee-system, lychee-access, lychee-time,
lychee-interface), which use raspi-config, so Raspberry Pi OS stays in charge
of how a setting is made. Screens are set with wlr-randr and kept with kanshi.
"""

import json
import re
import shutil
import socket
import subprocess
import sys
from pathlib import Path

from PySide6.QtCore import QLocale, QObject, QProcess, Property, QTimer, Signal, Slot

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))   # shared with Pi Lab

from lychee_app import Theme, _, load_window, make_app, pi_model, run_helper   # noqa: E402
from interfaces import Connections                                              # noqa: E402

CONFIG = Path.home() / ".config" / "lychee"

# The themes of the shell (shell/Theme.qml): name and the colours of its swatch.
THEMES = [
    {"name": "Lychee", "accent": "#B8304F", "soft": "#FBE4EA", "hill": "#7E2E4A"},
    {"name": "Blueberry", "accent": "#3559C7", "soft": "#E1E8FA", "hill": "#33406E"},
    {"name": "Kiwi", "accent": "#11806A", "soft": "#DDEFEA", "hill": "#2C5D4A"},
]

# Languages offered first: those Raspberry Pi OS itself is translated into.
LANGUAGES = ["en_GB", "en_US", "nl_NL", "de_DE", "fr_FR", "es_ES", "it_IT", "pt_PT", "pt_BR",
             "pl_PL", "sv_SE", "da_DK", "nb_NO", "fi_FI", "cs_CZ", "hu_HU", "ru_RU", "uk_UA",
             "tr_TR", "el_GR", "ja_JP", "ko_KR", "zh_CN", "zh_TW"]

# Resolutions to choose from when no screen is connected (for VNC).
VIRTUAL_SIZES = ["1280x720", "1600x900", "1920x1080", "2560x1440"]


def run(*args, timeout=5):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=timeout).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def raspi_get(name):
    return run("raspi-config", "nonint", "get_" + name)


class System(QObject):
    """Name, login, start, language, keyboard, Wi-Fi country, time zone, access."""
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)          # a message to show after a change that worked

    def __init__(self):
        super().__init__()
        self._state = {}
        self._busy = ""
        self._lists = None
        self.refresh()

    @Slot()
    def refresh(self):
        keyboard = {}
        try:
            for line in Path("/etc/default/keyboard").read_text().splitlines():
                key, _sep, value = line.partition("=")
                keyboard[key.strip()] = value.strip().strip('"')
        except OSError:
            pass
        lang = ""
        try:
            m = re.search(r'^LANG=(\S+)', Path("/etc/default/locale").read_text(), re.M)
            lang = m.group(1).strip('"') if m else ""
        except OSError:
            pass
        self._state = {
            "hostname": socket.gethostname(),
            "autologin": raspi_get("autologin") == "0",
            "desktop": raspi_get("boot_cli") == "1",
            "splash": raspi_get("boot_splash") == "0",
            "language": lang,
            "keyboard": keyboard.get("XKBLAYOUT", "us"),
            "country": raspi_get("wifi_country"),
            "timezone": run("timedatectl", "show", "-p", "Timezone", "--value"),
            "ssh": run("systemctl", "is-active", "ssh") == "active",
            "vnc": run("systemctl", "is-active", "wayvnc") == "active",
        }
        self.changed.emit()

    # -- lists to choose from, read once when first needed ---------------------
    def _read_lists(self):
        if self._lists is not None:
            return self._lists
        languages = []
        try:
            supported = {l.split()[0] for l in Path("/usr/share/i18n/SUPPORTED").read_text().splitlines()
                         if l.endswith(" UTF-8")}
        except OSError:
            supported = set()
        for code in LANGUAGES + sorted(c.split(".")[0] for c in supported):
            value = code + ".UTF-8"
            if value not in supported or any(l["value"] == value for l in languages):
                continue
            loc = QLocale(code)
            name = loc.nativeLanguageName()
            name = name[:1].upper() + name[1:]
            territory = loc.nativeTerritoryName()
            languages.append({"value": value, "label": f"{name} ({territory})" if territory else name})
        keyboards = []
        try:
            text = Path("/usr/share/X11/xkb/rules/evdev.lst").read_text()
            block = text.split("! layout", 1)[1].split("\n!", 1)[0]
            for line in block.strip().splitlines():
                code, _sep, label = line.strip().partition(" ")
                keyboards.append({"value": code, "label": label.strip()})
        except (OSError, IndexError):
            pass
        keyboards.sort(key=lambda k: k["label"].lower())
        countries = []
        try:
            for line in Path("/usr/share/zoneinfo/iso3166.tab").read_text().splitlines():
                if line and not line.startswith("#"):
                    code, _sep, label = line.partition("\t")
                    countries.append({"value": code, "label": label})
        except OSError:
            pass
        countries.sort(key=lambda c: c["label"])
        zones = [{"value": z, "label": z.replace("_", " ")}
                 for z in run("timedatectl", "list-timezones").splitlines()]
        self._lists = {"languages": languages, "keyboards": keyboards,
                       "countries": countries, "zones": zones}
        return self._lists

    @Slot(str, result="QVariantList")
    def choices(self, kind):
        return self._read_lists().get(kind, [])

    # -- changing ---------------------------------------------------------------
    def _helper(self, key, args, message=""):
        if self._busy:
            return
        self._busy = key
        self.changed.emit()

        def done(ok, err):
            self._busy = ""
            if ok:
                if message:
                    self.done.emit(message)
            else:
                self.failed.emit(_("That did not work: %s") % err)
            self.refresh()

        run_helper(self, args, done)

    @Slot(str)
    def setHostname(self, name):
        name = name.strip()
        if name and name != self._state.get("hostname"):
            self._helper("hostname", ["lychee-system", "hostname", name],
                         _("The new name is used everywhere after a restart."))

    @Slot(bool)
    def setAutologin(self, on):
        self._helper("autologin", ["lychee-system", "login", "automatic" if on else "password"])

    @Slot(bool)
    def setDesktop(self, on):
        self._helper("desktop", ["lychee-system", "start", "desktop" if on else "console"],
                     _("This works from the next start."))

    @Slot(bool)
    def setSplash(self, on):
        self._helper("splash", ["lychee-system", "splash", "on" if on else "off"])

    @Slot(str)
    def setLanguage(self, value):
        if value and value != self._state.get("language"):
            self._helper("language", ["lychee-system", "language", value],
                         _("Log out and in again to see the new language."))

    @Slot(str)
    def setKeyboard(self, value):
        if value and value != self._state.get("keyboard"):
            self._helper("keyboard", ["lychee-system", "keyboard", value],
                         _("Log out and in again to use the new keyboard layout."))

    @Slot(str)
    def setCountry(self, value):
        if value and value != self._state.get("country"):
            self._helper("country", ["lychee-system", "wifi-country", value])

    @Slot(str)
    def setTimezone(self, value):
        if value and value != self._state.get("timezone"):
            self._helper("timezone", ["lychee-time", "zone", value])

    @Slot(str, bool)
    def setAccess(self, service, on):
        if service in ("ssh", "vnc"):
            self._helper(service, ["lychee-access", service, "on" if on else "off"])

    state = Property("QVariantMap", lambda self: self._state, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)


class Look(QObject):
    """The theme of the whole desktop. The shell watches ~/.config/lychee/theme
    and applies a new theme everywhere (shell, windows, apps)."""
    changed = Signal()

    def __init__(self):
        super().__init__()
        self._file = CONFIG / "theme"
        self._timer = QTimer(self, interval=1500, timeout=self._read)
        self._name = ""
        self._read()
        self._timer.start()

    def _read(self):
        try:
            name = self._file.read_text().strip()
        except OSError:
            name = "Lychee"
        if name != self._name:
            self._name = name
            self.changed.emit()

    @Slot(str)
    def choose(self, name):
        if any(t["name"] == name for t in THEMES):
            CONFIG.mkdir(parents=True, exist_ok=True)
            self._file.write_text(name + "\n")
            self._read()

    themes = Property("QVariantList", lambda self: THEMES, constant=True)
    name = Property(str, lambda self: self._name, notify=changed)


class Screens(QObject):
    """Screens through wlr-randr. A change is kept in the kanshi settings, one
    profile per set of connected screens, so it comes back after a restart."""
    changed = Signal()
    failed = Signal(str)

    def __init__(self):
        super().__init__()
        self._outputs = []
        self._store = CONFIG / "screens.json"
        self.refresh()

    @Slot()
    def refresh(self):
        try:
            data = json.loads(run("wlr-randr", "--json") or "[]")
        except ValueError:
            data = []
        outputs = []
        for o in data:
            if not o.get("enabled", True):
                continue
            virtual = o["name"].startswith(("NOOP", "HEADLESS"))
            current = next((m for m in o.get("modes", []) if m.get("current")), None)
            size = f"{current['width']}x{current['height']}" if current else ""
            modes, seen = [], set()
            for m in o.get("modes", []):
                label = f"{m['width']} × {m['height']}"
                if label in seen:
                    continue    # the same size at another refresh rate: keep the first (highest)
                seen.add(label)
                modes.append({"value": f"{m['width']}x{m['height']}@{m['refresh']:.3f}",
                              "label": label + (" ★" if m.get("preferred") else "")})
            if virtual:
                modes = [{"value": s, "label": s.replace("x", " × ")} for s in VIRTUAL_SIZES]
                current_value = size
            else:
                current_value = (f"{current['width']}x{current['height']}@{current['refresh']:.3f}"
                                 if current else "")
            name = " ".join(x for x in (o.get("make"), o.get("model")) if x and x != "Unknown")
            outputs.append({
                "name": o["name"], "virtual": virtual,
                "title": _("No screen connected") if virtual else (name or o["name"]),
                "mode": current_value, "modes": modes,
                "scale": round(o.get("scale", 1.0), 2), "transform": o.get("transform", "normal"),
                "x": o.get("position", {}).get("x", 0), "y": o.get("position", {}).get("y", 0),
            })
        self._outputs = outputs
        self.changed.emit()

    def _apply(self, name, *args):
        result = subprocess.run(["wlr-randr", "--output", name, *args], capture_output=True, text=True)
        if result.returncode != 0:
            self.failed.emit(_("That did not work: %s") % (result.stderr.strip() or _("unknown error")))
        self.refresh()
        self._keep()

    @Slot(str, str)
    def setMode(self, name, value):
        out = next((o for o in self._outputs if o["name"] == name), None)
        if out is None:
            return
        if out["virtual"]:
            if value in VIRTUAL_SIZES:
                self._apply(name, "--custom-mode", value)
        elif re.fullmatch(r"\d+x\d+@[\d.]+", value):
            self._apply(name, "--mode", value + "Hz")

    @Slot(str, float)
    def setScale(self, name, scale):
        if 0.5 <= scale <= 3:
            self._apply(name, "--scale", "%g" % scale)

    @Slot(str, str)
    def setTransform(self, name, transform):
        if transform in ("normal", "90", "180", "270"):
            self._apply(name, "--transform", transform)

    def _keep(self):
        """Writes the kanshi settings: every set of screens we have seen, as it was last set."""
        try:
            store = json.loads(self._store.read_text())
        except (OSError, ValueError):
            store = {}
        key = ",".join(sorted(o["name"] for o in self._outputs))
        store[key] = [{k: o[k] for k in ("name", "virtual", "mode", "scale", "transform", "x", "y")}
                      for o in self._outputs]
        CONFIG.mkdir(parents=True, exist_ok=True)
        self._store.write_text(json.dumps(store, indent=2))
        lines = ["# Written by Lychee Settings; changes here are overwritten.", ""]
        for outputs in store.values():
            lines.append("profile {")
            for o in outputs:
                mode = ("--custom " + o["mode"]) if o["virtual"] else (o["mode"] + "Hz")
                lines.append(f'    output "{o["name"]}" enable mode {mode} position {o["x"]},{o["y"]}'
                             f' scale {o["scale"]:g} transform {o["transform"]}')
            lines += ["}", ""]
        conf = Path.home() / ".config" / "kanshi" / "config"
        conf.parent.mkdir(parents=True, exist_ok=True)
        conf.write_text("\n".join(lines))
        # kanshi reads its settings again, or starts when it was not running
        QProcess.startDetached("sh", ["-c", "pkill -HUP -x kanshi || exec kanshi >/dev/null 2>&1"])

    outputs = Property("QVariantList", lambda self: self._outputs, notify=changed)


class About(QObject):
    """What this Pi is: model, memory, storage, versions, address."""
    def __init__(self):
        super().__init__()
        mem = 0
        try:
            m = re.search(r"MemTotal:\s+(\d+)", Path("/proc/meminfo").read_text())
            mem = int(m.group(1)) * 1024 if m else 0
        except OSError:
            pass
        disk = shutil.disk_usage("/")
        loc = QLocale()
        issue = ""
        try:
            issue = Path("/etc/rpi-issue").read_text().splitlines()[0].replace("Raspberry Pi reference ", "")
        except (OSError, IndexError):
            pass
        os_name = run("sh", "-c", ". /etc/os-release; echo $PRETTY_NAME")
        version = run("dpkg-query", "-W", "-f", "${Version}", "lychee-desktop")
        self._rows = [
            {"label": _("Model"), "value": pi_model()},
            {"label": _("Memory"), "value": loc.formattedDataSize(mem, 0, QLocale.DataSizeTraditionalFormat)},
            {"label": _("Storage"), "value": _("%s free of %s") % (
                loc.formattedDataSize(disk.free, 1, QLocale.DataSizeTraditionalFormat),
                loc.formattedDataSize(disk.total, 1, QLocale.DataSizeTraditionalFormat))},
            {"label": _("System"), "value": "Raspberry Pi OS Lite" + (" · " + issue if issue else "")
                                              + (" · " + os_name if os_name else "")},
            {"label": "Lychee Desktop", "value": version or _("development version")},
            {"label": _("Network address"), "value": run("hostname", "-I").split(" ")[0] or "—"},
        ]

    rows = Property("QVariantList", lambda self: self._rows, constant=True)


def main():
    app = make_app("Settings", "lychee-settings", HERE / "settings.svg")
    pages = ("appearance", "screens", "system", "region", "access", "interfaces", "about")
    start = next((a[2:] for a in sys.argv if a[2:] in pages), "appearance")   # e.g. --screens
    engine = load_window(app, HERE / "qml" / "Main.qml", {
        "theme": Theme(), "look": Look(), "system": System(), "screens": Screens(),
        "interfaces": Connections(), "about": About(), "startPage": start,
    })
    return app.exec() if engine else 1


if __name__ == "__main__":
    sys.exit(main())

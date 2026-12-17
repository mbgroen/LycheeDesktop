#!/usr/bin/env python3
"""Settings: the Control Centre of Lychee Desktop.

The window is QML (qml/Main.qml). Settings that need root go through our
helpers in /usr/libexec/lychee (lychee-system, lychee-access, lychee-time), which
use raspi-config, so Raspberry Pi OS stays in charge of how a setting is made.
Screens are set with wlr-randr and kept with kanshi; mouse and keyboard go into
the labwc settings through session/lychee-labwc.
"""

import json
import os
import pty
import re
import select
import shutil
import socket
import subprocess
import sys
import threading
import time
from pathlib import Path

from PySide6.QtCore import QLocale, QObject, QProcess, Property, QTimer, Signal, Slot

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))   # shared with Pi Lab

from lychee_app import IS_PI5, Theme, _, load_window, make_app, pi_model, run_helper   # noqa: E402
from boot import Boot   # noqa: E402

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

# Pictures for the background: the Raspberry Pi ones and your own.
WALLPAPER_DIRS = [Path("/usr/share/rpd-wallpaper"), Path.home() / "Pictures"]
PICTURE_TYPES = (".png", ".jpg", ".jpeg", ".webp")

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
        # Your language: chosen on the login screen (kept by AccountsService), or the Pi's
        m = re.search(r'"(.*)"', run("busctl", "get-property", "org.freedesktop.Accounts",
                                     f"/org/freedesktop/Accounts/User{os.getuid()}",
                                     "org.freedesktop.Accounts.User", "Language"))
        lang = m.group(1) if m else ""
        if not lang:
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

    # -- your password ---------------------------------------------------------
    passwordDone = Signal(bool, str)     # worked, message

    @Slot(str, str)
    def changePassword(self, current, new):
        """Runs passwd as you, so it asks for the current password like it
        always does. The passwords only go to passwd, never to a file."""
        if self._busy:
            return
        if len(new) < 8:
            self.passwordDone.emit(False, _("Use at least 8 characters."))
            return
        self._busy = "password"
        self.changed.emit()

        def work():
            ok, message = change_password(current, new)
            self._busy = ""
            self.changed.emit()
            self.passwordDone.emit(ok, message)
        threading.Thread(target=work, daemon=True).start()

    state = Property("QVariantMap", lambda self: self._state, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)


def change_password(current, new):
    """Talks to passwd through a terminal, as a person would. Returns (worked, message).

    passwd asks for the current password, the new one and the new one again.
    When it does not like the new password it says why and asks again; then
    we stop and show the reason instead of waiting."""
    pid, fd = pty.fork()
    if pid == 0:
        os.environ["LC_ALL"] = "C"          # English prompts, so we can recognise them
        os.execvp("passwd", ["passwd"])
    output = ""
    fresh = ""            # what passwd said since our last answer
    asked_new = False
    gave_up = False
    deadline = time.monotonic() + 30
    try:
        while time.monotonic() < deadline:
            ready, _w, _x = select.select([fd], [], [], 0.5)
            if not ready:
                continue
            try:
                chunk = os.read(fd, 1024)
            except OSError:
                break
            if not chunk:
                break
            text = chunk.decode(errors="replace")
            output += text
            fresh += text
            # only a new question counts, not the line passwd prints after an answer
            prompt = fresh.rstrip().splitlines()[-1].lower() if fresh.strip() else ""
            if not prompt.endswith(":"):
                continue
            fresh = ""
            if "current" in prompt:
                answer = current
            elif "retype" in prompt:
                answer = new
            elif "new" in prompt and not asked_new:
                answer, asked_new = new, True
            else:                          # asked again: the new password was refused
                gave_up = True
                break
            time.sleep(0.3)               # let passwd switch off echo first, or it drops what we type
            os.write(fd, answer.encode() + b"\n")
    finally:
        if gave_up:
            try:
                os.kill(pid, 15)
            except OSError:
                pass
        os.close(fd)
        _pid, status = os.waitpid(pid, 0)
    if not gave_up and os.waitstatus_to_exitcode(status) == 0:
        return True, _("Your password is changed.")
    text = output.lower()
    if "authentication token manipulation" in text or "authentication failure" in text:
        return False, _("The current password is not right.")
    if "unchanged" in text or "must be different" in text:
        return False, _("The new password is the same as the current one.")
    if "too similar" in text or "case changes only" in text or "palindrome" in text or "rotated" in text:
        return False, _("The new password looks too much like the current one.")
    if "do not match" in text or "mismatch" in text:
        return False, _("The two new passwords are not the same.")
    if "short" in text or "simple" in text or "bad password" in text or "dictionary" in text:
        return False, _("This password is too easy to guess. Try a longer one.")
    return False, _("The password was not changed.")


class Look(QObject):
    """The theme of the whole desktop. The shell watches ~/.config/lychee/theme
    and applies a new theme everywhere (shell, windows, apps)."""
    changed = Signal()

    def __init__(self):
        super().__init__()
        self._file = CONFIG / "theme"
        self._timer = QTimer(self, interval=1500, timeout=self._read)
        self._name = ""
        self._last_wallpaper = None
        self._read()
        self._timer.start()

    def _read(self):
        try:
            name = self._file.read_text().strip()
        except OSError:
            name = "Lychee"
        wallpaper = self._wallpaper()
        if name != self._name or wallpaper != self._last_wallpaper:
            self._name, self._last_wallpaper = name, wallpaper
            self.changed.emit()

    @Slot(str)
    def choose(self, name):
        if any(t["name"] == name for t in THEMES):
            CONFIG.mkdir(parents=True, exist_ok=True)
            self._file.write_text(name + "\n")
            self._read()

    # -- the background: the landscape of the theme, or a picture ---------------
    def _wallpaper(self):
        try:
            return (CONFIG / "wallpaper").read_text().strip()
        except OSError:
            return ""

    @Slot(result="QVariantList")
    def pictures(self):
        found = []
        for folder in WALLPAPER_DIRS:
            try:
                files = sorted(folder.iterdir(), key=lambda f: f.name.lower())
            except OSError:
                continue
            found += [str(f) for f in files if f.suffix.lower() in PICTURE_TYPES and f.is_file()
                      and f.name != "raspberry-pi-logo.png"]   # only a logo, not a background
        return found[:80]

    @Slot(str)
    def setWallpaper(self, path):
        """An empty path means the landscape of the theme. The shell watches this file."""
        if path and not (Path(path).is_file() and Path(path).suffix.lower() in PICTURE_TYPES):
            return
        CONFIG.mkdir(parents=True, exist_ok=True)
        (CONFIG / "wallpaper").write_text(path + "\n")
        self.changed.emit()

    themes = Property("QVariantList", lambda self: THEMES, constant=True)
    name = Property(str, lambda self: self._name, notify=changed)
    wallpaper = Property(str, _wallpaper, notify=changed)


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


class Input(QObject):
    """Mouse, touchpad and keyboard. Kept in ~/.config/lychee/input.json;
    lychee-labwc puts them in the labwc settings and labwc applies them at once."""
    changed = Signal()

    def __init__(self):
        super().__init__()
        self._file = CONFIG / "input.json"
        try:
            self._values = json.loads(self._file.read_text())
        except (OSError, ValueError):
            self._values = {}
        self._timer = QTimer(self, singleShot=True, interval=300, timeout=self._write)

    @Slot(str, "QVariant")
    def set(self, key, value):
        self._values[key] = value
        self.changed.emit()
        self._timer.start()      # a slider sends many values: write once it stops

    def _write(self):
        CONFIG.mkdir(parents=True, exist_ok=True)
        self._file.write_text(json.dumps(self._values, indent=2))
        helper = HERE.parent.parent / "session" / "lychee-labwc"
        QProcess.startDetached("python3", [str(helper), "--apply"])

    values = Property("QVariantMap", lambda self: self._values, notify=changed)


class Lock(QObject):
    """Turning the screen off and locking when idle, and locking after an
    automatic login. Kept in ~/.config/lychee/lock.json; the shell
    (shell/LockScreen.qml) watches that file and applies a change at once."""
    changed = Signal()
    DEFAULTS = {"blank": 10,          # minutes without use before the screen turns off; 0 = never
                "lock": 0,            # minutes before locking; 0 = when the screen turns off, -1 = never
                "lockAtStart": False}  # lock right after an automatic login

    def __init__(self):
        super().__init__()
        self._file = CONFIG / "lock.json"
        try:
            saved = json.loads(self._file.read_text())
        except (OSError, ValueError):
            saved = {}
        self._values = dict(self.DEFAULTS)
        self._values.update({k: v for k, v in saved.items()
                             if k in self.DEFAULTS and type(v) is type(self.DEFAULTS[k])})

    @Slot(str, "QVariant")
    def set(self, key, value):
        if key not in self.DEFAULTS:
            return
        self._values[key] = type(self.DEFAULTS[key])(value)
        self.changed.emit()
        CONFIG.mkdir(parents=True, exist_ok=True)
        self._file.write_text(json.dumps(self._values, indent=2))

    values = Property("QVariantMap", lambda self: self._values, notify=changed)


class Performance(QObject):
    """What raspi-config offers under Performance Options for this model:
    the USB current limit on a Pi 5, a case fan on a GPIO pin on a Pi 4."""
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)

    def __init__(self):
        super().__init__()
        self._busy = ""
        self._state = {}
        self.refresh()

    @Slot()
    def refresh(self):
        self._state = {
            "pi5": IS_PI5,
            "usbUnlimited": raspi_get("usb_current") == "0",
            "fan": raspi_get("fan") == "0",
            "fanGpio": int(raspi_get("fan_gpio") or 14),
            "fanTemp": int(raspi_get("fan_temp") or 80),
            "temp": self._temp(),
        }
        self.changed.emit()

    @staticmethod
    def _temp():
        try:
            return round(int(Path("/sys/class/thermal/thermal_zone0/temp").read_text()) / 1000)
        except (OSError, ValueError):
            return 0

    def _helper(self, key, args):
        if self._busy:
            return
        self._busy = key
        self.changed.emit()

        def done(ok, err):
            self._busy = ""
            if ok:
                self.done.emit(_("This works after a restart."))
            else:
                self.failed.emit(_("That did not work: %s") % err)
            self.refresh()
        run_helper(self, args, done)

    @Slot(bool)
    def setUsbUnlimited(self, on):
        self._helper("usb", ["lychee-system", "usb-current", "unlimited" if on else "limited"])

    @Slot(bool, int, int)
    def setFan(self, on, gpio, temp):
        self._helper("fan", ["lychee-system", "fan", "off"] if not on
                     else ["lychee-system", "fan", str(gpio), str(temp)])

    state = Property("QVariantMap", lambda self: self._state, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)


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
    pages = ("appearance", "screens", "input", "system", "region", "access", "performance", "boot", "about")
    start = next((a[2:] for a in sys.argv if a[2:] in pages), "appearance")   # e.g. --screens
    engine = load_window(app, HERE / "qml" / "Main.qml", {
        "theme": Theme(), "look": Look(), "system": System(), "screens": Screens(),
        "input": Input(), "lock": Lock(), "performance": Performance(), "boot": Boot(), "about": About(),
        "startPage": start,
    })
    return app.exec() if engine else 1


if __name__ == "__main__":
    sys.exit(main())

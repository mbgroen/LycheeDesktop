#!/usr/bin/env python3
"""Settings: the Control Centre of Lychee Desktop.

The window is QML (qml/Main.qml). Settings that need root go through our
helpers in /usr/libexec/lychee (lychee-system, lychee-access, lychee-time), which
use raspi-config on a Pi, so Raspberry Pi OS stays in charge of how a setting is made, and
lychee-config (the Debian way) on another computer.
Screens are set with wlr-randr and kept with kanshi (apps/common/screens.py); mouse, keyboard and
keyboard shortcuts go into the labwc settings through session/lychee-labwc;
printers are CUPS, managed through the helper lychee-printers; shared folders are
Samba, through lychee-share (sharing.py).
"""

import csv
import io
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

from PySide6.QtCore import (QCoreApplication, QDateTime, QFileSystemWatcher, QLocale, QObject, QProcess, QProcessEnvironment, Property, Qt, QTimer,
                            Signal, Slot)

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))   # shared with Pi Lab

import screens   # noqa: E402
import themes   # noqa: E402
from accessibility import Accessibility   # noqa: E402
from hardware import computer   # noqa: E402
from lychee_app import HELPERS, Computer, Theme, _, forgets_changes, on_stick, formats, load_window, locale_hour12, make_app, run_helper, run_app   # noqa: E402
from battery import Battery   # noqa: E402
from boot import Boot   # noqa: E402
from devices import BluetoothDevices, Sound   # noqa: E402
from defaults import APPS, DefaultApps   # noqa: E402
from filewindow import FileWindow   # noqa: E402
from firewall import Firewall   # noqa: E402
from sharing import Sharing   # noqa: E402
from themeeditor import ThemeEditor   # noqa: E402
from vpn import Vpn   # noqa: E402
from wifi import Wifi   # noqa: E402

CONFIG = Path.home() / ".config" / "lychee"

# The themes with their landscape, for the pictures to choose from.
def theme_list(table, own=False):
    return [{"name": name, "accent": colours["accent"], "scene": colours, "own": own} for name, colours in table.items()]


THEMES = theme_list(themes.THEMES)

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
    """How a system setting is now: from raspi-config on a Pi, else from our own lychee-config,
    which gives the same answers the Debian way."""
    if computer()["pi"]:
        return run("raspi-config", "nonint", "get_" + name)
    helper = HELPERS / "lychee-config"
    return run(str(helper if helper.exists() else HERE.parent.parent / "session" / helper.name), "get_" + name)


class Formats(QObject):
    """A 24 or 12-hour clock and the first day of the week, kept in
    ~/.config/lychee/formats.json. The shell (shell/Formats.qml) watches that
    file and applies a change at once, also for the login screen."""
    changed = Signal()

    def __init__(self):
        super().__init__()
        self._values = formats()

    @Slot(str, str)
    def set(self, key, value):
        allowed = {"clock": ("auto", "24", "12"), "weekStart": ("auto", "monday", "saturday", "sunday")}
        if value not in allowed.get(key, ()):
            return
        self._values = dict(self._values, **{key: value})
        CONFIG.mkdir(parents=True, exist_ok=True)
        (CONFIG / "formats.json").write_text(json.dumps(self._values, indent=2))
        self.changed.emit()

    values = Property("QVariantMap", lambda self: self._values, notify=changed)
    # What "auto" means: how the language writes it
    localeHour12 = Property(bool, lambda self: locale_hour12(), constant=True)
    localeFirstDay = Property(str, lambda self: QLocale.system().standaloneDayName(
        QLocale.system().firstDayOfWeek().value, QLocale.LongFormat), constant=True)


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
    """The theme of the whole desktop, light or dark. The shell watches
    ~/.config/lychee/theme and .../mode and applies them everywhere (shell,
    windows, apps)."""
    changed = Signal()
    themesChanged = Signal()
    failed = Signal(str)
    done = Signal(str)

    def __init__(self):
        super().__init__()
        self._own = theme_list(themes.load_own(), True)
        self._save_name = ""
        self._open_window = FileWindow(self, self.importTheme, self._no_window)
        self._save_window = FileWindow(self, self._save_to, self._no_window)
        self._file = CONFIG / "theme"
        self._timer = QTimer(self, interval=1500, timeout=self._read)
        self._name = ""
        self._mode = ""
        self._last_wallpaper = None
        self._read()
        self._timer.start()

    def _read(self):
        try:
            name = self._file.read_text().strip()
        except OSError:
            name = "Lychee"
        wallpaper = self._wallpaper()
        mode = self._mode_now()
        if name != self._name or wallpaper != self._last_wallpaper or mode != self._mode:
            self._name, self._last_wallpaper, self._mode = name, wallpaper, mode
            self.changed.emit()

    # -- light, dark or automatic (dark from 20:00 to 7:00); the shell applies it --
    def _mode_now(self):
        try:
            mode = (CONFIG / "mode").read_text().strip()
        except OSError:
            mode = ""
        return mode if mode in ("light", "dark", "auto") else "light"

    @Slot(str)
    def setMode(self, mode):
        if mode in ("light", "dark", "auto"):
            CONFIG.mkdir(parents=True, exist_ok=True)
            (CONFIG / "mode").write_text(mode + "\n")
            self._read()

    # -- text size: one number every font size is multiplied by. The shell, our
    # apps and lychee-theme (GTK, Qt, window titles) watch this file --
    TEXT_SIZES = ("0.9", "1", "1.15", "1.3", "1.5")

    def _text_size(self):
        try:
            v = float((CONFIG / "text-size").read_text().strip())
        except (OSError, ValueError):
            return "1"
        return "%g" % v if 0.8 <= v <= 1.6 else "1"

    @Slot(str)
    def setTextSize(self, value):
        if value in self.TEXT_SIZES:
            CONFIG.mkdir(parents=True, exist_ok=True)
            (CONFIG / "text-size").write_text(value + "\n")
            self.changed.emit()

    # -- the Dock: the shell keeps its apps in ~/.config/lychee/dock ------------------
    # -- the Wastebasket: in the Dock, on the desktop (Files always shows it)
    def _trash_in_dock(self):
        try:
            return (CONFIG / "dock-trash").read_text().strip() == "on"
        except OSError:
            return False

    @Slot(bool)
    def setTrashInDock(self, on):
        CONFIG.mkdir(parents=True, exist_ok=True)
        (CONFIG / "dock-trash").write_text(("on" if on else "off") + "\n")
        self.changed.emit()

    def _trash_on_desktop(self):
        try:
            return (CONFIG / "desktop-trash").read_text().strip() != "off"
        except OSError:
            return True     # on, until you turn it off

    @Slot(bool)
    def setTrashOnDesktop(self, on):
        CONFIG.mkdir(parents=True, exist_ok=True)
        (CONFIG / "desktop-trash").write_text(("on" if on else "off") + "\n")
        self.changed.emit()

    @Slot()
    def resetDock(self):
        """Back to the standard apps; the shell watches the file."""
        CONFIG.mkdir(parents=True, exist_ok=True)
        (CONFIG / "dock").write_text("default\n")

    @Slot(str)
    def choose(self, name):
        if any(t["name"] == name for t in THEMES + self._own):
            CONFIG.mkdir(parents=True, exist_ok=True)
            self._file.write_text(name + "\n")
            self._read()

    # -- your own themes: save the colours of now as a file, add one from a file, remove one --
    def _no_window(self, problem):
        self.failed.emit(_("That did not work: %s") % problem)

    def _theme_problem(self, e):
        """Why a theme file or a name is refused, in words."""
        if e.code == "missing":
            return _("This theme is not complete: the colour “%s” is missing.") % e.detail
        if e.code == "colour":
            return _("The colour “%s” in this theme is not right. Write it like #B8304F.") % e.detail
        return {
            "name": _("Give the theme a name of at most 30 letters, digits, spaces and hyphens."),
            "builtin": _("“%s” is the name of a built-in theme. Give your theme another name.") % e.detail,
            "newer": _("This theme file is made for another version of Lychee Desktop."),
            "many": _("You have %d themes of your own. Remove one first.") % themes.MAX_OWN,
        }.get(e.code, _("This is not a theme file."))

    def _suggested_name(self):
        """The name to save the theme with: a built-in name is taken."""
        return _("My %s") % self._name if self._name in themes.THEMES else self._name

    @Slot(str)
    def saveTheme(self, name):
        try:
            self._save_name = themes.check_name(name)
        except themes.ThemeError as e:
            self.failed.emit(self._theme_problem(e))
            return
        self._save_window.save(_("Save the theme"), _("Save"), self._save_name + themes.SUFFIX)

    def current(self):
        """The theme in use: its name and its colours."""
        now = next((t for t in THEMES + self._own if t["name"] == self._name), THEMES[0])
        return now["name"], now["scene"]

    def keepTheme(self, name, colours, started_from):
        """Keeps the colours of the editor as a theme of your own, and uses it."""
        try:
            theme = themes.check({**colours, "name": name})
            if theme["name"].casefold() != started_from.casefold() \
                    and theme["name"].casefold() in (t["name"].casefold() for t in self._own):
                self.failed.emit(_("You already have a theme called “%s”. Choose another name.") % theme["name"])
                return False
            themes.add(theme)
        except themes.ThemeError as e:
            self.failed.emit(self._theme_problem(e))
            return False
        except OSError as e:
            self.failed.emit(_("That did not work: %s") % e.strerror)
            return False
        self._use_own(theme["name"])
        self.done.emit(_("The theme “%s” is saved.") % theme["name"])
        return True

    def _use_own(self, name):
        self._own = theme_list(themes.load_own(), True)
        self.themesChanged.emit()
        self.choose(name)

    def _save_to(self, path):
        _name, colours = self.current()
        try:
            Path(path).write_text(themes.file_text(self._save_name, colours), encoding="utf-8")
        except OSError as e:
            self.failed.emit(_("That did not work: %s") % e.strerror)
            return
        self.done.emit(_("The theme is saved as “%s”.") % Path(path).name)

    @Slot()
    def chooseThemeFile(self):
        self._open_window.open(_("Choose a theme file"), _("Add"))

    @Slot(str)
    def importTheme(self, path):
        """Adds the theme in this file and uses it."""
        try:
            if not Path(path).is_file():
                raise themes.ThemeError("format")
            with open(path, "rb") as f:
                theme = themes.parse(f.read(themes.MAX_SIZE + 1))
            replaced = themes.add(theme)
        except themes.ThemeError as e:
            self.failed.emit(self._theme_problem(e))
            return
        except OSError as e:
            self.failed.emit(_("That did not work: %s") % e.strerror)
            return
        self._use_own(theme["name"])
        text = _("The theme “%s” is updated.") if replaced else _("The theme “%s” is added.")
        text %= theme["name"]
        if themes.hard_to_read(theme):
            text += " " + _("Some of its text may be hard to read: its colours are close together.")
        self.done.emit(text)

    @Slot(str)
    def removeTheme(self, name):
        own = themes.load_own()
        if own.pop(name, None) is None:
            return
        if self._name == name:
            self.choose("Lychee")       # first, so the desktop never misses its theme
        try:
            themes.save_own(own)
        except OSError as e:
            self.failed.emit(_("That did not work: %s") % e.strerror)
            return
        self._own = theme_list(own, True)
        self.themesChanged.emit()
        self.done.emit(_("The theme “%s” is removed.") % name)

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

    themes = Property("QVariantList", lambda self: THEMES + self._own, notify=themesChanged)
    suggestedName = Property(str, _suggested_name, notify=changed)
    name = Property(str, lambda self: self._name, notify=changed)
    mode = Property(str, lambda self: self._mode, notify=changed)
    textSize = Property(str, _text_size, notify=changed)
    trashInDock = Property(bool, _trash_in_dock, notify=changed)
    trashOnDesktop = Property(bool, _trash_on_desktop, notify=changed)
    wallpaper = Property(str, _wallpaper, notify=changed)


class Screens(QObject):
    """The screens, through apps/common/screens.py: what is set here is kept per set of
    connected screens. What can leave you without a readable picture is first tried: without
    "Keep" the old arrangement comes back."""
    changed = Signal()
    failed = Signal(str)
    trialChanged = Signal()
    TRIAL_SECONDS = 15

    def __init__(self):
        super().__init__()
        self._outputs = []
        self._left = 0           # seconds left to keep what is tried; 0: nothing is tried
        self._before = []        # the arrangement to go back to
        self._timer = QTimer(self, interval=1000)
        self._timer.timeout.connect(self._tick)
        QCoreApplication.instance().aboutToQuit.connect(self.undoTrial)
        self.refresh()

    def _look(self):
        """The screens now; one that is off only because the lid is closed is left out."""
        now = screens.look()
        off = screens.lid_off(now)
        return [s for s in now if s["name"] not in off]

    @Slot()
    def refresh(self):
        self._screens = self._look()
        labels = {s["name"]: _("Built-in screen") if s["own"] else screens.label(s) for s in self._screens}
        outputs = []
        for s in self._screens:
            twice = list(labels.values()).count(labels[s["name"]]) > 1
            label = f"{labels[s['name']]} ({s['name']})" if twice else labels[s["name"]]
            modes, seen = [], set()
            # The one in use comes first, so it is in the list also at a lower refresh rate
            for mode in sorted(s["modes"], key=lambda m: m != s["mode"]):
                width, height = screens.pixels(mode)
                if (width, height) not in seen:     # else the same size at another refresh rate: keep the first (highest)
                    seen.add((width, height))
                    modes.append({"value": mode, "label": f"{width} × {height}" + (" ★" if mode == s["best"] and not s["free"] else "")})
            modes.sort(key=lambda m: s["modes"].index(m["value"]))
            value = s["mode"]
            if s["virtual"]:
                modes, value = [{"value": v, "label": v.replace("x", " × ")} for v in VIRTUAL_SIZES], value.split("@")[0]
            width, height = screens.size(s)
            fits = screens.fitting_scale(s, s["mode"])
            outputs.append({
                "width": width, "height": height, "label": label, "name": s["name"], "virtual": s["virtual"], "on": s["on"],
                "title": _("No screen connected") if s["virtual"] else label, "mode": value, "modes": modes,
                "scale": round(s["scale"], 2), "transform": s["transform"], "x": s["x"], "y": s["y"],
                "scales": [{"value": "%g" % v, "label": "%g %%" % (v * 100) + (" ★" if v == fits else "")} for v in screens.SCALES]})
        virtual = [o for o in outputs if o["virtual"]]
        if len(virtual) > 1:      # only in tests: several screens without a monitor
            for i, o in enumerate(virtual, 1):
                o["title"] = o["label"] = _("Virtual screen %s") % i
        self._outputs = outputs
        self.changed.emit()

    # -- trying and keeping ----------------------------------------------------------
    def _put(self, wanted, trial=True):
        """Sets the screens. A trial is only kept after keepTrial()."""
        before = self._look()
        trial = trial and not all(s["virtual"] for s in before)     # over VNC there is always a picture
        if trial and not self._left:
            self._before = before
        if trial:
            # The shell must not put the old arrangement back in the meantime
            try:
                screens.TRIAL.write_text(json.dumps({"pid": os.getpid(), "key": screens.key_of(screens.look())}))
            except OSError:
                pass
        problem = screens.put(wanted)
        self.refresh()
        if problem:
            self.failed.emit(_("That did not work: %s") % problem)
        if trial and not self._left and (problem or all(screens.same(a, b) for a, b in zip(before, self._screens))):
            self._end_trial()               # nothing changed, so nothing to ask
        elif trial:
            self._left = self.TRIAL_SECONDS
            self._timer.start()
            self.trialChanged.emit()
        elif not self._left:
            screens.keep(screens.look())
            self.changed.emit()

    def _tick(self):
        self._left -= 1
        if self._left <= 0:
            self._left = 1
            self.undoTrial()
        else:
            self.trialChanged.emit()

    def _end_trial(self):
        self._timer.stop()
        self._left = 0
        screens.TRIAL.unlink(missing_ok=True)
        self.trialChanged.emit()

    @Slot()
    def keepTrial(self):
        if self._left:
            screens.keep(screens.look())
            self._end_trial()
            self.refresh()

    @Slot()
    def undoTrial(self):
        if not self._left:
            return
        names = {s["name"] for s in self._look()}
        if {s["name"] for s in self._before} == names:
            screens.put(self._before)
            self._end_trial()
        else:                    # a screen came or went in the meantime
            self._end_trial()
            screens.settle()
        self.refresh()

    # -- one screen ------------------------------------------------------------------
    def _change(self, name, trial=True, **change):
        """One screen another way; the others stay against it."""
        self.refresh()
        old = next((s for s in self._screens if s["name"] == name), None)
        if old is None:
            return
        new = {**old, **change}
        (w, h), (w2, h2) = screens.size(old), screens.size(new)
        wanted = []
        for s in self._screens:
            if s["name"] == name:
                s = new
            elif not screens.is_mirrored(self._screens):
                # What stood to the right of it, or below, moves along
                s = {**s, "x": s["x"] + w2 - w if s["x"] >= old["x"] + w else s["x"],
                     "y": s["y"] + h2 - h if s["y"] >= old["y"] + h else s["y"]}
            wanted.append(s)
        self._put(wanted, trial)

    @Slot(str, str)
    def setMode(self, name, value):
        out = next((o for o in self._outputs if o["name"] == name), None)
        if out and any(m["value"] == value for m in out["modes"]):
            self._change(name, mode=value + "@0.000" if out["virtual"] else value)

    @Slot(str, float)
    def setScale(self, name, scale):
        if 0.5 <= scale <= 3:
            self._change(name, scale=scale)

    @Slot(str, str)
    def setTransform(self, name, transform):
        if transform in ("normal", "90", "180", "270"):
            self._change(name, transform=transform)

    @Slot(str, bool)
    def setOn(self, name, on):
        """Use this screen or not. Never the last one that is on."""
        self.refresh()
        wanted = [{**s, "on": on} if s["name"] == name else s for s in self._screens]
        if on:       # to the right of the others
            right = max((s["x"] + screens.size(s)[0] for s in self._screens if s["on"] and s["name"] != name), default=0)
            wanted = [{**s, "x": right, "y": 0} if s["name"] == name else s for s in wanted]
        lit = [s for s in wanted if s["on"]]
        if not lit:
            self.changed.emit()
            return
        left, top = min(s["x"] for s in lit), min(s["y"] for s in lit)
        self._put([{**s, "x": s["x"] - left, "y": s["y"] - top} if s["on"] else s for s in wanted])

    # -- several screens: where they are, mirroring, and the main screen ------------
    @Slot("QVariantList")
    def setPositions(self, places):
        """places: [{name, x, y}] in desktop pixels; all at once, so they never overlap halfway."""
        wanted = {p["name"]: {"x": int(p["x"]), "y": int(p["y"])} for p in places if p.get("name")}
        self._put([{**s, **wanted.get(s["name"], {})} for s in self._look()], trial=False)

    @Slot(bool)
    def setMirror(self, on):
        """Mirrored: every screen shows the same place. Not mirrored: side by side, as before."""
        every, _now = screens.ways(self._look(), screens.read_store())
        self._put(every["mirror" if on else "extend"])

    @Slot()
    def automatic(self):
        """As for screens that were never connected before."""
        main = next((s["name"] for s in self._look() if s["own"]), self._main_name())
        self._put(screens.side_by_side([screens.fresh(s) for s in self._look()], main))

    def _main_name(self):
        return screens.main_of(self._screens) if self._screens else ""

    @Slot(str)
    def setMain(self, name):
        """The shell watches this choice and moves the top bar, the Dock and the panels."""
        if any(s["name"] == name and s["on"] for s in self._screens):
            screens.set_main(name)
            if not self._left:
                screens.keep(screens.look(), name)
            self.changed.emit()

    outputs = Property("QVariantList", lambda self: self._outputs, notify=changed)
    mirrored = Property(bool, lambda self: screens.is_mirrored(self._screens), notify=changed)
    main = Property(str, _main_name, notify=changed)
    trial = Property(int, lambda self: self._left, notify=trialChanged)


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
        # The touchpad had no settings of its own before; then it took those of the mouse
        for mouse, pad in (("pointerSpeed", "touchpadSpeed"), ("naturalScroll", "touchpadNaturalScroll")):
            if mouse in self._values:
                self._values.setdefault(pad, self._values[mouse])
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


class Shortcuts(QObject):
    """Keyboard shortcuts. Lychee's own are listed in session/labwc/shortcuts.json;
    your changes and the shortcuts you add for apps are kept in
    ~/.config/lychee/shortcuts.json, and lychee-labwc puts them in the labwc
    settings, which labwc applies at once."""
    changed = Signal()

    KEY = re.compile(r"^(?:[WCAS]-)*[A-Za-z0-9_]+$")
    MODS = [("W", "Super"), ("C", "Ctrl"), ("A", "Alt"), ("S", "Shift")]
    NAMES = {   # labwc (xkb) key names for Qt keys that are not a letter or digit
        "Space": "space", "Return": "Return", "Enter": "Return", "Tab": "Tab", "Backtab": "Tab",
        "Escape": "Escape", "Backspace": "BackSpace", "Insert": "Insert", "Delete": "Delete",
        "Home": "Home", "End": "End", "Left": "Left", "Up": "Up", "Right": "Right", "Down": "Down",
        "PageUp": "Prior", "PageDown": "Next", "Print": "Print", "Comma": "comma", "Period": "period",
        "Minus": "minus", "Equal": "equal", "Slash": "slash", "Backslash": "backslash",
        "Semicolon": "semicolon", "Apostrophe": "apostrophe", "BracketLeft": "bracketleft",
        "BracketRight": "bracketright", "QuoteLeft": "grave",
    }
    APP_DIRS = [Path.home() / ".local" / "share" / "applications", Path("/usr/local/share/applications"),
                Path("/usr/share/applications"), Path("/var/lib/flatpak/exports/share/applications")]

    def __init__(self):
        super().__init__()
        self._file = CONFIG / "shortcuts.json"
        try:
            self._known = json.loads((HERE.parent.parent / "session" / "labwc" / "shortcuts.json").read_text())
        except (OSError, ValueError):
            self._known = []
        try:
            saved = json.loads(self._file.read_text())
        except (OSError, ValueError):
            saved = {}
        self._keys = saved.get("keys") if isinstance(saved.get("keys"), dict) else {}
        self._apps = [a for a in saved.get("apps", []) if isinstance(a, dict)] \
            if isinstance(saved.get("apps"), list) else []
        self._app_list = None

    # -- showing keys ------------------------------------------------------------
    def label(self, key):
        """W-space → Super + Space"""
        if not key:
            return _("Off")
        *mods, name = key.split("-")
        words = [dict(self.MODS).get(m, m) for m in mods]
        pretty = {"space": _("Space"), "Return": "Enter", "Left": "←", "Right": "→", "Up": "↑", "Down": "↓",
                  "Prior": "Page Up", "Next": "Page Down", "BackSpace": "Backspace", "Super_L": "Super",
                  "comma": ",", "period": ".", "minus": "-", "equal": "=", "slash": "/", "backslash": "\\",
                  "semicolon": ";", "apostrophe": "'", "bracketleft": "[", "bracketright": "]", "grave": "`",
                  "plus": "+", "KP_Add": _("Num") + " +", "KP_Subtract": _("Num") + " -"}
        words.append(pretty.get(name, name.upper() if len(name) == 1 else name))
        return " + ".join(words)

    def _current(self, s):
        choice = self._keys.get(s["id"])
        if isinstance(choice, str) and not s.get("fixed"):
            return [choice] if choice else []
        return s.get("keys", [])

    def _list(self):
        out = []
        for s in self._known:
            keys = self._current(s)
            out.append({"id": s["id"], "group": s.get("group", "desktop"), "label": _(s.get("label", s["id"])),
                        "keys": " · ".join(self.label(k) for k in keys) if keys else _("Off"),
                        "fixed": bool(s.get("fixed")), "changed": s["id"] in self._keys and not s.get("fixed")})
        return out

    def _app_shortcuts(self):
        names = {a["value"]: a["label"] for a in self.apps()}
        return [{"index": i, "app": a.get("app", ""), "name": names.get(a.get("app"), a.get("app", "")),
                 "keys": self.label(a.get("key", ""))} for i, a in enumerate(self._apps)]

    @Slot(result="QVariantList")
    def apps(self):
        """The apps you can start with a shortcut: those in Compass."""
        if self._app_list is None:
            lang = QLocale().name()
            found = {}
            for folder in self.APP_DIRS:
                try:
                    files = sorted(folder.glob("*.desktop"))
                except OSError:
                    continue
                for f in files:
                    if f.name in found:
                        continue
                    try:
                        entry = f.read_text(errors="replace").split("[Desktop Entry]", 1)[-1].split("\n[", 1)[0]
                    except OSError:
                        continue
                    fields = dict(l.split("=", 1) for l in entry.splitlines() if "=" in l and not l.startswith("#"))
                    fields = {k.strip(): v.strip() for k, v in fields.items()}
                    if (fields.get("Type") != "Application" or fields.get("NoDisplay") == "true"
                            or fields.get("Hidden") == "true" or fields.get("Terminal") == "true"
                            or "Exec" not in fields):
                        continue
                    name = (fields.get(f"Name[{lang}]") or fields.get(f"Name[{lang.split('_')[0]}]")
                            or fields.get("Name", f.stem))
                    found[f.name] = name
            self._app_list = sorted(({"value": k, "label": v} for k, v in found.items()),
                                    key=lambda a: a["label"].lower())
        return self._app_list

    # -- recording a key -----------------------------------------------------------
    @Slot(int, int, result=str)
    def fromQt(self, key, modifiers):
        """The labwc name for a key pressed in the window: "" while only
        modifier keys are down, "?" for a key that needs Super, Ctrl or Alt."""
        name = None
        try:
            qt = Qt.Key(key).name.removeprefix("Key_")
        except ValueError:
            return ""
        if len(qt) == 1 and qt.isalnum():
            name = qt.lower()
        elif re.fullmatch(r"F([1-9]|1[0-9]|2[0-4])", qt):
            name = qt
        else:
            name = self.NAMES.get(qt)
        if not name:
            return ""
        mods = Qt.KeyboardModifier(modifiers)
        prefix = "".join(m + "-" for m, flag in (("W", Qt.MetaModifier), ("C", Qt.ControlModifier),
                                                  ("A", Qt.AltModifier), ("S", Qt.ShiftModifier))
                         if mods & flag)
        if not set(prefix) & set("WCA") and not (name.startswith("F") and len(name) > 1 or name == "Print"):
            return "?"
        return prefix + name

    def _taken(self, key, skip_id="", skip_app=-1):
        """The name of the shortcut that already uses this key, or ""."""
        for s in self._known:
            if s["id"] != skip_id and key.lower() in (k.lower() for k in self._current(s)):
                return _(s.get("label", s["id"]))
        for i, a in enumerate(self._apps):
            if i != skip_app and a.get("key", "").lower() == key.lower():
                return next((x["name"] for x in self._app_shortcuts() if x["index"] == i), "")
        return ""

    @Slot(str, str, result=str)
    def set(self, sid, key):
        """Gives a shortcut a new key. Returns why not, or "" when it worked."""
        s = next((s for s in self._known if s["id"] == sid and not s.get("fixed")), None)
        if s is None or not self.KEY.match(key):
            return _("This key cannot be used.")
        taken = self._taken(key, skip_id=sid)
        if taken:
            return _("%s already uses this key.") % taken
        if [key] == s.get("keys", [])[:1] and len(s.get("keys", [])) == 1:
            self._keys.pop(sid, None)
        else:
            self._keys[sid] = key
        self._save()
        return ""

    @Slot(str)
    def reset(self, sid):
        self._keys.pop(sid, None)
        self._save()

    @Slot(str)
    def turnOff(self, sid):
        if any(s["id"] == sid and not s.get("fixed") for s in self._known):
            self._keys[sid] = ""
            self._save()

    @Slot(str, str, result=str)
    def addApp(self, app, key):
        if not any(a["value"] == app for a in self.apps()):
            return _("Choose an app first.")
        if not self.KEY.match(key):
            return _("This key cannot be used.")
        taken = self._taken(key)
        if taken:
            return _("%s already uses this key.") % taken
        self._apps.append({"key": key, "app": app})
        self._save()
        return ""

    @Slot(int)
    def removeApp(self, index):
        if 0 <= index < len(self._apps):
            del self._apps[index]
            self._save()

    def _save(self):
        CONFIG.mkdir(parents=True, exist_ok=True)
        self._file.write_text(json.dumps({"keys": self._keys, "apps": self._apps}, indent=2))
        self.changed.emit()
        helper = HERE.parent.parent / "session" / "lychee-labwc"
        QProcess.startDetached("python3", [str(helper), "--apply"])

    shortcuts = Property("QVariantList", _list, notify=changed)
    appShortcuts = Property("QVariantList", _app_shortcuts, notify=changed)


class Lock(QObject):
    """Turning the screen off and locking when idle, locking after an
    automatic login, the power button, sleep and the lid. Kept in ~/.config/lychee/lock.json; the shell
    (shell/LockScreen.qml and Sleep.qml) watches that file and applies a change at once."""
    changed = Signal()
    DEFAULTS = {"blank": 10,          # minutes without use before the screen turns off; 0 = never
                "lock": 0,            # minutes before locking; 0 = when the screen turns off, -1 = never
                "lockAtStart": False,  # lock right after an automatic login
                "grace": 0,           # seconds from screen off to locking, when "lock" is 0
                "powerButton": "ask",  # ask, shutdown, sleep, lock, off (the screen) or nothing
                "sleep": 0,           # minutes without use before the computer sleeps; 0 = never
                "lid": "sleep",       # closing the lid: sleep, lock or nothing
                "lidExternal": "screen"}  # with another screen: go on there, or "same" as without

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


class Notifications(QObject):
    """Do not disturb, which apps may notify and the lock screen, kept in
    ~/.config/lychee/notifications.json. The shell (shell/Notifs.qml) applies
    a change at once, and lists the apps that have sent something in
    notification-apps.json."""
    changed = Signal()

    def __init__(self):
        super().__init__()
        CONFIG.mkdir(parents=True, exist_ok=True)
        self._file = CONFIG / "notifications.json"
        self._apps_file = CONFIG / "notification-apps.json"
        # the folder: the shell replaces the files (quick panel, a new app)
        self._watch = QFileSystemWatcher([str(CONFIG)], self)
        self._watch.directoryChanged.connect(self.changed)

    @staticmethod
    def _read(path, kind):
        try:
            value = json.loads(path.read_text())
        except (OSError, ValueError):
            return kind()
        return value if isinstance(value, kind) else kind()

    def _off(self):
        off = self._read(self._file, dict).get("off")
        return [a for a in off if isinstance(a, str)] if isinstance(off, list) else []

    def _write(self, key, value):
        saved = self._read(self._file, dict)
        saved[key] = value
        self._file.write_text(json.dumps(saved, indent=2))
        self.changed.emit()

    @Slot(bool)
    def setDoNotDisturb(self, on):
        self._write("dnd", on)

    @Slot(bool)
    def setOnLockScreen(self, on):
        self._write("lockScreen", on)

    @Slot(str, bool)
    def setAllowed(self, app, on):
        off = [a for a in self._off() if a != app]
        self._write("off", off if on else off + [app])

    def _apps(self):
        off = self._off()
        names = {a for a in self._read(self._apps_file, list) if isinstance(a, str)} | set(off)
        return [{"name": a, "allowed": a not in off} for a in sorted(names, key=str.lower)]

    doNotDisturb = Property(bool, lambda self: self._read(self._file, dict).get("dnd") is True, notify=changed)
    onLockScreen = Property(bool, lambda self: self._read(self._file, dict).get("lockScreen") is True, notify=changed)
    apps = Property("QVariantList", _apps, notify=changed)


class Performance(QObject):
    """What raspi-config offers under Performance Options for this model:
    the USB current limit on a Pi 5, a case fan on a GPIO pin on a Pi 4, and the
    overlay file system: a system that forgets all changes at each restart."""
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
            "usbUnlimited": raspi_get("usb_current") == "0",
            "fan": raspi_get("fan") == "0",
            "fanGpio": int(raspi_get("fan_gpio") or 14),
            "fanTemp": int(raspi_get("fan_temp") or 80),
            "temp": self._temp(),
            **self._overlay(),
        }
        self.changed.emit()

    @staticmethod
    def _overlay():
        """forgets: on now; forgetsNext: on from the next restart; the choice is in cmdline.txt."""
        now, chosen = forgets_changes(), raspi_get("overlay_conf") == "0"
        try:
            asked = "overlayroot=tmpfs" in Path("/proc/cmdline").read_text()
        except OSError:
            asked = False
        return {
            "forgets": now, "stick": on_stick(),
            "forgetsNext": chosen,
            "forgetsFailed": chosen and asked and not now,       # the Pi started with it, but it is not there
            "forgetsReady": run("dpkg-query", "-W", "-f", "${db:Status-Status}", "overlayroot") == "installed",
            # Left behind when it was turned off with raspi-config
            "bootLocked": not now and not chosen and "0" in (raspi_get("bootro_now"), raspi_get("bootro_conf")),
        }

    @staticmethod
    def _temp():
        try:
            return round(int(Path(computer()["sensor"]).read_text()) / 1000)
        except (OSError, ValueError):
            return 0

    def _helper(self, key, args, text=None):
        if self._busy:
            return
        self._busy = key
        self.changed.emit()

        def done(ok, err):
            self._busy = ""
            if ok:
                self.done.emit(text or _("This works after a restart."))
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

    @Slot(bool)
    def setForgets(self, on):
        """Turning it on for the first time also installs what it needs: the page
        says so on the button."""
        change = ["lychee-system", "overlay", "on" if on else "off"]
        # Back to how it is now: nothing waits for a restart any more
        text = _("Nothing changes at the next restart.") if on == self._state["forgets"] else None
        if self._state["bootLocked"] and not on:
            text = _("The boot partition can be written again.")
        if not on or self._state["forgetsReady"]:
            self._helper("overlay", change, text)
            return
        if self._busy:
            return
        self._busy = "install"
        self.changed.emit()

        def stop(err):
            self._busy = ""
            self.failed.emit(_("Installing did not work: %s") % (err.splitlines()[-1] if err else ""))
            self.refresh()

        def installed(ok, err):
            if not ok:
                stop(err)
                return
            self._busy = ""
            self._helper("overlay", change, text)
        run_helper(self, ["lychee-packages", "refresh"], lambda _ok, _err: run_helper(
            self, ["lychee-packages", "install", "overlayroot"], installed))

    @Slot()
    def restart(self):
        QProcess.startDetached("systemctl", ["reboot"])

    state = Property("QVariantMap", lambda self: self._state, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)


class Printers(QObject):
    """Printers through CUPS. Reading the printers and jobs and printing a test
    page work as you; adding, removing and the rest go through the root helper
    lychee-printers, so nobody needs the CUPS web page or the lpadmin group."""
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)

    TEST_PAGE = "/usr/share/cups/data/testprint"

    def __init__(self):
        super().__init__()
        self._printers = []
        self._found = []
        self._busy = ""
        self._searching = False
        self._installed = False
        self._refreshing = False
        self._timer = QTimer(self, interval=3000, timeout=self.refresh)
        self._direct = {}          # device URI: (when asked, the levels the printer gave)

    @Slot(bool)
    def watch(self, on):
        """The page is open: keep the list and the queue up to date."""
        if on:
            self.refresh()
            self._timer.start()
        else:
            self._timer.stop()

    IPP = HERE / "ipp"
    # cupsd through its socket, not localhost:631: on Raspberry Pi OS it stops
    # when idle (IdleExitTimeout) and only the socket starts it again
    CUPS = "ipp://%2Frun%2Fcups%2Fcups.sock/"
    DEFAULT = 0x20000          # printer-type bit: the default printer
    @staticmethod
    def _problems():
        """What the printer itself reports (printer-state-reasons), in words; the
        first one that applies is shown. Warnings like low toner are left out."""
        return [("media-jam", _("Paper jam")), ("media-empty", _("Out of paper")), ("media-needed", _("Out of paper")),
                ("toner-empty", _("Out of toner")), ("marker-supply-empty", _("Out of ink or toner")),
                ("door-open", _("A cover is open")), ("cover-open", _("A cover is open")),
                ("input-tray-missing", _("A paper tray is missing")), ("offline", _("Cannot reach the printer")),
                ("connecting-to-device", _("Looking for the printer")), ("paused", _("Paused"))]

    COLOURS = {"#000000": "black", "#00FFFF": "cyan", "#FF00FF": "magenta", "#FFFF00": "yellow"}

    @staticmethod
    def _supply_words():
        """Names for the usual supplies, by kind and colour (marker-types, marker-colors)."""
        return {("toner", "black"): _("Black toner"), ("toner", "cyan"): _("Cyan toner"),
                ("toner", "magenta"): _("Magenta toner"), ("toner", "yellow"): _("Yellow toner"),
                ("ink", "black"): _("Black ink"), ("ink", "cyan"): _("Cyan ink"),
                ("ink", "magenta"): _("Magenta ink"), ("ink", "yellow"): _("Yellow ink"),
                ("ink", "colour"): _("Colour ink"), ("waste-toner", ""): _("Waste toner"),
                ("waste-ink", ""): _("Waste ink"), ("opc", ""): _("Drum"), ("fuser", ""): _("Fuser"),
                ("transfer-unit", ""): _("Transfer belt")}

    def _supplies(self, r):
        """The ink, toner and other supplies a printer reports (IPP marker-*
        attributes, the same for every printer that has them), with their level
        in percent: -1 when the printer does not know it."""
        def values(key):
            v = r.get(key, "")
            return v.split(",") if v else []
        levels, lows = values("marker-levels"), values("marker-low-levels")
        names, colours, kinds = values("marker-names"), values("marker-colors"), values("marker-types")
        words = self._supply_words()
        out = []
        for i, level in enumerate(levels):
            try:
                level = int(level)
            except ValueError:
                continue
            colour = colours[i].upper() if i < len(colours) else ""
            kind = kinds[i] if i < len(kinds) else ""
            kind = "ink" if kind.startswith("ink") else kind
            hues = re.findall(r"#[0-9A-F]{6}", colour)
            hue = "colour" if len(hues) > 1 else self.COLOURS.get(colour, "")
            # a name the printer gives counts only when the lists line up (a name may hold a comma)
            own = names[i] if len(names) == len(levels) else ""
            label = words.get((kind, hue)) or words.get((kind, "")) or own or kind.replace("-", " ").capitalize()
            try:
                low = 0 <= level <= int(lows[i]) if i < len(lows) else 0 <= level <= 10
            except ValueError:
                low = 0 <= level <= 10
            out.append({"label": label, "level": level if 0 <= level <= 100 else -1, "low": low,
                        "colours": hues or ["#8A8FA3"],
                        "text": f"{level}%" if 0 <= level <= 100 else _("Some left") if level == -3 else "?"})
        return out

    def _ipp(self, test, done):
        """Asks cupsd with ipptool, without waiting: done(list of rows as dicts).
        One request takes milliseconds, where lpstat and lpoptions first look for
        printers on the network and take a second each."""
        proc = QProcess(self)

        def finished(code, _status):
            out = bytes(proc.readAllStandardOutput()).decode(errors="replace")
            proc.deleteLater()
            done(list(csv.DictReader(io.StringIO(out))) if code == 0 else [])
        proc.finished.connect(finished)
        proc.setProcessEnvironment(self._env())
        proc.start("ipptool", ["-c", "-T", "5", self.CUPS, str(self.IPP / test)])

    def _env(self):
        env = QProcessEnvironment.systemEnvironment()
        env.insert("LC_ALL", "C.UTF-8")
        return env

    @Slot()
    def refresh(self):
        """Reads the printers and their jobs in the background, so the window never waits for CUPS."""
        if self._refreshing:
            return
        if not (shutil.which("ipptool") and Path("/usr/sbin/cupsd").exists()):
            self._apply(False, [])
            return
        self._refreshing = True
        self._ipp("printers.test", lambda rows: self._ipp("jobs.test", lambda jobs: self._read(rows, jobs)))

    def _read(self, rows, jobs):
        self._refreshing = False
        printers = []
        for r in rows:
            name = r.get("printer-name", "")
            if not name or r.get("printer-is-temporary") == "true":
                continue      # found on the network but not added
            reasons = [x for x in r.get("printer-state-reasons", "none").split(",") if x and x != "none"]
            state = r.get("printer-state", "idle")
            problem = next((text for key, text in self._problems()
                            if any(x.startswith(key) and not x.endswith(("-report", "-warning")) for x in reasons)), "")
            status = ("stopped" if state == "stopped" else "printing" if state == "processing"
                      else "offline" if any(x.startswith("offline") for x in reasons) else "ready")
            try:
                default = bool(int(r.get("printer-type") or 0) & self.DEFAULT)
            except ValueError:
                default = False
            printers.append({
                "name": name,
                # a queue that cups-browsed made has its name, with underscores, as its description
                "label": (r.get("printer-info") if r.get("printer-info") not in (None, "", name) else name.replace("_", " ")),
                # CUPS calls a driverless queue "<make> - IPP Everywhere", often with no make,
                # cups-browsed "<make>, driverless, cups-filters …"
                "model": (_("Prints without a driver") if any(x in r.get("printer-make-and-model", "") for x in ("IPP Everywhere", ", driverless"))
                          else r.get("printer-make-and-model", "")),
                "uri": r.get("device-uri", ""),
                "default": default,
                "status": status,
                "problem": problem,
                "supplies": self._supplies(r),
                "jobs": self._jobs(name, status == "printing", jobs),
            })
        for p in printers:
            if not p["supplies"]:
                self._ask_printer(p["uri"])
                p["supplies"] = self._supplies(self._direct.get(p["uri"], (0, {}))[1])
        printers.sort(key=lambda p: (not p["default"], p["label"].lower()))
        self._apply(True, printers)

    ASK_AGAIN = 60             # seconds: how often a printer itself is asked for its levels

    def _ask_printer(self, uri):
        """CUPS only learns the ink and toner levels while it prints, so a printer
        that has not printed yet has none there: then the printer itself is asked
        (IPP, as CUPS does), at most once a minute, without waiting. A queue
        that cups-browsed made by itself (implicitclass://, on Debian) does not
        say where the printer is; CUPS finds it on the network by its name."""
        if not uri.startswith(("ipp://", "ipps://", "implicitclass://")):
            return
        when, _row = self._direct.get(uri, (0, {}))
        if time.monotonic() - when < self.ASK_AGAIN and when:
            return
        self._direct[uri] = (time.monotonic(), _row)
        if not uri.startswith("implicitclass://"):
            self._ask_at(uri, uri)
            return
        look = QProcess(self)

        def found(_code, _status):
            out = bytes(look.readAllStandardOutput()).decode(errors="replace")
            look.deleteLater()
            address = re.search(r"(?:^| )device-uri=(ipps?://\S+)", out)
            if address:
                self._ask_at(address[1], uri)
        look.finished.connect(found)
        look.setProcessEnvironment(self._env())
        look.start("lpoptions", ["-p", uri.split("//", 1)[1].strip("/")])

    def _ask_at(self, address, uri):
        """Asks the printer at address for the levels of the queue with this device URI."""
        proc = QProcess(self)

        def finished(code, _status):
            out = bytes(proc.readAllStandardOutput()).decode(errors="replace")
            proc.deleteLater()
            rows = list(csv.DictReader(io.StringIO(out))) if code == 0 else []
            if rows and rows[0].get("marker-levels"):
                self._direct[uri] = (time.monotonic(), rows[0])
                self.refresh()
        proc.finished.connect(finished)
        proc.setProcessEnvironment(self._env())
        proc.start("ipptool", ["-c", "-T", "5", address, str(self.IPP / "supplies.test")])

    def _apply(self, installed, printers):
        if (installed, printers) != (self._installed, self._printers):
            self._installed, self._printers = installed, printers
            self.changed.emit()

    def _jobs(self, name, printing, rows):
        """What is waiting to be printed for one printer, oldest first; the first one prints."""
        jobs = []
        for r in sorted(rows, key=lambda r: int(r.get("job-id") or 0)):
            if r.get("job-printer-uri", "").rsplit("/", 1)[-1] != name:
                continue
            try:
                when = QDateTime.fromSecsSinceEpoch(int(r.get("time-at-creation") or 0))
                size = int(r.get("job-k-octets") or 0) * 1024
            except ValueError:
                when, size = QDateTime(), 0
            state = r.get("job-state", "pending")
            active = state == "processing" or (printing and not jobs and state == "pending")

            def number(key):
                try:
                    return int(r.get(key) or 0)
                except ValueError:
                    return 0
            done, total = number("job-impressions-completed") or number("job-media-sheets-completed"), number("job-impressions")
            # the page on its way: one more than the pages done, at most the last one
            progress = (_("Page %(page)s of %(total)s") % {"page": min(done + 1, total), "total": total} if active and total
                        else _("%s pages done") % done if active and done else "")
            words = {"pending-held": _("On hold"), "processing-stopped": _("Stopped")}
            jobs.append({"id": r.get("job-id", ""), "owner": r.get("job-originating-user-name", ""),
                         "active": active,
                         "state": _("Printing") if active else words.get(state, _("Waiting")),
                         "progress": progress,
                         "time": QLocale().toString(when.time(), QLocale.ShortFormat) if when.isValid() else "",
                         "size": QLocale().formattedDataSize(size, 0, QLocale.DataSizeTraditionalFormat)})
        return jobs

    def _helper(self, key, args, message="", after=None):
        if self._busy:
            return
        self._busy = key
        self.changed.emit()

        def done(ok, err):
            self._busy = ""
            if ok:
                if message:
                    self.done.emit(message)
                if after:
                    after()
            else:
                self.failed.emit(_("That did not work: %s") % err)
            self.changed.emit()
            self.refresh()
        run_helper(self, args, done)

    # -- finding and adding -----------------------------------------------------
    @Slot()
    def search(self):
        """Asks CUPS which printers it can find (network and USB); takes a few seconds."""
        if self._searching:
            return
        self._searching = True
        self._found = []
        self.changed.emit()
        proc = QProcess(self)

        def finished(code, _status):
            out = bytes(proc.readAllStandardOutput()).decode(errors="replace")
            err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
            proc.deleteLater()
            self._searching = False
            try:
                found = json.loads(out) if code == 0 else []
            except ValueError:
                found = []
            if code != 0:
                self.failed.emit(_("That did not work: %s") % (err or _("no permission")))
            known = {p["uri"] for p in self._printers}
            for f in found:
                f["added"] = any(u in known for u in f.get("uris", [f["uri"]]))
                f["kind"] = {"network": _("Network"), "direct": "USB", "file": _("On this computer")}.get(f["kind"], "")
            self._found = found
            self.changed.emit()
        proc.finished.connect(finished)
        proc.start("sudo", ["-n", str(HELPERS / "lychee-printers"), "discover"])

    @Slot(str)
    def add(self, uri):
        f = next((f for f in self._found if f["uri"] == uri), None)
        if f is None or not f["model"]:
            return
        base = re.sub(r"[^A-Za-z0-9_-]+", "_", f["name"]).strip("_")[:60] or "Printer"
        taken = {p["name"].lower() for p in self._printers}
        name, n = base, 2
        while name.lower() in taken:
            name, n = f"{base}_{n}", n + 1

        def added():
            f["added"] = True
        self._helper("add", ["lychee-printers", "add", name, f["uri"], f["model"], f["name"]],
                     _("%s is added.") % f["name"], added)

    # -- one printer -------------------------------------------------------------
    @Slot(str)
    def remove(self, name):
        self._helper("remove:" + name, ["lychee-printers", "remove", name])

    @Slot(str)
    def makeDefault(self, name):
        self._helper("default:" + name, ["lychee-printers", "default", name])

    @Slot(str)
    def resume(self, name):
        self._helper("resume:" + name, ["lychee-printers", "resume", name])

    @Slot(str)
    def cancel(self, job):
        self._helper("cancel:" + job, ["lychee-printers", "cancel", job])

    @Slot(str)
    def testPage(self, name):
        page = self.TEST_PAGE if Path(self.TEST_PAGE).exists() else ""
        if not page:
            self.failed.emit(_("CUPS has no test page."))
            return
        proc = QProcess(self)

        def finished(code, _status):
            err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
            proc.deleteLater()
            if code == 0:
                self.done.emit(_("The test page is on its way."))
            else:
                self.failed.emit(_("That did not work: %s") % (err or _("unknown error")))
            self.refresh()
        proc.finished.connect(finished)
        proc.setProcessEnvironment(self._env())
        proc.start("lp", ["-d", name, "-t", _("Test page"), page])

    @Slot()
    def install(self):
        """Raspberry Pi OS Lite has no CUPS: install it (Lychee recommends it)."""
        self._helper("install", ["lychee-packages", "install", "cups", "cups-client", "cups-ipp-utils"],
                     _("Printing is installed."))

    printers = Property("QVariantList", lambda self: self._printers, notify=changed)
    found = Property("QVariantList", lambda self: self._found, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)
    searching = Property(bool, lambda self: self._searching, notify=changed)
    installed = Property(bool, lambda self: self._installed, notify=changed)


def nm_fields(line):
    """Splits a line of `nmcli -t -e yes`: fields by ':', with '\\:' and '\\\\' escaped."""
    out, cur, esc = [], "", False
    for ch in line:
        if esc:
            cur += ch
            esc = False
        elif ch == "\\":
            esc = True
        elif ch == ":":
            out.append(cur)
            cur = ""
        else:
            cur += ch
    out.append(cur)
    return out


class Network(QObject):
    """This Pi on the network: its addresses, the Wi-Fi networks it knows
    (order, forget) and a fixed address per connection. The networks nearby are in wifi.py.

    Everything goes through NetworkManager's nmcli as you: a person logged in
    at the Pi may change the network (polkit), as the quick panel does too.
    The name of the Pi and the Wi-Fi country are in System."""
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)

    HOTSPOT = "lychee-setup-hotspot"     # the Pi's own network for Setup
    QR_FILE = Path.home() / ".cache" / "lychee" / "network-qr.svg"

    def __init__(self):
        super().__init__()
        self._devices = []
        self._wifi = []
        self._wired = []
        self._busy = ""
        self._qr = 0
        self.refresh()

    @Slot()
    def refresh(self):
        devices = []
        for line in run("nmcli", "-t", "-e", "yes", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device").splitlines():
            dev, kind, state, conn = (nm_fields(line) + ["", "", "", ""])[:4]
            if kind not in ("wifi", "ethernet") or not state.startswith("connected") or conn == self.HOTSPOT:
                continue
            info = {}
            for row in run("nmcli", "-t", "-f", "IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,GENERAL.HWADDR",
                           "device", "show", dev).splitlines():
                key, _sep, value = row.partition(":")
                key = key.split("[")[0]
                if value:
                    info.setdefault(key, []).append(value.replace("\\:", ":"))
            address = (info.get("IP4.ADDRESS") or [""])[0]
            devices.append({
                "device": dev, "wifi": kind == "wifi", "connection": conn,
                "address": address.split("/")[0], "prefix": address.partition("/")[2],
                "gateway": (info.get("IP4.GATEWAY") or [""])[0],
                "dns": ", ".join(info.get("IP4.DNS") or []),
                "mac": (info.get("GENERAL.HWADDR") or [""])[0],
            })
        devices.sort(key=lambda d: d["wifi"])     # a cable first: it is the one in use
        wifi, wired = [], []
        active = {d["connection"] for d in devices}
        for line in run("nmcli", "-t", "-e", "yes", "-f", "NAME,UUID,TYPE,AUTOCONNECT-PRIORITY",
                        "connection", "show").splitlines():
            name, uuid, kind, prio = (nm_fields(line) + ["", "", "", "0"])[:4]
            if name == self.HOTSPOT:
                continue
            entry = {"name": name, "uuid": uuid, "priority": int(prio or 0) if prio.lstrip("-").isdigit() else 0,
                     "connected": name in active}
            if kind == "802-11-wireless":
                wifi.append(entry)
            elif kind == "802-3-ethernet":
                wired.append(entry)
        wifi.sort(key=lambda w: (-w["priority"], w["name"].lower()))
        self._devices, self._wifi, self._wired = devices, wifi, wired
        self._make_qr()
        self.changed.emit()

    def _make_qr(self):
        address = next((d["address"] for d in self._devices if d["address"]), "")
        if not address or not shutil.which("qrencode"):
            self._qr = 0
            return
        vnc = run("systemctl", "is-active", "wayvnc") == "active"
        text = f"vnc://{address}" if vnc else f"ssh://{os.environ.get('USER', '')}@{address}"
        self.QR_FILE.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["qrencode", "-t", "SVG", "-m", "1", "-o", str(self.QR_FILE), text], check=False)
        self._qr += 1

    # -- changing: nmcli commands one after the other ----------------------------
    def _nm(self, key, commands, message=""):
        """Runs nmcli commands in turn; stops at the first one that fails."""
        if self._busy:
            return
        self._busy = key
        self.changed.emit()
        todo = list(commands)

        def finish(ok, err=""):
            self._busy = ""
            if ok and message:
                self.done.emit(message)
            elif not ok:
                self.failed.emit(_("That did not work: %s") % (err or _("no permission")))
            self.refresh()

        def next_one():
            if not todo:
                finish(True)
                return
            proc = QProcess(self)

            def finished(code, _status):
                err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
                proc.deleteLater()
                if code != 0:
                    finish(False, err.replace("Error: ", ""))
                else:
                    next_one()
            proc.finished.connect(finished)
            args = todo.pop(0)
            proc.start(args[0], args[1:])
        next_one()

    @Slot(str)
    def forget(self, uuid):
        self._nm("forget:" + uuid, [["nmcli", "connection", "delete", uuid]])

    @Slot(str, int)
    def move(self, uuid, step):
        """Up (-1) or down (+1) in the order the Pi tries known Wi-Fi networks."""
        order = [w["uuid"] for w in self._wifi]
        if uuid not in order:
            return
        i = order.index(uuid)
        j = max(0, min(len(order) - 1, i + step))
        order.insert(j, order.pop(i))
        # The first gets the highest priority; NetworkManager tries that one first
        self._nm("order", [["nmcli", "connection", "modify", u, "connection.autoconnect-priority",
                            str(len(order) - n)] for n, u in enumerate(order)])

    @Slot(str, result="QVariantMap")
    def ipv4(self, uuid):
        """How a connection gets its address: auto, or manual with address, router and DNS."""
        values = {}
        for row in run("nmcli", "-t", "-f", "ipv4.method,ipv4.addresses,ipv4.gateway,ipv4.dns",
                       "connection", "show", uuid).splitlines():
            key, _sep, value = row.partition(":")
            values[key] = value.replace("\\:", ":").strip()
        manual = values.get("ipv4.method") == "manual"
        return {"manual": manual, "address": values.get("ipv4.addresses", "").split(",")[0].strip(),
                "gateway": values.get("ipv4.gateway", ""), "dns": values.get("ipv4.dns", "").replace(",", ", ")}

    @Slot(str, bool, str, str, str)
    def setIpv4(self, uuid, manual, address, gateway, dns):
        import ipaddress
        if not manual:
            settings = ["ipv4.method", "auto", "ipv4.addresses", "", "ipv4.gateway", "", "ipv4.dns", ""]
        else:
            try:
                iface = ipaddress.IPv4Interface(address.strip() if "/" in address else address.strip() + "/24")
                gw = ipaddress.IPv4Address(gateway.strip()) if gateway.strip() else None
                servers = [str(ipaddress.IPv4Address(d)) for d in re.split(r"[,\s]+", dns.strip()) if d]
            except ValueError:
                self.failed.emit(_("Check the addresses: four numbers with dots, like 192.168.1.50."))
                return
            if gw is not None and gw not in iface.network:
                self.failed.emit(_("The router has to be in the same network as the address."))
                return
            settings = ["ipv4.method", "manual", "ipv4.addresses", str(iface),
                        "ipv4.gateway", str(gw or ""), "ipv4.dns", " ".join(servers)]
        self._nm("ipv4", [["nmcli", "connection", "modify", uuid, *settings],
                          ["nmcli", "--wait", "30", "connection", "up", uuid]],
                 _("The new address is in use."))

    @Slot(str)
    def copy(self, text):
        from PySide6.QtGui import QGuiApplication
        QGuiApplication.clipboard().setText(text)
        self.done.emit(_("Copied."))

    devices = Property("QVariantList", lambda self: self._devices, notify=changed)
    wifi = Property("QVariantList", lambda self: self._wifi, notify=changed)
    connections = Property("QVariantList", lambda self: self._wifi + self._wired, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)
    qrFile = Property(str, lambda self: str(self.QR_FILE) if self._qr else "", notify=changed)
    qrVersion = Property(int, lambda self: self._qr, notify=changed)


class Users(QObject):
    """The people on the Pi and their groups. Reading them works as you (from
    /etc/passwd and /etc/group); changes go through the root helper lychee-users.
    That one has no sudo rule without a password: the page is unlocked with your
    own password, as sudo asks for it, which stays in memory only while the page
    is open and unlocked. Where sudo asks for no password (a sudo rule of the
    image), the page is open at once."""
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)
    unlockDone = Signal(bool)

    HELPER = HELPERS / "lychee-users"
    ADMIN = "sudo"
    # The system groups someone can be put in (as in session/lychee-users), with
    # what each one lets you do. Others, made here, are listed after them.
    GROUPS = ["sudo", "adm", "lpadmin", "audio", "video", "render", "input", "plugdev", "netdev", "bluetooth",
              "gpio", "i2c", "spi", "dialout", "cdrom", "games", "users", "docker"]
    NO_LOGIN = ("/usr/sbin/nologin", "/sbin/nologin", "/bin/false", "/usr/bin/false", "")
    IDLE = 5 * 60 * 1000       # locks again after five minutes without a change

    def __init__(self):
        super().__init__()
        self._people = []
        self._groups = []
        self._busy = ""
        self._secret = None      # your password, while unlocked; "" when sudo asks for none
        self._me = os.environ.get("USER") or ""
        self._lock_timer = QTimer(self, singleShot=True, interval=self.IDLE, timeout=self.lock)
        self.refresh()

    @staticmethod
    def _about():
        return {"sudo": _("Administrator: can change the whole computer"), "adm": _("Read the system logs"),
                "lpadmin": _("Manage printers"), "audio": _("Sound"), "video": _("Screen and camera"),
                "render": _("Graphics acceleration"), "input": _("Mouse, keyboard and game controllers"),
                "plugdev": _("USB sticks and devices"), "netdev": _("Network settings"),
                "bluetooth": _("Bluetooth"), "gpio": _("GPIO pins"), "i2c": _("I²C devices"),
                "spi": _("SPI devices"), "dialout": _("Serial ports"), "cdrom": _("CD and DVD drives"),
                "games": _("Games"), "users": _("All users"), "docker": _("Docker containers")}

    # -- reading ------------------------------------------------------------------
    @Slot()
    def refresh(self):
        import grp
        import pwd
        people = [p for p in pwd.getpwall() if 1000 <= p.pw_uid < 60000 and p.pw_shell not in self.NO_LOGIN]
        own_gids = {p.pw_gid for p in pwd.getpwall()}
        groups = {g.gr_name: g for g in grp.getgrall()}
        member = {}
        for g in groups.values():
            for m in g.gr_mem:
                member.setdefault(m, set()).add(g.gr_name)
        about = self._about()
        shown = [n for n in self.GROUPS if n in groups]
        made_here = sorted(n for n, g in groups.items() if 1000 <= g.gr_gid < 60000 and g.gr_gid not in own_gids)
        names = {p.pw_name: (p.pw_gecos.split(",")[0] or p.pw_name) for p in people}
        self._groups = [{"name": n, "about": about.get(n, ""), "own": n in made_here,
                         "members": sorted(m for m in groups[n].gr_mem if m in names)}
                        for n in shown + made_here]
        self._people = sorted(({"name": p.pw_name, "label": names[p.pw_name],
                                "admin": self.ADMIN in member.get(p.pw_name, set()),
                                "me": p.pw_name == self._me,
                                "groups": sorted(g for g in member.get(p.pw_name, set())
                                                 if g in shown or g in made_here)}
                               for p in people), key=lambda u: (not u["me"], u["label"].lower()))
        self.changed.emit()

    def _amAdmin(self):
        return any(u["me"] and u["admin"] for u in self._people)

    # -- unlocking ----------------------------------------------------------------
    @Slot()
    def tryOpen(self):
        """When sudo asks for no password, the page is open at once."""
        if self._secret is not None or not self._amAdmin():
            return
        r = subprocess.run(["sudo", "-n", "-k", "true"], capture_output=True)
        if r.returncode == 0:
            self._secret = ""
            self._lock_timer.start()
            self.changed.emit()

    @Slot(str)
    def unlock(self, secret):
        """Checks your password with sudo itself (sudo -v), without waiting."""
        if self._busy or not secret:
            return
        self._busy = "unlock"
        self.changed.emit()
        proc = QProcess(self)

        def finished(code, _status):
            proc.deleteLater()
            self._busy = ""
            ok = code == 0
            if ok:
                self._secret = secret
                self._lock_timer.start()
            self.changed.emit()
            self.unlockDone.emit(ok)
            if not ok:
                self.failed.emit(_("The password is not right."))
        proc.finished.connect(finished)
        proc.started.connect(lambda: (proc.write((secret + "\n").encode()), proc.closeWriteChannel()))
        # -k: never a remembered sudo; -S: the password from stdin, -p "": no prompt
        proc.start("sudo", ["-k", "-S", "-p", "", "-v"])

    @Slot()
    def lock(self):
        self._secret = None
        self._lock_timer.stop()
        self.changed.emit()

    # -- changing -----------------------------------------------------------------
    def _helper(self, key, args, message, stdin=""):
        if self._busy or self._secret is None:
            return
        self._busy = key
        self._lock_timer.start()
        self.changed.emit()
        proc = QProcess(self)

        def finished(code, _status):
            err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
            proc.deleteLater()
            self._busy = ""
            if code == 0:
                self.done.emit(message)
            else:
                if "try again" in err or "incorrect password" in err:
                    self._secret = None      # your password was changed somewhere else
                    err = _("The password is not right.")
                self.failed.emit(_("That did not work: %s") % (err or _("no permission")))
            self.refresh()
        proc.finished.connect(finished)
        # Your password first (sudo reads that one line), then what the helper reads
        data = (self._secret + "\n" if self._secret else "") + stdin
        proc.started.connect(lambda: (proc.write(data.encode()), proc.closeWriteChannel()))
        proc.start("sudo", ["-k", "-S", "-p", "", "--", str(self.HELPER), *args] if self._secret
                   else ["-n", "--", str(self.HELPER), *args])

    @staticmethod
    def suggestName(full):
        """A user name from a full name: "Anna de Vries" gives "anna"."""
        import unicodedata
        first = (full.strip().split() or [""])[0]
        plain = unicodedata.normalize("NFKD", first).encode("ascii", "ignore").decode().lower()
        plain = re.sub(r"[^a-z0-9-]", "", plain).lstrip("0123456789-")
        return plain[:32]

    @Slot(str, result=str)
    def nameFor(self, full):
        return self.suggestName(full)

    def _check_password(self, secret, again):
        if len(secret) < 8:
            self.failed.emit(_("Use at least 8 characters."))
            return False
        if secret != again:
            self.failed.emit(_("The two passwords are not the same."))
            return False
        return True

    @Slot(str, str, bool, str, str)
    def add(self, full, name, admin, secret, again):
        full, name = full.strip(), name.strip()
        if not re.match(r"^[a-z][a-z0-9-]{0,31}$", name):
            self.failed.emit(_("A user name has lower-case letters, digits and hyphens, and starts with a letter."))
            return
        if any(u["name"] == name for u in self._people) or name in ("root", "admin"):
            self.failed.emit(_("This user name is taken."))
            return
        if re.search(r"[:,=]", full):
            self.failed.emit(_("The name cannot hold : , or =."))
            return
        if not self._check_password(secret, again):
            return
        self._helper("add", ["add", name, full, "admin" if admin else "standard"],
                     _("%s can log in now.") % (full or name), stdin=secret + "\n")

    @Slot(str, str, str)
    def setPassword(self, name, secret, again):
        if self._check_password(secret, again):
            self._helper("password", ["password", name], _("The password is changed."), stdin=secret + "\n")

    @Slot(str, str)
    def setFullName(self, name, full):
        full = full.strip()
        if re.search(r"[:,=]", full):
            self.failed.emit(_("The name cannot hold : , or =."))
            return
        self._helper("fullname", ["fullname", name, full], _("The name is changed."))

    @Slot(str, bool)
    def remove(self, name, delete_files):
        self._helper("remove", ["remove", name, "delete" if delete_files else "keep"],
                     _("%s is removed.") % name)

    @Slot(str, str, bool)
    def setMember(self, name, group, on):
        self._helper("member", ["join" if on else "leave", name, group],
                     (_("%(name)s is in %(group)s now.") if on else _("%(name)s is no longer in %(group)s."))
                     % {"name": name, "group": group})

    @Slot(str)
    def addGroup(self, group):
        group = group.strip().lower()
        if not re.match(r"^[a-z][a-z0-9_-]{0,31}$", group):
            self.failed.emit(_("A group name has lower-case letters, digits, - and _, and starts with a letter."))
            return
        self._helper("group", ["group-add", group], _("The group %s is made.") % group)

    @Slot(str)
    def removeGroup(self, group):
        self._helper("group", ["group-remove", group], _("The group %s is removed.") % group)

    people = Property("QVariantList", lambda self: self._people, notify=changed)
    groups = Property("QVariantList", lambda self: self._groups, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)
    admin = Property(bool, lambda self: self._amAdmin(), notify=changed)
    unlocked = Property(bool, lambda self: self._secret is not None, notify=changed)


class About(QObject):
    """What this computer is: model, memory, storage, versions, address."""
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
            {"label": _("Model"), "value": computer()["name"]},
            {"label": _("Memory"), "value": loc.formattedDataSize(mem, 0, QLocale.DataSizeTraditionalFormat)},
            {"label": _("Storage"), "value": _("%s free of %s") % (
                loc.formattedDataSize(disk.free, 1, QLocale.DataSizeTraditionalFormat),
                loc.formattedDataSize(disk.total, 1, QLocale.DataSizeTraditionalFormat))},
            {"label": _("System"), "value": " · ".join(filter(None, (
                computer()["kind"] == "pi" and "Raspberry Pi OS Lite", issue, os_name)))},
            {"label": "Lychee Desktop", "value": version or _("development version")},
            {"label": _("Network address"), "value": run("hostname", "-I").split(" ")[0] or "—"},
        ]

    rows = Property("QVariantList", lambda self: self._rows, constant=True)


# The pages in their groups, and their names. Compass reads the same file.
PAGE_LIST = json.loads((HERE / "pages.json").read_text(encoding="utf-8"))
PAGES = tuple(p["key"] for c in PAGE_LIST["categories"] for p in c["pages"])
# Pieces of a page that open by their own name: {"firewall": "access"}
PARTS = {part["key"]: p["key"] for c in PAGE_LIST["categories"] for p in c["pages"] for part in p.get("parts", ())}


def start_page(argv):
    """The page to open, asked for by its name, e.g. --screens. Without one: "", the overview."""
    asked = next((a[2:] for a in argv if a.startswith("--") and (a[2:] in PAGES or a[2:] in PARTS)), "")
    return PARTS.get(asked, asked)


def start_part(argv):
    """The piece of that page to show first: --firewall, or --plugged of Default apps. Without one: ""."""
    return next((a[2:] for a in argv if a.startswith("--") and (a[2:] in PARTS or a == "--plugged")), "")


def main():
    for name, path in APPS.items():      # pages of Settings until 1.20.0 and 1.21.0
        if "--" + name in sys.argv[1:]:
            os.execv(sys.executable, [sys.executable, str(path)])
    app = make_app("Settings", "lychee-settings", HERE / "settings.svg")
    look = Look()
    start = start_page(sys.argv)
    network, wifi = Network(), Wifi()
    wifi.joined.connect(network.refresh)
    engine = load_window(app, HERE / "qml" / "Main.qml", {
        "theme": Theme(), "look": look, "editor": ThemeEditor(look), "system": System(), "screens": Screens(),
        "accessibility": Accessibility(), "input": Input(), "shortcuts": Shortcuts(), "printers": Printers(), "lock": Lock(), "notifications": Notifications(),
        "formats": Formats(), "performance": Performance(), "boot": Boot(), "about": About(), "network": network, "wifi": wifi, "users": Users(),
        "sound": Sound(), "battery": Battery(), "bluetooth": BluetoothDevices(),
        "defaults": DefaultApps(), "sharing": Sharing(), "firewall": Firewall(), "vpn": Vpn(),
        "computer": Computer(), "pageList": PAGE_LIST, "startPage": start, "startPart": start_part(sys.argv),
    })
    return run_app(app, engine)


if __name__ == "__main__":
    sys.exit(main())

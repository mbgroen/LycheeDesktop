#!/usr/bin/env python3
"""Setup: the first start of a Lychee Desktop image.

Raspberry Pi Imager offers no settings (user, Wi-Fi) for an image it does not
list itself, so the image starts without anyone who can log in. Then LightDM
starts this app instead of the login screen (session/lychee-greeter-start), as
the user lightdm, in a labwc of its own. It asks for the language, keyboard,
time zone, Wi-Fi, theme, the apps to keep and the first person, makes that person through the
root helper lychee-setup (which uses lychee-system, lychee-time and Raspberry
Pi's own userconf), and then logs in to Lychee Desktop through LightDM.

    setup.py           as LightDM's greeter, on the first start
    setup.py --demo    a window to try it in a normal session: the helper only
                       says what it would do (--dry-run), nothing changes
    setup.py --demo --step 2    start at a step (0-5), for screenshots
"""

import json
import os
import re
import socket
import subprocess
import sys
import threading
import unicodedata
from pathlib import Path

from PySide6.QtCore import QLocale, QObject, QProcess, Property, QTimer, Signal, Slot

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))
sys.path.insert(0, str(HERE.parent / "greeter"))
sys.path.insert(0, str(HERE.parent / "settings"))

import netname                                          # noqa: E402
import lychee_app                                       # noqa: E402
import screens      # noqa: E402
from lychee_app import _, load_window, make_app, run_app      # noqa: E402
import greeter                                          # noqa: E402  the landscape and languages
import settings                                         # noqa: E402  the lists of languages, keyboards…

DEMO = "--demo" in sys.argv
SESSION = "lychee"
HELPER = (HERE.parent.parent / "session" / "lychee-setup") if DEMO else Path("/usr/libexec/lychee/lychee-setup")
USER_NAME = re.compile(r"^[a-z][a-z0-9-]{0,31}$")    # as Raspberry Pi's userconf

# Keyboard layouts that differ from the country of a language
KEYBOARDS = {"nl_NL": "us", "en_US": "us", "en_GB": "gb", "en_IE": "ie", "nl_BE": "be",
             "fr_BE": "be", "de_AT": "at", "de_CH": "ch", "fr_CH": "ch", "pt_BR": "br",
             "da_DK": "dk", "sv_SE": "se", "nb_NO": "no", "cs_CZ": "cz", "uk_UA": "ua",
             "el_GR": "gr", "ja_JP": "jp", "ko_KR": "kr", "zh_CN": "cn", "zh_TW": "tw"}

# Networks to show in the demo, so screenshots never show real ones
DEMO_NETWORKS = [
    {"ssid": "Living room", "signal": 82, "secure": True, "active": False},
    {"ssid": "Kitchen 5G", "signal": 64, "secure": True, "active": False},
    {"ssid": "Library guests", "signal": 38, "secure": False, "active": False},
]


def read(path, default=""):
    try:
        return Path(path).read_text()
    except OSError:
        return default


def start_language():
    """The language of the Pi; in the demo the one of this session (LANG)."""
    lang = os.environ.get("LANG", "")
    if DEMO and re.fullmatch(r"[a-z]{2,3}_[A-Z]{2}\.UTF-8", lang):
        return lang
    return greeter.system_language()


def first_zone(country):
    """The main time zone of a country, from the time zone tables."""
    for table in ("/usr/share/zoneinfo/zone.tab", "/usr/share/zoneinfo/zone1970.tab"):
        for line in read(table).splitlines():
            parts = line.split("\t")
            if len(parts) >= 3 and not line.startswith("#") and country in parts[0].split(","):
                return parts[2]
    return ""


def suggest_user_name(full):
    """'Anna de Vries' → 'anna': the first name in plain letters."""
    plain = unicodedata.normalize("NFKD", full).encode("ascii", "ignore").decode().lower()
    words = re.findall(r"[a-z0-9]+", plain)
    name = words[0] if words else ""
    name = name.lstrip("0123456789")[:32]
    return name


def host_name():
    """The name the Pi has now; in the demo the one of a new Pi, so pictures never show a real one."""
    return "raspberrypi" if DEMO else socket.gethostname().split(".")[0]


# The apps you can leave out (lychee-setup knows the same packages), each with the packages that are it
APPS = [("photos", ["lychee-photos"]), ("music", ["lychee-music"]), ("camera", ["lychee-camera"]), ("pilab", ["lychee-pilab"]),
        ("assistant", ["lychee-assistant"]), ("web", ["chromium", "rpi-chromium-mods"]), ("mail", ["geary"]),
        ("calendar", ["gnome-calendar"]), ("media", ["vlc"]), ("text", ["mousepad"]), ("code", ["code", "geany"])]


def installed(packages):
    if DEMO:
        return set(packages)
    out = subprocess.run(["dpkg-query", "-W", "-f", "${Package} ${db:Status-Status}\n", *packages], capture_output=True, text=True)
    return {line.split()[0] for line in out.stdout.splitlines() if line.endswith(" installed")}


class Setup(QObject):
    changed = Signal()
    wifiChanged = Signal()
    networksChanged = Signal()
    failed = Signal(str)
    piChanged = Signal()
    _piFound = Signal(str, dict)

    def __init__(self, engine_ref, look):
        super().__init__()
        self._engine = engine_ref
        self._look = look
        self._lists = settings.System()        # the same lists Settings offers
        keyboard = re.search(r'^XKBLAYOUT="?([^"\n]*)', read("/etc/default/keyboard"), re.M)
        zone = read("/etc/timezone").strip() or "Europe/London"
        self._c = {
            "language": start_language(),
            "keyboard": keyboard.group(1) if keyboard else "gb",
            "timezone": zone,
            "country": "",
            "theme": "Lychee",
        }
        self._c["country"] = self._country_of(self._c["language"])
        self._there = installed([p for _key, packages in APPS for p in packages])
        self._without = set()           # the apps you leave out: every app is on until you turn it off
        self._touched = set()           # chosen by hand: not suggested any more
        self._country_done = ""         # the Wi-Fi country the helper has set
        self._networks = []
        self._wifi = ""                 # "", "scanning", "joining"
        self._joined = ""
        self._wifi_error = ""
        self._hold = False              # a password is being typed: the list stands still
        self._cable = False
        self._hotspot = ""
        self._pi = (host_name(), {})           # the suggested name of the Pi, and the addresses that work already
        self._piFound.connect(self._take_pi)
        self._busy = False
        self._progress = ""
        self._password = ""
        self._user = ""
        self._procs = set()
        self._scan_timer = QTimer(self, interval=15000, timeout=self._scan_again)
        self._virtual = self._virtual_screens()      # no monitor: the screen you see over VNC
        self._screen = self._screen_now()
        self._ld = None
        if not DEMO:
            import gi
            gi.require_version("LightDM", "1")
            from gi.repository import LightDM
            self._ld = LightDM.Greeter()
            self._ld.connect("show-prompt", self._on_prompt)
            self._ld.connect("show-message", self._on_message)
            self._ld.connect("authentication-complete", self._on_complete)
            self._ld.connect_to_daemon_sync()

    # -- the helper ---------------------------------------------------------------
    def _helper(self, args, done, stdin=None):
        """Runs lychee-setup through sudo (in the demo: --dry-run, no sudo).
        done(ok, output, error) is called when it has finished."""
        proc = QProcess(self)
        self._procs.add(proc)

        def finished(code, _status):
            out = bytes(proc.readAllStandardOutput()).decode(errors="replace")
            err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
            self._procs.discard(proc)
            proc.deleteLater()
            if DEMO and out.strip():
                print(out.rstrip())
            done(code == 0, out, err or _("no permission"))

        proc.finished.connect(finished)
        if DEMO:
            proc.start("sh", [str(HELPER), "--dry-run", *args])
        else:
            proc.start("sudo", ["-n", str(HELPER), *args])
        if stdin is not None:
            proc.write(stdin.encode())
        proc.closeWriteChannel()

    # -- the screen of a Pi without a monitor ------------------------------------------
    SCREEN_SIZES = ("1280x720", "1600x900", "1920x1080", "2560x1440")

    @staticmethod
    def _virtual_screens():
        """The names of the screens when there is no monitor (only virtual ones), else []."""
        try:
            outs = [o for o in json.loads(subprocess.run(["wlr-randr", "--json"], capture_output=True,
                                                         text=True, timeout=5).stdout or "[]")
                    if o.get("enabled", True)]
        except (OSError, ValueError, subprocess.SubprocessError):
            return []
        names = [o["name"] for o in outs]
        return names if names and all(n.startswith(("NOOP", "HEADLESS")) for n in names) else []

    def _screen_now(self):
        size = read("/etc/lychee/screen-size").strip()
        return size if size in self.SCREEN_SIZES else "1600x900"

    @Slot(str)
    def setScreenSize(self, size):
        """At once (you see it change in the VNC window) and for every later start."""
        if size not in self.SCREEN_SIZES or not self._virtual:
            return
        for name in self._virtual:
            QProcess.startDetached("wlr-randr", ["--output", name, "--custom-mode", size])
        self._screen = size
        self.changed.emit()
        self._helper(["screen-size", size], lambda ok, _out, err: None if ok else self.failed.emit(err))

    hotspot = Property(str, lambda self: self._hotspot, notify=wifiChanged)
    hostName = Property(str, lambda self: host_name(), constant=True)
    virtualScreen = Property(bool, lambda self: bool(self._virtual), constant=True)
    screenSize = Property(str, lambda self: self._screen, notify=changed)

    # -- language, keyboard, time zone ----------------------------------------------
    @Slot(str, result="QVariantList")
    def choices(self, kind):
        return self._lists.choices(kind)

    def _country_of(self, language):
        country = language.split(".")[0].split("_")[1] if "_" in language else ""
        return country if any(c["value"] == country for c in self.choices("countries")) else ""

    @Slot(str, str)
    def choose(self, key, value):
        if key not in self._c or not value:
            return
        self._c[key] = value
        self._touched.add(key)
        if key == "language":
            self._suggest(value)
            greeter.use_language(value)
            engine = self._engine()
            if engine is not None:
                engine.retranslate()
        elif key == "keyboard":
            self._use_keyboard(value)
        elif key == "theme":
            self._look.use(greeter.THEMES.get(value, greeter.THEMES["Lychee"]))
        elif key == "country":
            self._country_done = ""
            self.startWifi()
        self.changed.emit()

    def _suggest(self, language):
        """Keyboard, time zone and Wi-Fi country that go with a language,
        unless they were chosen by hand."""
        code = language.split(".")[0]
        country = self._country_of(language)
        if "keyboard" not in self._touched:
            layout = KEYBOARDS.get(code) or country.lower()
            if any(k["value"] == layout for k in self.choices("keyboards")):
                self._c["keyboard"] = layout
                self._use_keyboard(layout)
        if country and "timezone" not in self._touched:
            self._c["timezone"] = first_zone(country) or self._c["timezone"]
        if country and "country" not in self._touched:
            self._c["country"] = country

    def _use_keyboard(self, layout):
        """Typing in Setup uses the new layout at once: labwc reads it again
        from its environment file (a copy made by lychee-greeter-start)."""
        conf = os.environ.get("LYCHEE_SETUP_CONFIG")
        if not conf or not re.fullmatch(r"[a-z]{2,10}", layout):
            return
        env = Path(conf) / "environment"
        lines = [l for l in read(env).splitlines() if not l.startswith("XKB_DEFAULT_LAYOUT=")]
        lines.append(f"XKB_DEFAULT_LAYOUT={layout}")
        try:
            env.write_text("\n".join(lines) + "\n")
        except OSError:
            return
        QProcess.startDetached("labwc", ["--reconfigure"])

    # -- Wi-Fi --------------------------------------------------------------------
    @Slot()
    def startWifi(self):
        """On the Wi-Fi page: set the country (Wi-Fi stays off without it), then look."""
        self._cable = self._has_cable()
        self._hotspot = self._own_network()
        if DEMO or self._country_done == self._c["country"] or not self._c["country"]:
            self.scanWifi()
        else:
            self._wifi = "scanning"
            self.wifiChanged.emit()
            country = self._c["country"]

            def done(ok, _out, err):
                if ok:
                    self._country_done = country
                else:
                    self._wifi_error = _("That did not work: %s") % err
                self.scanWifi()
            self._helper(["wifi-country", country], done)
        self._scan_timer.start()

    @Slot()
    def stopWifi(self):
        self._scan_timer.stop()

    @Slot(bool)
    def holdWifi(self, on):
        self._hold = on

    def _scan_again(self):
        if not self._hold:
            self.scanWifi()

    @Slot()
    def scanWifi(self):
        if self._wifi == "joining":
            return
        self._wifi = "scanning"
        self.wifiChanged.emit()
        if DEMO:
            QTimer.singleShot(700, lambda: self._scanned(True, "", ""))
            return
        self._helper(["wifi-list"], self._scanned)

    def _scanned(self, ok, out, _err):
        if self._wifi == "scanning":
            self._wifi = ""
        if DEMO:
            nets = [dict(n, active=n["ssid"] == self._joined) for n in DEMO_NETWORKS]
        else:
            seen = {}
            for line in out.splitlines():
                # SIGNAL:SECURITY:IN-USE:SSID, with \: for a colon in a field
                parts = re.split(r"(?<!\\):", line, maxsplit=3)
                if len(parts) < 4 or not parts[3]:
                    continue
                ssid = parts[3].replace("\\:", ":").replace("\\\\", "\\")
                net = {"ssid": ssid, "signal": int(parts[0] or 0),
                       "secure": parts[1] not in ("", "--"), "active": parts[2].strip() == "*"}
                if ssid not in seen or net["signal"] > seen[ssid]["signal"] or net["active"]:
                    seen[ssid] = net
            nets = list(seen.values())
            active = next((n["ssid"] for n in nets if n["active"]), "")
            if active:
                self._joined = active
        # By bars, not by the exact strength: otherwise the list never stands still
        for net in nets:
            net["bars"] = min(4, net.pop("signal") // 25 + 1)
        nets.sort(key=lambda n: (not n["active"], -n["bars"], n["ssid"].lower()))
        if nets[:30] != self._networks:
            self._networks = nets[:30]
            self.networksChanged.emit()
        self.wifiChanged.emit()

    @staticmethod
    def _own_network():
        """The name of the Pi's own Wi-Fi network while it is open (lychee-firstnet), else ""."""
        if DEMO:
            return os.environ.get("LYCHEE_DEMO_HOTSPOT", "")
        return read("/run/lychee-hotspot").split(" ")[0].strip()

    @staticmethod
    def _has_cable():
        try:
            out = subprocess.run(["nmcli", "-t", "-f", "TYPE,STATE", "device"],
                                 capture_output=True, text=True, timeout=5).stdout
        except (OSError, subprocess.SubprocessError):
            return False
        return any(l.startswith("ethernet:connected") for l in out.splitlines())

    @Slot(str, str)
    def joinWifi(self, ssid, password):
        if self._wifi == "joining" or not ssid:
            return
        self._wifi = "joining"
        self._wifi_error = ""
        self.wifiChanged.emit()

        def done(ok, _out, err):
            self._wifi = ""
            if ok:
                self._joined = ssid
            else:
                self._wifi_error = self._why(err)
            self.scanWifi()
        if DEMO:
            QTimer.singleShot(1200, lambda: done(password == "demo" or not password, "",
                                                  "password"))
            return
        self._helper(["wifi-connect", ssid], done, stdin=password + "\n")

    @staticmethod
    def _why(err):
        """What went wrong, from the last word lychee-wifi-join said."""
        why = {"password": _("That password is not right."),
               "length": _("A Wi-Fi password has 8 to 63 characters."),
               "enterprise": _("This network also asks for a user name, as at a school or a company. Choose another one."),
               "address": _("The network gives this Pi no address. Try again, or restart the router."),
               "reach": _("This network is out of reach now. Move closer and try again.")}
        return why.get(err.split()[-1] if err else "", _("Joining this network did not work. Try again."))

    # -- you ------------------------------------------------------------------------
    @Slot(str, result=str)
    def suggestUserName(self, full):
        return suggest_user_name(full)

    @Slot(str, str, str, result=str)
    def check(self, user, password, again):
        """What is wrong with these, or an empty text."""
        if not user:
            return _("Choose a user name.")
        if not USER_NAME.fullmatch(user) or user in ("root", "lightdm", "nobody"):
            return _("A user name has lower-case letters, digits and hyphens, and starts with a letter.")
        if not password:
            return _("Choose a password.")
        if password != again:
            return _("The two passwords are not the same.")
        return ""

    @Slot()
    def lookPi(self):
        """The name the router has for this Pi, and by which address others find it with that name or the
        one it has now. In a thread: a DNS server that does not answer must not hold up typing."""
        if DEMO:
            self._take_pi("raspberrypi", {})
            return

        def look():
            name = netname.dhcp_name()
            found = {n.lower(): netname.dns_name(n) for n in {name, host_name()} if n}
            self._piFound.emit(name, {n: a for n, a in found.items() if a})
        threading.Thread(target=look, daemon=True).start()

    def _take_pi(self, name, addresses):
        self._pi = (name or host_name(), addresses)
        self.piChanged.emit()

    piName = Property(str, lambda self: self._pi[0], notify=piChanged)
    # {"pi5": "pi5.lan"}; any other name is found as name.local as soon as Setup has given it: the DNS
    # server of the network learns a new name only when the Pi restarts
    piAddresses = Property("QVariantMap", lambda self: self._pi[1], notify=piChanged)

    # -- the apps -------------------------------------------------------------------
    def _apps(self):
        """What the list shows: [{"key", "name", "hint", "on"}]."""
        words = {
            "photos": (_("Photos"), _("Look at, sort and edit your photos and videos")),
            "music": (_("Music"), _("Internet radio, your own music and music on your network")),
            "camera": ("Camera Studio", _("Take photos, videos and timelapses with your camera")),
            "pilab": ("Pi Lab", _("Look at and try out the GPIO pins, with example code")),
            "assistant": ("Pit Crew", _("Ask questions and let an assistant work with your files")),
            "web": (_("Web"), "Chromium"), "mail": (_("Mail"), "Geary"), "calendar": (_("Calendar"), "GNOME Calendar"),
            "media": (_("Media"), "VLC"), "text": (_("Text editor"), "Mousepad"),
            "code": (_("Code"), "Visual Studio Code" if "code" in self._there and not DEMO else "Geany"),
        }
        return [{"key": key, "name": words[key][0], "hint": words[key][1], "on": key not in self._without}
                for key, packages in APPS if self._there & set(packages)]

    apps = Property("QVariantList", _apps, notify=changed)

    @Slot(str)
    def toggleApp(self, key):
        self._without ^= {key}
        self.changed.emit()

    # -- finishing ------------------------------------------------------------------
    @Slot(str, str, str, str)
    def finish(self, full, user, password, pi):
        if self._busy or self.check(user, password, password):
            return
        self._busy = True
        self._user, self._password = user, password
        c = self._c
        steps = [
            (_("Setting the language…"), ["language", c["language"]], None),
            (_("Setting the keyboard…"), ["keyboard", c["keyboard"]], None),
            (_("Setting the time zone…"), ["timezone", c["timezone"]], None),
        ]
        if c["country"] and c["country"] != self._country_done:
            steps.append((_("Setting the Wi-Fi country…"), ["wifi-country", c["country"]], None))
        if pi and pi != host_name():      # before the account: after that the helper refuses everything
            steps.append((_("Setting the name of the Pi…"), ["hostname", pi], None))
        gone = [p for key, packages in APPS if key in self._without for p in packages if p in self._there]
        if gone:                          # the same: only while nobody can log in
            steps.append((_("Removing the apps you left out…"), ["remove-apps", *gone], None))
        steps.append((_("Making your account…"), ["user", user, full.strip(), c["theme"], self._look.textChoice,
                                                 "high" if self._look.highContrast else "normal"], password + "\n"))
        self._run_steps(steps)

    def _run_steps(self, steps):
        if not steps:
            self._progress = _("Starting Lychee Desktop…")
            self.changed.emit()
            self._log_in()
            return
        text, args, stdin = steps[0]
        self._progress = text
        self.changed.emit()

        def done(ok, _out, err):
            if ok:
                self._run_steps(steps[1:])
            else:
                self._busy = False
                self._progress = ""
                self.changed.emit()
                self.failed.emit(_("That did not work: %s") % err)
        self._helper(args, done, stdin)

    def _log_in(self):
        if DEMO:
            print("would log in as", self._user, "in", self._c["language"], "with the theme", self._c["theme"])
            QTimer.singleShot(1500, lambda: sys.exit(0))
            return
        if self._ld.get_in_authentication():
            self._ld.cancel_authentication()
        self._ld.authenticate(self._user)

    def _on_prompt(self, _greeter, _text, _kind):
        self._ld.respond(self._password)

    def _on_message(self, _greeter, text, kind):
        if kind == greeter_module_error():
            self.failed.emit(text)

    def _on_complete(self, _greeter):
        self._password = ""
        if self._ld.get_is_authenticated():
            self._ld.set_language(self._c["language"])
            try:
                self._ld.start_session_sync(SESSION)
                return
            except Exception as e:     # noqa: BLE001 - LightDM gives a GLib.Error
                self.failed.emit(_("The desktop did not start: %s") % e)
        else:
            self.failed.emit(_("Your account is ready, but logging in did not work. Restart the Pi and log in."))
        self._busy = False
        self._progress = ""
        self.changed.emit()

    @Slot(str)
    def power(self, what):
        if DEMO:
            print("would", what)
            return
        from gi.repository import LightDM
        if what == "restart" and LightDM.get_can_restart():
            LightDM.restart()
        elif what == "shutdown" and LightDM.get_can_shutdown():
            LightDM.shutdown()

    def _value(key, notify=changed):
        return Property(str, lambda self: self._c[key], notify=notify)

    language, keyboard, timezone = _value("language"), _value("keyboard"), _value("timezone")
    country, themeName = _value("country"), _value("theme")
    themes = Property("QVariantList", lambda self: settings.THEMES, constant=True)
    busy = Property(bool, lambda self: self._busy, notify=changed)
    progress = Property(str, lambda self: self._progress, notify=changed)
    networks = Property("QVariantList", lambda self: self._networks, notify=networksChanged)
    wifiState = Property(str, lambda self: self._wifi, notify=wifiChanged)
    wifiError = Property(str, lambda self: self._wifi_error, notify=wifiChanged)
    joined = Property(str, lambda self: self._joined, notify=wifiChanged)
    cable = Property(bool, lambda self: self._cable, notify=wifiChanged)


def greeter_module_error():
    from gi.repository import LightDM
    return LightDM.MessageType.ERROR


def start_step():
    if DEMO and "--step" in sys.argv[:-1]:
        try:
            return max(0, min(5, int(sys.argv[sys.argv.index("--step") + 1])))
        except ValueError:
            pass
    return 0


def main():
    greeter.use_language(start_language())
    app = make_app("Lychee Setup", "lychee-setup", HERE.parent / "settings" / "settings.svg")
    if not DEMO:
        screens.follow(app)
    app.installTranslator(app._translator)    # also when the Pi starts in English
    holder = {}
    look = greeter.Look(greeter.THEMES["Lychee"])       # always light
    setup = Setup(lambda: holder.get("engine"), look)
    engine = load_window(app, HERE / "qml" / "Main.qml", {
        "setup": setup, "theme": look, "demo": DEMO, "startStep": start_step(),
    })
    if engine is None:
        return 1
    holder["engine"] = engine
    return run_app(app, engine)


if __name__ == "__main__":
    sys.exit(main())

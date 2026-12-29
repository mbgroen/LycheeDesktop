#!/usr/bin/env python3
"""The login screen of Lychee Desktop: a LightDM greeter in QML.

LightDM starts it (through the labwc of session/greeter) as the user
lightdm. It shows the landscape of the theme that was chosen last
(/var/lib/lychee/greeter, written by lychee-system), in the language of the
person logging in, with a choice of language for the session.

    greeter.py           as LightDM's greeter
    greeter.py --demo    a window to try it in a normal session; the password is "demo"

With --demo, LYCHEE_GREETER_PEOPLE="Anna,Bob" pretends there are these people.

Who logged in last, and the text size and contrast chosen here, are kept in the cache of the
user lightdm.
"""

import json
import os
import subprocess
import sys
from pathlib import Path

from PySide6.QtCore import QLocale, QObject, Property, QTimer, Signal, Slot

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))

import lychee_app                                                   # noqa: E402
from themes import SCENE, THEMES, is_night, palette, read_greeter          # noqa: E402,F401  (Setup uses THEMES)
import screens                                                               # noqa: E402
from lychee_app import _, load_window, make_app, run_app                     # noqa: E402

DEMO = "--demo" in sys.argv
SESSION = "lychee"
TEXT_SIZES = ("1", "1.15", "1.5")       # of Readability.qml; the same names as in Settings


class Look(lychee_app.Design):
    """The design language on the login screen and in Setup: the colours of a theme, and the text size and
    contrast chosen there (Readability.qml), kept in the cache of the user lightdm."""
    chosen = Signal()

    def __init__(self, theme, night=False):
        super().__init__()
        self._choice, self._high = read_reading()
        self._text = float(self._choice)
        self.use(theme, night)

    def use(self, theme, night=False):
        self._colours, self._dark = theme, night
        self._scene = theme["night"] if night else {k: theme[k] for k in SCENE}
        self._palette = palette(theme, night, self._high)
        self.changed.emit()

    @Slot(str, bool)
    def read(self, size, high):
        if size not in TEXT_SIZES:
            return
        self._choice, self._text, self._high = size, float(size), high
        keep("reading", json.dumps({"text": size, "contrast": high}))
        self.use(self._colours, self._dark)
        self.chosen.emit()

    def follow(self, mode):
        """Light, dark or automatic: that one follows the clock, also when the time
        only comes in from the internet while the login screen is there."""
        def look():
            if is_night(mode) != self._dark:
                self.use(self._colours, not self._dark)
        look()
        if mode == "auto":
            self._watch = QTimer(self, interval=5000)
            self._watch.timeout.connect(look)
            self._watch.start()

    textChoice = Property(str, lambda self: self._choice, notify=chosen)


def system_language():
    """LANG of the whole Pi, as Settings sets it."""
    try:
        for line in Path("/etc/default/locale").read_text().splitlines():
            if line.startswith("LANG="):
                return line[5:].strip().strip('"')
    except OSError:
        pass
    return "en_GB.UTF-8"


def available_languages():
    """Languages Lychee is translated into, and that the Pi can use (generated
    locales). English is always there."""
    try:
        have = subprocess.run(["locale", "-a"], capture_output=True, text=True).stdout.split()
    except OSError:
        have = []
    have = {h.replace(".utf8", ".UTF-8") for h in have if h.endswith(".utf8")}
    translated = {"en"} | {p.stem for p in (HERE.parent / "common" / "i18n").glob("*.json")}
    codes = [c for c in sorted(have) if c.split("_")[0] in translated and not c.startswith("C.")]
    names = {}
    for code in codes:
        name = QLocale(code.split(".")[0]).nativeLanguageName()
        names[code] = name[:1].upper() + name[1:]
    out = []
    for code in codes:
        name = names[code]
        if list(names.values()).count(name) > 1:   # the country only when two are called the same
            name += f" ({QLocale(code.split('.')[0]).nativeTerritoryName()})"
        out.append({"value": code, "label": name})
    return out


def network_name():
    """The name of the Pi on the network with its domain, like pi5.lan: from the
    system, or else the search domain the router gave (resolv.conf)."""
    import socket
    name = socket.gethostname()
    full = socket.getfqdn()
    if "." in full and full.split(".")[0] == name:
        return full
    try:
        for line in Path("/etc/resolv.conf").read_text().splitlines():
            parts = line.split()
            if len(parts) > 1 and parts[0] in ("search", "domain"):
                return f"{name}.{parts[1]}"
    except OSError:
        pass
    return name


def cache(name):
    folder = os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache"
    return Path(folder) / "lychee-greeter" / name


def keep(name, text):
    """Remembering is a convenience: logging in goes on when it cannot be written."""
    try:
        path = cache(name)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text + "\n")
    except OSError as e:
        print(name, "not kept:", e, file=sys.stderr)


def last_user_file():
    return cache("last-user")


def read_last_user():
    try:
        return last_user_file().read_text().strip()
    except (OSError, UnicodeError):
        return ""


def write_last_user(name):
    keep("last-user", name)


def read_reading():
    """The text size and whether the contrast is high, as chosen last on the login screen or in Setup."""
    try:
        saved = json.loads(cache("reading").read_text())
        size = saved.get("text")
        return size if size in TEXT_SIZES else "1", saved.get("contrast") is True
    except (OSError, ValueError, AttributeError):
        return "1", False


def first_choice(users, hint, last):
    """Who is chosen at the start: the one LightDM names, else who logged in
    last, else the first person."""
    names = [u["name"] for u in users]
    return next((n for n in (hint, last) if n in names), names[0] if names else "")


def clock_choice():
    """12 or 24 hours, as chosen last on the desktop, or "auto": as the
    language of the person logging in writes it."""
    try:
        value = Path("/var/lib/lychee/greeter-clock").read_text().strip()
    except OSError:
        value = ""
    return value if value in ("12", "24") else "auto"


def use_language(code):
    """Switches the texts of the greeter to this language."""
    os.environ["LANGUAGE"] = code.split(".")[0]
    table, lychee_app.TRANSLATED_TO = lychee_app.load_translations()   # its language has its own plurals
    lychee_app.TRANSLATIONS.clear()
    lychee_app.TRANSLATIONS.update(table)


class Greeter(QObject):
    """Logging in through LightDM: one user at a time, a password, the session."""
    changed = Signal()
    hostnameChanged = Signal()
    failed = Signal(str)

    def __init__(self, engine_ref):
        super().__init__()
        self._engine = engine_ref
        self._busy = False
        # The login screen often starts before Wi-Fi is up, when the Pi does not know
        # its domain yet: look again every few seconds until the name has one.
        self._hostname = network_name()
        self._hostname_timer = QTimer(self)
        self._hostname_timer.setInterval(3000)
        self._hostname_timer.timeout.connect(self._check_hostname)
        if "." not in self._hostname:
            self._hostname_timer.start()
        self._users = []
        self._user = ""
        self._language = ""
        self._pending = ""
        self._ld = None
        hint = ""
        if DEMO:
            people = os.environ.get("LYCHEE_GREETER_PEOPLE") or os.environ.get("USER", "pi")
            self._users = [{"name": p.strip(), "label": p.strip()} for p in people.split(",") if p.strip()]
        else:
            import gi
            gi.require_version("LightDM", "1")
            from gi.repository import LightDM
            self._LightDM = LightDM
            self._ld = LightDM.Greeter()
            self._ld.connect("show-prompt", self._on_prompt)
            self._ld.connect("show-message", self._on_message)
            self._ld.connect("authentication-complete", self._on_complete)
            self._ld.connect_to_daemon_sync()
            for u in LightDM.UserList.get_instance().get_users():
                self._users.append({"name": u.get_name(), "label": u.get_display_name() or u.get_name(),
                                    "language": u.get_language() or ""})
            hint = self._ld.get_select_user_hint() or ""
        self._languages = available_languages()
        self.chooseUser(first_choice(self._users, hint, read_last_user()))

    # -- choosing ---------------------------------------------------------------
    @Slot(str)
    def chooseUser(self, name):
        if self._busy:        # logging in: it stays this person
            return
        self._user = name
        user = next((u for u in self._users if u["name"] == name), {})
        self.chooseLanguage(user.get("language") or system_language())

    @Slot(str)
    def chooseLanguage(self, code):
        if code not in [l["value"] for l in self._languages] and self._languages:
            # not usable on this Pi: the same language in another country, or English
            same = [l["value"] for l in self._languages if l["value"].split("_")[0] == code.split("_")[0]]
            code = same[0] if same else self._languages[0]["value"]
        self._language = code
        use_language(code)
        engine = self._engine()
        if engine is not None:
            engine.retranslate()
        self.changed.emit()

    # -- logging in -------------------------------------------------------------
    @Slot(str)
    def logIn(self, password):
        if self._busy or not self._user:
            return
        self._busy = True
        self.changed.emit()
        if DEMO:
            QTimer.singleShot(600, lambda: self._demo_done(password == "demo"))
            return
        self._pending = password
        if self._ld.get_in_authentication():
            self._ld.cancel_authentication()
        self._ld.authenticate(self._user)

    def _demo_done(self, ok):
        self._busy = False
        self.changed.emit()
        if ok:
            write_last_user(self._user)
            print("would start session", SESSION, "for", self._user, "in", self._language)
            QTimer.singleShot(300, lambda: sys.exit(0))
        else:
            self.failed.emit(_("That password is not right. Try again."))

    def _on_prompt(self, _greeter, _text, kind):
        # kind SECRET is the password; we answer with what was typed
        self._ld.respond(self._pending)
        self._pending = ""

    def _on_message(self, _greeter, text, kind):
        if kind == self._LightDM.MessageType.ERROR:
            self.failed.emit(text)

    def _on_complete(self, _greeter):
        if self._ld.get_is_authenticated():
            if self._language:
                self._ld.set_language(self._language)
            write_last_user(self._user)     # first: LightDM stops us when the session starts
            try:
                self._ld.start_session_sync(SESSION)
                return
            except Exception as e:     # noqa: BLE001 - LightDM gives a GLib.Error
                self.failed.emit(_("The desktop did not start: %s") % e)
        else:
            self.failed.emit(_("That password is not right. Try again."))
        self._busy = False
        self.changed.emit()

    def _check_hostname(self):
        name = network_name()
        if name != self._hostname:
            self._hostname = name
            self.hostnameChanged.emit()
        if "." in name:
            self._hostname_timer.stop()

    # -- the power buttons ------------------------------------------------------
    @Slot(str)
    def power(self, what):
        if DEMO:
            print("would", what)
            return
        if what == "restart" and self._LightDM.get_can_restart():
            self._LightDM.restart()
        elif what == "shutdown" and self._LightDM.get_can_shutdown():
            self._LightDM.shutdown()

    users = Property("QVariantList", lambda self: self._users, constant=True)
    user = Property(str, lambda self: self._user, notify=changed)
    languages = Property("QVariantList", lambda self: self._languages, constant=True)
    language = Property(str, lambda self: self._language, notify=changed)
    busy = Property(bool, lambda self: self._busy, notify=changed)
    hostname = Property(str, lambda self: self._hostname, notify=hostnameChanged)


def main():
    use_language(system_language())
    app = make_app("Lychee login", "lychee-greeter", HERE.parent / "settings" / "settings.svg")
    if not DEMO:
        screens.follow(app)
    # make_app installs the translator only when there are translations at the start
    app.installTranslator(app._translator)
    holder = {}
    greeter = Greeter(lambda: holder.get("engine"))
    theme, mode = read_greeter()
    look = Look(theme, is_night(mode))
    look.follow(mode)
    engine = load_window(app, HERE / "qml" / "Main.qml", {
        "greeter": greeter, "theme": look, "demo": DEMO, "clockChoice": clock_choice(),
    })
    if engine is None:
        return 1
    holder["engine"] = engine
    greeter.chooseUser(greeter.user)     # now the window exists: translate it
    return run_app(app, engine)


if __name__ == "__main__":
    sys.exit(main())

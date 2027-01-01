#!/usr/bin/env python3
"""The login screen of Lychee Desktop: a LightDM greeter in QML.

LightDM starts it (through the labwc of session/greeter) as the user
lightdm. It shows the landscape of the theme that was chosen last
(/var/lib/lychee/greeter, written by lychee-system), in the language of the
person logging in, with a choice of language for the session.

    greeter.py           as LightDM's greeter
    greeter.py --demo    a window to try it in a normal session; the password is "demo"

With --demo, LYCHEE_GREETER_PEOPLE="Anna,Bob" pretends there are these people, and
LYCHEE_GREETER_HERE="Anna" that these are logged in, LYCHEE_GREETER_VIEWERS="Anna" that these watch with VNC.

After Switch person (shell/Seat.qml) it runs next to the desktop of who is logged in. When
that person logs in here, LightDM goes back to that desktop instead of starting a second one.

Who logged in last, and the text size and contrast chosen here, are kept in the cache of the
user lightdm.
"""

import json
import os
import socket
import subprocess
import sys
import threading
from pathlib import Path

from PySide6.QtCore import QLocale, QObject, Property, QTimer, Signal, Slot

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))

import lychee_app                                                   # noqa: E402
from netname import network_name                                             # noqa: E402
from themes import SCENE, THEMES, is_night, palette, read_greeter          # noqa: E402,F401  (Setup uses THEMES)
import people                                                                # noqa: E402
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


def first_choice(users, hint, last, here=()):
    """Who is chosen at the start: the one LightDM names, else who logged in last, else the first
    person. When people are still logged in, `last` just made place: with a desktop that is still
    open (or never named, after an automatic login) for another person, without one for who was there before."""
    names = [u["name"] for u in users]
    if hint in names:
        return hint
    if here:
        others = [n for n in names if n != last] if last in here else [n for n in names if n not in here]
        if last in names and last not in here:
            others = [n for n in names if n in here]
        if others:
            return others[0]
    return last if last in names else names[0] if names else ""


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
    hereChanged = Signal()
    viewersChanged = Signal()
    hostnameChanged = Signal()
    _hostnameFound = Signal(str)
    failed = Signal(str)

    def __init__(self, engine_ref):
        super().__init__()
        self._engine = engine_ref
        self._busy = False
        # The login screen often starts before Wi-Fi is up, when the Pi does not know its domain
        # yet: look again every few seconds, for two minutes, until the network has one. In a thread:
        # a DNS server that does not answer must not hold up typing the password.
        self._hostname = socket.gethostname().split(".")[0] + ".local"
        self._hostname_tries = 40
        self._hostname_timer = QTimer(self)
        self._hostname_timer.setInterval(3000)
        self._hostname_timer.timeout.connect(self._look_hostname)
        self._hostnameFound.connect(self._take_hostname)
        self._hostname_timer.start()
        self._look_hostname()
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
        # Who still has a desktop open. This login screen can stay while they come and go
        self._here = []
        self._guard = None
        self.lookWho()
        if len(self._users) > 1:
            self._who_timer = QTimer(self, interval=10000)
            self._who_timer.timeout.connect(self.lookWho)
            self._who_timer.start()
        # Who watches with VNC: their connection ends when someone else logs in
        self._viewers = []
        self.lookViewers()
        self._viewers_timer = QTimer(self, interval=2000)
        self._viewers_timer.timeout.connect(self.lookViewers)
        self._viewers_timer.start()
        self.chooseUser(first_choice(self._users, hint, read_last_user(), self._here))

    def lookViewers(self):
        """Written by session/lychee-vnc-follow; only names of people who can log in count."""
        if DEMO:
            now = os.environ.get("LYCHEE_GREETER_VIEWERS", "").split(",")
        else:
            try:
                now = Path("/run/lychee-vnc/viewers").read_text().splitlines()
            except (OSError, UnicodeDecodeError):
                now = []
        known = {u["name"] for u in self._users}
        now = [n for n in now if n in known]
        if now != self._viewers:
            self._viewers = now
            self.viewersChanged.emit()

    # -- who is still logged in --------------------------------------------------
    @Slot()
    def lookWho(self):
        if DEMO:
            now = [p for p in os.environ.get("LYCHEE_GREETER_HERE", "").split(",") if p]
        else:
            now = people.logged_in() if len(self._users) > 1 else []
        if now != self._here:
            self._here = now
            self.hereChanged.emit()
        # Without this the power button turns the Pi off at once, with their programs
        if now and not DEMO and self._guard is None:
            try:
                self._guard = subprocess.Popen(
                    ["systemd-inhibit", "--what=handle-power-key:handle-suspend-key", "--who=Lychee Desktop",
                     "--why=Someone is still logged in", "cat"], stdin=subprocess.PIPE, stdout=subprocess.DEVNULL)
            except OSError as e:
                print("the power button is not guarded:", e, file=sys.stderr)
        elif not now and self._guard is not None:
            self._guard.stdin.close()
            self._guard.wait()
            self._guard = None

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

    def _look_hostname(self):
        self._hostname_tries -= 1
        if self._hostname_tries <= 0:
            self._hostname_timer.stop()
        threading.Thread(target=lambda: self._hostnameFound.emit(network_name()), daemon=True).start()

    def _take_hostname(self, name):
        if not name.endswith(".local"):
            self._hostname_timer.stop()
        if name != self._hostname:
            self._hostname = name
            self.hostnameChanged.emit()

    # -- the power buttons ------------------------------------------------------
    @Slot(str)
    def power(self, what):
        if DEMO:
            print("would", what)
            return
        if people.guarded():        # the queue of Market goes on behind the login screen
            self.failed.emit(_("Software is being installed. Try again when that is finished."))
            return
        if what == "restart" and self._LightDM.get_can_restart():
            self._LightDM.restart()
        elif what == "shutdown" and self._LightDM.get_can_shutdown():
            self._LightDM.shutdown()

    users = Property("QVariantList", lambda self: self._users, constant=True)
    user = Property(str, lambda self: self._user, notify=changed)
    languages = Property("QVariantList", lambda self: self._languages, constant=True)
    viewers = Property("QVariantList", lambda self: self._viewers, notify=viewersChanged)
    here = Property("QVariantList", lambda self: self._here, notify=hereChanged)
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

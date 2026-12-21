#!/usr/bin/env python3
"""The login screen of Lychee Desktop: a LightDM greeter in QML.

LightDM starts it (through the labwc of session/greeter) as the user
lightdm. It shows the landscape of the theme that was chosen last
(/var/lib/lychee/greeter, written by lychee-system), in the language of the
person logging in, with a choice of language for the session.

    greeter.py           as LightDM's greeter
    greeter.py --demo    a window to try it in a normal session; the password is "demo"
"""

import os
import subprocess
import sys
from pathlib import Path

from PySide6.QtCore import QLocale, QObject, Property, QTimer, Signal, Slot

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))

import lychee_app                                                   # noqa: E402
from lychee_app import _, load_window, make_app, run_app                     # noqa: E402

DEMO = "--demo" in sys.argv
STATE = Path("/var/lib/lychee/greeter")       # the last theme, from lychee-system
SESSION = "lychee"

# The themes: the colours of the landscape (as in shell/Theme.qml), by day and
# by night (dark mode: a dark sky with stars and a moon).
THEMES = {
    "Lychee": {"accent": "#B8304F", "dark": "#8E1F3B", "soft": "#FBE4EA",
               "sky1": "#FBEDE8", "sky2": "#F2D4DA", "sky3": "#DCC6D8", "sun": "#FFF6F2",
               "hill1": "#E7A9B8", "hill2": "#C86A85", "hill3": "#7E2E4A",
               "night": {"sky1": "#171329", "sky2": "#2E1C3A", "sky3": "#55294A", "sun": "#F7E9EC",
                         "hill1": "#6E2F4B", "hill2": "#4C1D35", "hill3": "#2A0F20"}},
    "Blueberry": {"accent": "#3559C7", "dark": "#233C8C", "soft": "#E1E8FA",
                  "sky1": "#F6D9C4", "sky2": "#E9C6C9", "sky3": "#B9B7D6", "sun": "#FBEBDC",
                  "hill1": "#8F9CC4", "hill2": "#5E6FA3", "hill3": "#33406E",
                  "night": {"sky1": "#0D1229", "sky2": "#1B2348", "sky3": "#383A6B", "sun": "#EEF0FF",
                            "hill1": "#3C4A80", "hill2": "#28335F", "hill3": "#151B3A"}},
    "Kiwi": {"accent": "#11806A", "dark": "#0B5E4E", "soft": "#DDEFEA",
             "sky1": "#F3F1DC", "sky2": "#DDEBD2", "sky3": "#BBD8C6", "sun": "#FBFAE8",
             "hill1": "#9DC8A5", "hill2": "#5E9C7A", "hill3": "#2C5D4A",
             "night": {"sky1": "#0B181E", "sky2": "#132E35", "sky3": "#22504D", "sun": "#F3F6E6",
                       "hill1": "#2D6656", "hill2": "#1C483C", "hill3": "#0E2822"}},
    "Orange": {"accent": "#C95A14", "dark": "#9A3F0A", "soft": "#FCE8D8",
           "sky1": "#FDF1E2", "sky2": "#FADCC2", "sky3": "#F0C2A8", "sun": "#FFF8EC",
           "hill1": "#F4B27C", "hill2": "#DE7A3E", "hill3": "#97401A",
           "night": {"sky1": "#1A1210", "sky2": "#33201A", "sky3": "#5A3424", "sun": "#FBEFE3",
                     "hill1": "#7A3E1E", "hill2": "#552812", "hill3": "#2E1509"}},
    "Plum": {"accent": "#7B3FA0", "dark": "#582A75", "soft": "#EEE3F5",
         "sky1": "#F6E9F0", "sky2": "#E6D3EA", "sky3": "#C9BCE0", "sun": "#FDF4F8",
         "hill1": "#C6A3D6", "hill2": "#9466B2", "hill3": "#4E2A68",
         "night": {"sky1": "#150F24", "sky2": "#261A3E", "sky3": "#45295E", "sun": "#F3ECFA",
                   "hill1": "#553478", "hill2": "#3A2255", "hill3": "#1F1131"}},
}


def mix(a, b, p):
    """Colour a with p (0…1) of colour b, as in shell/Theme.qml."""
    x, y = (int(a[i:i + 2], 16) for i in (1, 3, 5)), (int(b[i:i + 2], 16) for i in (1, 3, 5))
    return "#" + "".join("%02X" % int(c * (1 - p) + d * p) for c, d in zip(x, y))


def last_theme():
    """The theme chosen last, as "Kiwi" or "Kiwi dark", with the colours to use."""
    try:
        words = STATE.read_text().split()
    except OSError:
        words = []
    name = words[0] if words and words[0] in THEMES else "Lychee"
    night = len(words) > 1 and words[1] == "dark"
    t = dict(THEMES[name])
    t["deep"] = t["dark"]      # under white text
    t["night"] = night
    if night:
        t.update(THEMES[name]["night"])
        t.update(soft=mix(t["accent"], "#1E2033", 0.70), dark=mix(t["accent"], "#FFFFFF", 0.55),
                 ink="#E8E9F0", muted="#A6AABB", card="#2A2D44", field="#363A54")
    else:
        t.update(ink="#1C2033", muted="#5B6072", card="#FFFFFF", field="#EEF0F4")
    return t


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


def use_language(code):
    """Switches the texts of the greeter to this language."""
    os.environ["LANGUAGE"] = code.split(".")[0]
    table = lychee_app.load_translations()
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
            self._users = [{"name": os.environ.get("USER", "pi"), "label": os.environ.get("USER", "pi")}]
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
        first = hint or (self._users[0]["name"] if self._users else "")
        self._languages = available_languages()
        self.chooseUser(first)

    # -- choosing ---------------------------------------------------------------
    @Slot(str)
    def chooseUser(self, name):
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
            print("would start session", SESSION, "in", self._language)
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
    # make_app installs the translator only when there are translations at the start
    app.installTranslator(app._translator)
    holder = {}
    greeter = Greeter(lambda: holder.get("engine"))
    engine = load_window(app, HERE / "qml" / "Main.qml", {
        "greeter": greeter, "colors": last_theme(), "demo": DEMO,
    })
    if engine is None:
        return 1
    holder["engine"] = engine
    greeter.chooseUser(greeter.user)     # now the window exists: translate it
    return run_app(app, engine)


if __name__ == "__main__":
    sys.exit(main())

"""Shared parts of the Lychee apps (Pi Lab, Settings): languages, the colours
of the chosen theme, root helpers and starting an app window.

An app puts this folder on its path and imports what it needs:

    sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "common"))
    from lychee_app import _, Theme, run_app
"""

import json
import os
import re
import sys
from pathlib import Path

from PySide6.QtCore import (QFileSystemWatcher, QLocale, QObject, QProcess, Property, QTranslator,
                            QUrl, Signal, Slot)
from PySide6.QtGui import QAccessible, QAccessibleEvent, QGuiApplication, QIcon, QSurfaceFormat
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickWindow   # noqa: F401  (so the windows of the engine are QQuickWindows here)
from shiboken6 import delete

import themes
from hardware import computer

COMMON = Path(__file__).resolve().parent
APP_DIR = Path(sys.argv[0]).resolve().parent
HELPERS = Path("/usr/libexec/lychee")


# ---- languages ----------------------------------------------------------------
# Texts in the code are English. i18n/<language>.json holds the translations,
# as "English": "translation" (a plural: ["singular", "plural"]). The shared
# texts are in common/i18n, each app has its own i18n folder too. The language
# follows the system (LANGUAGE, LC_ALL, LC_MESSAGES, LANG); qsTr() in QML and
# _() in Python use the same list.

def system_languages():
    raw = (os.environ.get("LANGUAGE") or os.environ.get("LC_ALL")
           or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "")
    out = []
    for part in raw.split(":"):
        full = part.split(".")[0].split("@")[0]
        if not full or full in ("C", "POSIX"):
            continue
        short = full.split("_")[0]
        if short == "en":
            break   # English chosen before any other language
        for lang in (full, short):
            if lang not in out:
                out.append(lang)
    return out


def formats():
    """The clock ("auto", "24", "12") and the first day of the week ("auto",
    "monday", "saturday", "sunday") of Settings → Language and time."""
    try:
        saved = json.loads((Path.home() / ".config/lychee/formats.json").read_text())
    except (OSError, ValueError):
        saved = {}
    saved = saved if isinstance(saved, dict) else {}
    clock, week = saved.get("clock"), saved.get("weekStart")
    return {"clock": clock if clock in ("24", "12") else "auto",
            "weekStart": week if week in ("monday", "saturday", "sunday") else "auto"}


def locale_hour12():
    """Whether the language writes the time with AM and PM."""
    fmt = QLocale.system().timeFormat(QLocale.ShortFormat)
    return "a" in re.sub(r"'[^']*'", "", fmt).lower()


def time_format():
    """The chosen clock for strftime."""
    clock = formats()["clock"]
    return "%I:%M %p" if clock == "12" or (clock == "auto" and locale_hour12()) else "%H:%M"


def plural_index(language, n):
    """Which of a translation's plural forms goes with n. Polish, Czech, Slovak,
    Russian and Ukrainian have three (one, a few, many), the other languages
    two. In Russian and Ukrainian "one" is also 21, 31…"""
    if language in ("ru", "uk"):
        if n % 10 == 1 and n % 100 != 11:
            return 0
        return 1 if 2 <= n % 10 <= 4 and not 12 <= n % 100 <= 14 else 2
    if n == 1:
        return 0
    if language == "pl":
        return 1 if 2 <= n % 10 <= 4 and not 12 <= n % 100 <= 14 else 2
    if language in ("cs", "sk"):
        return 1 if 2 <= n <= 4 else 2
    return 1


def load_translations():
    """The texts of the first language of the system that has any, and which
    language that is."""
    for lang in system_languages():
        table = {}
        for folder in (COMMON / "i18n", APP_DIR / "i18n"):
            try:
                table.update(json.loads((folder / (lang + ".json")).read_text()))
            except (OSError, ValueError):
                continue
        if table:
            return table, lang.split("_")[0]
    return {}, "en"


TRANSLATIONS, TRANSLATED_TO = load_translations()


def _(text):
    t = TRANSLATIONS.get(text)
    return t if isinstance(t, str) and t else text


class Translator(QTranslator):
    """Lets qsTr() in QML use the same translations."""
    def isEmpty(self):
        return not TRANSLATIONS

    def translate(self, context, source, disambiguation=None, n=-1):
        t = TRANSLATIONS.get(source)
        if isinstance(t, list) and len(t) >= 2:
            return t[min(plural_index(TRANSLATED_TO, n), len(t) - 1)]
        return t if isinstance(t, str) and t else None   # None: keep the English text


# ---- help ---------------------------------------------------------------------
# Each app has its help in help/<language>.md, readable on GitHub as it is. A
# "## " heading starts a topic; a line <!-- pages: a b --> under it names the
# pages of the app the topic is about; a picture stands on a line of its own.

def parse_help(text, folder):
    title, topics, lines = "", [], []
    topic = {"title": "", "pages": [], "blocks": []}

    def end_text():
        block = "\n".join(lines).strip()
        if block:
            topic["blocks"].append({"text": block, "picture": "", "description": ""})
        lines.clear()

    def end_topic():
        end_text()
        if topic["blocks"]:
            topic["title"] = topic["title"] or title
            topics.append(topic)

    for line in text.splitlines():
        picture = re.fullmatch(r"!\[(.*)\]\(([^)\s]+)\)", line.strip())
        pages = re.fullmatch(r"<!--\s*pages:(.*?)-->", line.strip())
        if line.startswith("# ") and not title:
            title = line[2:].strip()
        elif line.startswith("## "):
            end_topic()
            topic = {"title": line[3:].strip(), "pages": [], "blocks": []}
        elif pages:
            topic["pages"] = pages.group(1).split()
        elif picture:
            end_text()
            path = (folder / picture.group(2)).resolve()
            if path.is_relative_to(folder.resolve()) and path.is_file():   # only our own, never from the network
                topic["blocks"].append({"text": "", "picture": QUrl.fromLocalFile(str(path)).toString(),
                                        "description": picture.group(1)})
        else:
            lines.append(line)
    end_topic()
    return title, topics


def read_help(folder, languages):
    """The help in the first of these languages that there is, else in English."""
    for lang in [*languages, "en"]:
        try:
            text = (folder / (lang + ".md")).read_text(encoding="utf-8")
        except (OSError, ValueError):
            continue
        return parse_help(text, folder)
    return "", []


class Help(QObject):
    """The help of the running app, for HelpButton.qml."""
    def __init__(self, folder=APP_DIR / "help"):
        super().__init__()
        self._title, self._topics = read_help(folder, system_languages())

    title = Property(str, lambda self: self._title, constant=True)
    topics = Property("QVariantList", lambda self: self._topics, constant=True)

    @Slot(QObject)
    def watch(self, window):
        tell_focus(window)


# ---- the computer -------------------------------------------------------------

class Computer(QObject):
    """What this computer has (hardware.py), for QML: computer.has.gpio"""
    changed = Signal()

    def __init__(self):
        super().__init__()
        self._has = computer()

    @Slot()
    def refresh(self):
        """Look again: a touchpad may have been plugged in."""
        now = computer()
        if now != self._has:
            self._has = now
            self.changed.emit()

    has = Property("QVariantMap", lambda self: self._has, notify=changed)


def forgets_changes():
    """The overlay file system is on (Settings → Startup and speed): what is written to
    the system is gone at the next restart."""
    try:
        mounts = Path("/proc/mounts").read_text().splitlines()
    except OSError:
        return False
    return [m.split()[2] for m in mounts if m.split()[1] == "/"][-1:] == ["overlay"]


def helper_problem(err):
    """What a root helper answered, in words: some answers are a code."""
    return {
        "overlay": _("This Pi forgets changes at every restart. Turn that off first, in Settings → Startup and speed."),
        "read-only": _("The boot partition can only be read. Settings → Startup and speed can turn that off."),
    }.get(err, err)


def run_helper(parent, args, done):
    """Runs one of our root helpers through sudo, without waiting.
    done(ok, error text) is called when it has finished."""
    proc = QProcess(parent)

    def finished(code, _status):
        err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
        proc.deleteLater()
        done(code == 0, helper_problem(err) or _("no permission"))

    proc.finished.connect(finished)
    proc.start("sudo", ["-n", str(HELPERS / args[0]), *map(str, args[1:])])


# ---- the theme ----------------------------------------------------------------

THEMES = {   # fallback when the shell has not written the colours yet
    "Lychee": {"mode": "light", "accent": "#B8304F", "dark": "#8E1F3B", "soft": "#FBE4EA", "deep": "#8E1F3B"},
}

class Design(QObject):
    """The design language for QML as `theme` (themes/design.json): every colour of a theme
    (accent, ink, card …), letter sizes as textBody, corners as radiusCard, heights as
    heightControl, and animation times as fast, normal and slow."""
    changed = Signal()

    def __init__(self):
        super().__init__()
        self._text = 1.0          # Settings → Appearance → Text size
        self._still = False       # Settings → Accessibility → Less motion: the times are 0
        self._dark = False
        self._high = False        # Settings → Accessibility → High contrast
        self._palette = themes.palette(THEMES["Lychee"])
        self._scene = {k: themes.THEMES["Lychee"][k] for k in themes.SCENE}

    # The colours of the landscape of this theme (shell/Landscape.qml)
    scene = Property("QVariant", lambda self: self._scene, notify=changed)
    isDark = Property(bool, lambda self: self._dark, notify=changed)
    highContrast = Property(bool, lambda self: self._high, notify=changed)
    textScale = Property(float, lambda self: self._text, notify=changed)
    for _key in themes.palette(THEMES["Lychee"]):
        vars()[_key] = Property(str, lambda self, k=_key: self._palette[k], notify=changed)
    for _key, _n in themes.DESIGN["text"].items():
        vars()["text" + _key.capitalize()] = Property(int, lambda self, n=_n: round(n * self._text), notify=changed)
    for _part in ("radius", "height"):
        for _key, _n in themes.DESIGN[_part].items():
            vars()[_part + _key.capitalize()] = Property(int, lambda self, n=_n: n, constant=True)
    for _key, _n in themes.DESIGN["motion"].items():
        vars()[_key] = Property(int, lambda self, n=_n: 0 if self._still else n, notify=changed)
    del _key, _n, _part


class Theme(Design):
    """The chosen theme, light or dark, kept up to date."""

    def __init__(self):
        super().__init__()
        self._dir = Path.home() / ".config" / "lychee"
        self._colours = THEMES["Lychee"]
        self._watch = QFileSystemWatcher(self)
        self._dir.mkdir(parents=True, exist_ok=True)
        self._file = self._dir / "colors"
        self._text_file = self._dir / "text-size"     # Settings → Appearance → Text size
        self._access_file = self._dir / "accessibility.json"     # Settings → Accessibility → Less motion
        self._mix()
        # Watch the folder (the file may not exist yet) and the file itself
        # (a change to it does not count as a change of the folder).
        self._watch.addPath(str(self._dir))
        self._watch.directoryChanged.connect(self._load)
        self._watch.fileChanged.connect(self._load)
        self._load()

    def _load(self):
        for f in (self._file, self._text_file, self._access_file):
            if f.exists() and str(f) not in self._watch.files():
                self._watch.addPath(str(f))
        try:
            text = float(self._text_file.read_text().strip())
            text = text if 0.8 <= text <= 1.6 else 1.0
        except (OSError, ValueError):
            text = 1.0
        if text != self._text:
            self._text = text
            self.changed.emit()
        try:
            still = json.loads(self._access_file.read_text()).get("lessMotion") is True
        except (OSError, ValueError, AttributeError):
            still = False
        if still != self._still:
            self._still = still
            self.changed.emit()
        try:
            c = json.loads(self._file.read_text())
            if all(re.fullmatch(r"#[0-9A-Fa-f]{6}", c.get(k, "")) for k in ("accent", "dark", "soft")):
                c.setdefault("deep", c["dark"])          # older colours files
                if c.get("mode") not in ("light", "dark"):
                    c["mode"] = "light"
                if c != self._colours:
                    self._colours = c
                    self._mix()
                    self.changed.emit()
        except (OSError, ValueError):
            pass

    def _mix(self):
        c = self._colours
        self._dark, self._high = c["mode"] == "dark", c.get("contrast") == "high"
        self._palette = themes.palette({"accent": c["accent"], "dark": c["deep"], "soft": c["soft"]},
                                       self._dark, self._high)
        self._palette.update({k: c[k] for k in ("dark", "soft", "deep")})    # as lychee-theme made them
        name = c.get("name")
        look = themes.THEMES.get(name) or themes.load_own().get(name) or themes.THEMES["Lychee"]
        look = look["night"] if self._dark else look
        self._scene = {k: look[k] for k in themes.SCENE}


# ---- starting an app ----------------------------------------------------------

def keep_latin_i():
    """In Turkish and Azerbaijani the capital of i is İ. PySide builds the name
    "setInterval" with the rule of the locale and then no longer finds it:
    QTimer(interval=…) fails and the app does not start. So letters follow
    C.UTF-8 there; texts, dates and numbers stay in the language."""
    everything = os.environ.get("LC_ALL", "")
    ctype = everything or os.environ.get("LC_CTYPE") or os.environ.get("LANG", "")
    if ctype[:3] not in ("tr_", "az_"):
        return
    if everything:                       # it would win over LC_CTYPE
        os.environ["LANG"] = os.environ.pop("LC_ALL")
    os.environ["LC_CTYPE"] = "C.UTF-8"


def make_app(name, desktop_id, icon):
    """The application object, with its name, icon and translations."""
    os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")
    # Full colour. Without a real graphics chip (a virtual machine) Qt gets 16 bits otherwise: less
    # smooth, and Mesa draws a window with an odd width slanted then
    full = QSurfaceFormat.defaultFormat()
    full.setRedBufferSize(8)
    full.setGreenBufferSize(8)
    full.setBlueBufferSize(8)
    QSurfaceFormat.setDefaultFormat(full)
    keep_latin_i()
    app = QGuiApplication(sys.argv)
    app.setApplicationName(name)
    app.setDesktopFileName(desktop_id)
    app.setWindowIcon(QIcon(str(icon)))
    app._translator = Translator(app)
    if TRANSLATIONS:
        app.installTranslator(app._translator)
    return app


def load_window(app, qml, context):
    """Loads the QML window with these objects in its context. Returns the engine,
    or None when the window could not be made."""
    engine = QQmlApplicationEngine(app)
    context = {"appHelp": Help(), **context}
    engine._context = context   # keeps the Python objects alive as long as the window
    for key, value in context.items():
        engine.rootContext().setContextProperty(key, value)
    engine.load(QUrl.fromLocalFile(str(qml)))
    for window in engine.rootObjects():
        tell_focus(window)
    return engine if engine.rootObjects() else None


def tell_focus(window):
    """Tells a screen reader which control has the keyboard. Qt Quick does that
    only for its own controls, not for the ones we draw ourselves."""
    def moved():
        item = window.activeFocusItem()
        if item is not None and QAccessible.isActive():
            QAccessible.updateAccessibility(QAccessibleEvent(item, QAccessible.Event.Focus))

    window.activeFocusItemChanged.connect(moved)
    window.activeChanged.connect(moved)      # also when you come back to the window


def run_app(app, engine):
    """Runs the app until its window is closed. Returns the exit code."""
    if not engine:
        return 1
    code = app.exec()
    # The window goes before the application. The other way round, Qt waits forever for its
    # thread that loads pictures, and a closed app stays behind, sometimes using a whole core.
    delete(engine)
    return code

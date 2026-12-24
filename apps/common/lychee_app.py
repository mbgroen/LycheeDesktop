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
    "monday", "saturday", "sunday") of Settings → Language and region."""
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
    """Which of a translation's plural forms goes with n. Polish and Czech have
    three (one, a few, many), the other languages two."""
    if n == 1:
        return 0
    if language == "pl":
        return 1 if 2 <= n % 10 <= 4 and not 12 <= n % 100 <= 14 else 2
    if language == "cs":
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
    """The overlay file system is on (Settings → Performance): what is written to
    the system is gone at the next restart."""
    try:
        mounts = Path("/proc/mounts").read_text().splitlines()
    except OSError:
        return False
    return [m.split()[2] for m in mounts if m.split()[1] == "/"][-1:] == ["overlay"]


def on_stick():
    """Lychee runs from the USB stick or DVD of the installer: that always forgets everything."""
    return Path("/run/live/medium").is_dir()


def helper_problem(err):
    """What a root helper answered, in words: some answers are a code."""
    return {
        "overlay": _("This does not work while Lychee runs from the USB stick or DVD. Install it first.") if on_stick()
        else _("This computer forgets changes at every restart. Turn that off first, in Settings → Performance."),
        "read-only": _("The boot partition can only be read. Settings → Performance can turn that off."),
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

# The colours that change with light or dark, the same in every theme (as in
# shell/Theme.qml). The accent colours come from the colours file: in dark mode
# "soft" is a deep tint and "dark" a light tint, so dark on soft reads well in both.
NEUTRALS = {
    "light": {"ink": "#1C2033", "muted": "#5B6072", "faint": "#8A8FA3", "window": "#F4F5F8", "card": "#FFFFFF",
              "subtle": "#F6F7FA", "field": "#EEF0F4", "line": "#E4E6EC", "track": "#D5D8E0", "toast": "#1C2033"},
    "dark": {"ink": "#E8E9F0", "muted": "#A6AABB", "faint": "#7C8196", "window": "#1B1D2E", "card": "#262940",
             "subtle": "#2E3149", "field": "#30334B", "line": "#383B53", "track": "#4A4E68", "toast": "#454A6A"},
}
# With high contrast (Settings → Accessibility)
HIGH_CONTRAST = {
    "light": {"ink": "#000000", "muted": "#2B2E3B", "faint": "#454959", "window": "#FFFFFF", "card": "#FFFFFF",
              "subtle": "#F1F1F5", "field": "#E6E8EE", "line": "#6A6E80", "track": "#6A6E80", "toast": "#000000"},
    "dark": {"ink": "#FFFFFF", "muted": "#E3E5EE", "faint": "#C9CCDA", "window": "#000000", "card": "#0B0C14",
             "subtle": "#1D1F2B", "field": "#2A2C3C", "line": "#8F94AC", "track": "#7C8196", "toast": "#2A2C3C"},
}


class Theme(QObject):
    """The colours of the chosen Lychee theme, light or dark, kept up to date."""
    changed = Signal()

    def __init__(self):
        super().__init__()
        self._dir = Path.home() / ".config" / "lychee"
        self._colours = THEMES["Lychee"]
        self._watch = QFileSystemWatcher(self)
        self._dir.mkdir(parents=True, exist_ok=True)
        self._file = self._dir / "colors"
        self._text_file = self._dir / "text-size"     # Settings → Appearance → Text size
        self._text = 1.0
        # Watch the folder (the file may not exist yet) and the file itself
        # (a change to it does not count as a change of the folder).
        self._watch.addPath(str(self._dir))
        self._watch.directoryChanged.connect(self._load)
        self._watch.fileChanged.connect(self._load)
        self._load()

    def _load(self):
        for f in (self._file, self._text_file):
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
            c = json.loads(self._file.read_text())
            if all(re.fullmatch(r"#[0-9A-Fa-f]{6}", c.get(k, "")) for k in ("accent", "dark", "soft")):
                c.setdefault("deep", c["dark"])          # older colours files
                if c.get("mode") not in NEUTRALS:
                    c["mode"] = "light"
                if c != self._colours:
                    self._colours = c
                    self.changed.emit()
        except (OSError, ValueError):
            pass

    def _n(self, key):
        table = HIGH_CONTRAST if self._colours.get("contrast") == "high" else NEUTRALS
        return table[self._colours.get("mode", "light")][key]

    accent = Property(str, lambda self: self._colours["accent"], notify=changed)
    dark = Property(str, lambda self: self._colours["dark"], notify=changed)      # accent text on soft
    soft = Property(str, lambda self: self._colours["soft"], notify=changed)
    deep = Property(str, lambda self: self._colours.get("deep", self._colours["dark"]), notify=changed)  # under white text
    isDark = Property(bool, lambda self: self._colours.get("mode") == "dark", notify=changed)
    textScale = Property(float, lambda self: self._text, notify=changed)   # every font size is multiplied by it
    ink = Property(str, lambda self: self._n("ink"), notify=changed)          # text
    muted = Property(str, lambda self: self._n("muted"), notify=changed)      # quieter text
    faint = Property(str, lambda self: self._n("faint"), notify=changed)      # hints
    window = Property(str, lambda self: self._n("window"), notify=changed)    # window background
    card = Property(str, lambda self: self._n("card"), notify=changed)        # cards and side bars
    subtle = Property(str, lambda self: self._n("subtle"), notify=changed)    # under the mouse, quiet blocks
    field = Property(str, lambda self: self._n("field"), notify=changed)      # text fields, buttons
    line = Property(str, lambda self: self._n("line"), notify=changed)        # borders and separators
    track = Property(str, lambda self: self._n("track"), notify=changed)      # switches and sliders that are off
    toast = Property(str, lambda self: self._n("toast"), notify=changed)      # messages with white text


# ---- starting an app ----------------------------------------------------------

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

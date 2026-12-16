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

from PySide6.QtCore import (QFileSystemWatcher, QObject, QProcess, Property, QTranslator,
                            QUrl, Signal)
from PySide6.QtGui import QGuiApplication, QIcon
from PySide6.QtQml import QQmlApplicationEngine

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


def load_translations():
    for lang in system_languages():
        table = {}
        for folder in (COMMON / "i18n", APP_DIR / "i18n"):
            try:
                table.update(json.loads((folder / (lang + ".json")).read_text()))
            except (OSError, ValueError):
                continue
        if table:
            return table
    return {}


TRANSLATIONS = load_translations()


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
            return t[0] if n == 1 else t[1]
        return t if isinstance(t, str) and t else None   # None: keep the English text


# ---- the Pi -------------------------------------------------------------------

def pi_model():
    try:
        return Path("/proc/device-tree/model").read_text().strip("\0\n ")
    except OSError:
        return "Raspberry Pi"


IS_PI5 = "Raspberry Pi 5" in pi_model()


def run_helper(parent, args, done):
    """Runs one of our root helpers through sudo, without waiting.
    done(ok, error text) is called when it has finished."""
    proc = QProcess(parent)

    def finished(code, _status):
        err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
        proc.deleteLater()
        done(code == 0, err or _("no permission"))

    proc.finished.connect(finished)
    proc.start("sudo", ["-n", str(HELPERS / args[0]), *map(str, args[1:])])


# ---- the theme ----------------------------------------------------------------

THEMES = {   # fallback when the shell has not written the colours yet
    "Lychee": {"accent": "#B8304F", "dark": "#8E1F3B", "soft": "#FBE4EA"},
}


class Theme(QObject):
    """The colours of the chosen Lychee theme, kept up to date."""
    changed = Signal()

    def __init__(self):
        super().__init__()
        self._dir = Path.home() / ".config" / "lychee"
        self._colours = THEMES["Lychee"]
        self._watch = QFileSystemWatcher(self)
        self._dir.mkdir(parents=True, exist_ok=True)
        self._file = self._dir / "colors"
        # Watch the folder (the file may not exist yet) and the file itself
        # (a change to it does not count as a change of the folder).
        self._watch.addPath(str(self._dir))
        self._watch.directoryChanged.connect(self._load)
        self._watch.fileChanged.connect(self._load)
        self._load()

    def _load(self):
        if self._file.exists() and str(self._file) not in self._watch.files():
            self._watch.addPath(str(self._file))
        try:
            c = json.loads(self._file.read_text())
            if all(re.fullmatch(r"#[0-9A-Fa-f]{6}", c.get(k, "")) for k in ("accent", "dark", "soft")):
                if c != self._colours:
                    self._colours = c
                    self.changed.emit()
        except (OSError, ValueError):
            pass

    accent = Property(str, lambda self: self._colours["accent"], notify=changed)
    dark = Property(str, lambda self: self._colours["dark"], notify=changed)
    soft = Property(str, lambda self: self._colours["soft"], notify=changed)


# ---- starting an app ----------------------------------------------------------

def make_app(name, desktop_id, icon):
    """The application object, with its name, icon and translations."""
    os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")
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
    engine._context = context   # keeps the Python objects alive as long as the window
    for key, value in context.items():
        engine.rootContext().setContextProperty(key, value)
    engine.load(QUrl.fromLocalFile(str(qml)))
    return engine if engine.rootObjects() else None

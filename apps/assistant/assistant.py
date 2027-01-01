#!/usr/bin/env python3
"""Pit Crew, the assistant of Lychee Desktop: conversations with a model of OpenRouter (free),
Anthropic or OpenAI, that can also read and change files in one folder and run commands there.
Part of Lychee Desktop.

The work is done by goose behind a fence (engine.py, fence.py). What Pit Crew does is in crew.py,
shared with the terminal version (terminal.py); this is the window. The keys are only in the
keyring (keys.py).
"""

import contextlib
import json
import os
import socket
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))

from PySide6.QtCore import (QAbstractListModel, QBuffer, QByteArray, QLocale, QModelIndex, QObject, QSocketNotifier, Qt, QTimer,   # noqa: E402
                            QUrl, Property, Signal, Slot)
from PySide6.QtGui import QColor, QGuiApplication, QPalette   # noqa: E402

import addons   # noqa: E402
import fence   # noqa: E402
import gate   # noqa: E402, F401  (the tests give it a pretend provider)
from crew import KEY_PAGES, NAMES, Core, Rows, meeting_place   # noqa: E402
from engine import state_folder   # noqa: E402
from filewindow import FileWindow   # noqa: E402
from keys import Keys   # noqa: E402
from lychee_app import Theme, _, load_window, make_app, run_app   # noqa: E402
from words import shown   # noqa: E402


class Talk(Rows, QAbstractListModel):
    """The conversation for QML."""
    ROLES = {Qt.ItemDataRole.UserRole + 1 + i: name for i, name in enumerate(("kind", "text", "title", "state", "detail"))}

    def __init__(self, parent=None):
        QAbstractListModel.__init__(self, parent)
        Rows.__init__(self)

    def rowCount(self, _parent=QModelIndex()):
        return len(self.rows)

    def data(self, index, role):
        return self.rows[index.row()].get(self.ROLES.get(role), "") if index.isValid() else None

    def roleNames(self):
        return {role: QByteArray(name.encode()) for role, name in self.ROLES.items()}

    def clear(self):
        self.beginResetModel()
        super().clear()
        self.endResetModel()

    def _insert(self, row):
        n = len(self.rows)
        self.beginInsertRows(QModelIndex(), n, n)
        super()._insert(row)
        self.endInsertRows()

    def change(self, n, **values):
        if super().change(n, **values):
            self.dataChanged.emit(self.index(n), self.index(n))


class Crew(QObject, Core):
    changed = Signal()
    titled = Signal()                  # the list of conversations
    failed = Signal(str)
    done = Signal(str)
    copied = Signal()                  # something else can be pasted
    _event = Signal(object, object)    # from the threads
    _ready = Signal(object, object, object)

    def __init__(self):
        QObject.__init__(self)
        self.talk = Talk(self)
        self._addons = addons.Addons(self, state_folder())
        self.talk.names = self._addons.names
        self._addons.changed.connect(self.changed)
        self._folders = FileWindow(self, self.useFolder, lambda text: self.failed.emit(text))
        self._adding = FileWindow(self, self.addFile, lambda text: self.failed.emit(text))
        self._event.connect(self._happened)
        self._ready.connect(lambda done, value, error: done(value, error))
        self._pace = QTimer(self, interval=80, singleShot=True)      # the answer grows a few times a second, not at every word
        self._pace.timeout.connect(self._flush)
        self._prepare()

    # ---- what crew.py asks of the window -------------------------------------------

    def _give(self, done, value, error):
        try:
            self._ready.emit(done, value, error)
        except RuntimeError:
            pass                    # the window is closed

    def _report(self, engine, event):
        try:
            self._event.emit(engine, event)
        except RuntimeError:
            pass

    def _soon(self):
        if not self._pace.isActive():
            self._pace.start()

    @staticmethod
    def _date(day):
        return QLocale.system().toString(day, QLocale.FormatType.ShortFormat)

    # ---- what QML calls, from crew.py ----------------------------------------------

    newChat = Slot()(Core.newChat)
    open = Slot(str)(Core.open)
    remove = Slot(str)(Core.remove)
    ask = Slot(str, result=bool)(Core.ask)
    stop = Slot()(Core.stop)
    reply = Slot(str, bool, bool)(Core.reply)
    askAgain = Slot()(Core.askAgain)
    chooseProvider = Slot(str)(Core.chooseProvider)
    chooseModel = Slot(str)(Core.chooseModel)
    saveKey = Slot(str)(Core.saveKey)
    removeKey = Slot()(Core.removeKey)
    addFile = Slot(str, result=bool)(Core.addFile)
    dropFile = Slot(int)(Core.dropFile)
    chatModel = Slot(str)(Core.chatModel)
    chatInternet = Slot(str)(Core.chatInternet)
    chatEffort = Slot(str)(Core.chatEffort)
    chatAddon = Slot(str, bool)(Core.chatAddon)

    # ---- adding files ----------------------------------------------------------------

    @Slot()
    def chooseFiles(self):
        self._adding.open(_("Files for Pit Crew"), _("Add"), several=True)

    @Slot("QVariantList")
    def addFiles(self, urls):
        """What was dropped in the window."""
        for url in urls:
            url = QUrl(url)
            if url.isLocalFile() and not self.addFile(url.toLocalFile()):
                break

    def _pasted(self):
        """What was copied, when it is not text: [addresses of files] or a picture."""
        there = QGuiApplication.clipboard().mimeData()
        if there is None:
            return None
        if there.hasUrls() and there.urls() and all(u.isLocalFile() for u in there.urls()):
            return there.urls()
        return there if there.hasImage() and not there.hasText() else None

    @Slot(result=bool)
    def pasteFiles(self):
        found = self._pasted()
        if found is None:
            return False
        if isinstance(found, list):
            self.addFiles(found)
            return True
        picture, out = QGuiApplication.clipboard().image(), QBuffer()
        out.open(QBuffer.OpenModeFlag.WriteOnly)
        if not picture.isNull() and picture.save(out, "PNG"):
            self.addPicture(bytes(out.data()))
        return True

    # ---- for the page Extensions (addons.py) ---------------------------------------------

    @staticmethod
    def ring():
        return Keys()

    def work_folder(self):
        return self._folder

    def occupy(self, busy, work, done):
        self._do(busy, work, done)

    def free(self):
        self._busy = ""
        self.changed.emit()

    def hold(self, busy):
        """Something that does not wait its turn, until free()."""
        self._busy = busy
        self.changed.emit()

    def later(self, work):
        self._work.put((work, lambda *_: None))

    def told(self, text):
        self.done.emit(text)

    def renew(self):
        """Other extensions: goose starts again, and the open conversation goes on with them."""
        if self._engine:
            self._again()

    @Slot()
    def chooseFolder(self):
        if not self._busy:
            self._folders.folder(_("Folder for Pit Crew"), _("Choose"), self._folder if os.path.isdir(self._folder) else None)

    @Slot()
    def keyPage(self):
        self.openLink(KEY_PAGES[self._provider])

    @Slot()
    def openFolder(self):
        self._open(self._folder)

    @Slot(str)
    def openLink(self, address):
        if address.startswith(("https://", "http://")):       # never a file or a program
            self._open(address)

    def _open(self, what):
        subprocess.Popen(["xdg-open", what], start_new_session=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    @Slot(str, result=str)
    def plain(self, address):
        return shown(address)

    @Slot(str)
    def copy(self, text):
        QGuiApplication.clipboard().setText(text)

    addons = Property(QObject, lambda self: self._addons, constant=True)
    model = Property(QObject, lambda self: self.talk, constant=True)
    chats = Property("QVariantList", lambda self: self._chats, notify=titled)
    current = Property(str, lambda self: self._current, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)
    thinks = Property(bool, lambda self: self._thinks, notify=changed)
    problem = Property(str, lambda self: self._problem, notify=changed)
    ready = Property(bool, lambda self: self._engine is not None, notify=changed)
    looked = Property(bool, lambda self: bool(self._has), notify=changed)
    asks = Property("QVariantList", lambda self: [{**a, "id": str(a["id"])} for a in self._asks], notify=changed)
    always = Property(bool, lambda self: bool(self._always), notify=changed)
    provider = Property(str, lambda self: self._provider, notify=changed)
    providerName = Property(str, lambda self: NAMES[self._provider], notify=changed)
    hasKey = Property(bool, lambda self: bool(self._has.get(self._provider)), notify=changed)
    chosenModel = Property(str, lambda self: self._model.get(self._provider, ""), notify=changed)
    models = Property("QVariantList", lambda self: [{"value": m[0], "label": m[1]} for m in self._models.get(self._provider, [])], notify=changed)
    files = Property("QVariantList", lambda self: [{"name": f["name"], "picture": f["picture"]} for f in self._files], notify=changed)
    canPasteFiles = Property(bool, lambda self: self._pasted() is not None, notify=copied)
    # What counts for this conversation
    modelHere = Property(str, Core.modelNow, notify=changed)
    blindHere = Property(bool, Core.blind, notify=changed)
    internet = Property(str, lambda self: self._mine.get("internet", "extensions"), notify=changed)
    effort = Property(str, lambda self: self._mine.get("effort", ""), notify=changed)
    # Not known before the first conversation with a model; then it is offered
    canThink = Property(bool, lambda self: not self._engine or not self._engine.efforts or len(self._engine.efforts) > 1, notify=changed)
    addonsHere = Property("QVariantList", lambda self: [{**row, "on": row["id"] in [a["id"] for a in self._taking_part()]} for row in self._addons.list], notify=changed)
    folder = Property(str, lambda self: self._folder.replace(str(Path.home()), "~", 1), notify=changed)


def colour_links(app, theme):
    """Links in an answer have a colour of the theme, also in the dark."""
    palette = QPalette(app.palette())
    palette.setColor(QPalette.ColorRole.Link, QColor(theme.dark))
    app.setPalette(palette)


class Only:
    """One Pit Crew at a time: two would overwrite each other's list of extensions. A second one
    gives its file to the first, which comes to the front, and ends."""

    def __init__(self):
        self.path = meeting_place()
        self.server = None

    def given(self, file):
        """True when another one runs; it has the file now."""
        with contextlib.suppress(OSError), socket.socket(socket.AF_UNIX) as other:
            other.settimeout(5)
            other.connect(self.path)
            other.sendall(json.dumps({"file": file, "token": os.environ.get("XDG_ACTIVATION_TOKEN", "")}).encode())
            return True
        with contextlib.suppress(OSError):
            os.unlink(self.path)
        with contextlib.suppress(OSError):              # without it, it works as an ordinary app
            self.server = socket.socket(socket.AF_UNIX)
            self.server.bind(self.path)
            self.server.listen(4)
        return False

    def listen(self, opened):
        self.notifier = QSocketNotifier(self.server.fileno(), QSocketNotifier.Type.Read)

        def ask():
            with contextlib.suppress(OSError, ValueError, AttributeError):
                other, _where = self.server.accept()
                with other:
                    other.settimeout(1)
                    said = b""
                    while piece := other.recv(65536):
                        said += piece
                said = json.loads(said)
                opened(str(said.get("file") or ""), str(said.get("token") or ""))
        self.notifier.activated.connect(ask)


def main(crew=None):
    file = next((os.path.abspath(a) for a in sys.argv[1:] if not a.startswith("-")), "") if crew is None else ""
    only = Only() if crew is None else None
    if only and only.given(file):
        return 0
    app = make_app("Pit Crew", "lychee-assistant", HERE / "assistant.svg")
    theme = Theme()
    colour_links(app, theme)
    theme.changed.connect(lambda: colour_links(app, theme))
    crew = crew or Crew()
    engine = load_window(app, HERE / "qml" / "Main.qml", {"theme": theme, "crew": crew})
    app.clipboard().dataChanged.connect(crew.copied)
    crew.start()
    if engine and only:
        window = engine.rootObjects()[0]

        def opened(path, token):
            if token:
                os.environ["XDG_ACTIVATION_TOKEN"] = token        # Qt shows it to the desktop, that lets it come forward
            window.show()
            window.raise_()
            window.requestActivate()
            os.environ.pop("XDG_ACTIVATION_TOKEN", None)
            if path:
                crew.addons.openFile(path)
        if only.server:
            only.listen(opened)
        if file:
            crew.addons.openFile(file)
    code = run_app(app, engine)
    crew.close()
    return code


if __name__ == "__main__":
    sys.exit(main())

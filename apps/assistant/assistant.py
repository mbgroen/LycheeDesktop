#!/usr/bin/env python3
"""Pit Crew, the assistant of Lychee Desktop: conversations with a model of OpenRouter (free),
Anthropic or OpenAI, that can also read and change files in one folder and run commands there.
Part of Lychee Desktop.

The work is done by goose behind a fence (engine.py, fence.py). This is the window: it keeps
the choices (~/.config/lychee/assistant.json), shows what happens and asks for permission. The
keys are only in the keyring (keys.py).
"""

import contextlib
import json
import os
import queue
import socket
import subprocess
import sys
import threading
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))

from gi.repository import GLib   # noqa: E402
from PySide6.QtCore import (QAbstractListModel, QByteArray, QLocale, QModelIndex, QObject, QSocketNotifier, Qt, QTimer,   # noqa: E402
                            Property, Signal, Slot)
from PySide6.QtGui import QColor, QGuiApplication, QPalette   # noqa: E402

import addons   # noqa: E402
import fence   # noqa: E402
import gate   # noqa: E402
from engine import Engine, EngineError, state_folder   # noqa: E402
from filewindow import FileWindow   # noqa: E402
from keys import Keys, KeyringError   # noqa: E402
from lychee_app import Theme, _, load_window, make_app, run_app   # noqa: E402
from words import blocks, harmless, shown   # noqa: E402

NAMELESS = "New Chat"          # what goose calls a conversation before it has a title
CHOICES = Path.home() / ".config" / "lychee" / "assistant.json"
NAMES = {"openrouter": "OpenRouter", "anthropic": "Anthropic", "openai": "OpenAI"}
KEY_PAGES = {"openrouter": "https://openrouter.ai/settings/keys", "anthropic": "https://platform.claude.com/settings/keys", "openai": "https://platform.openai.com/api-keys"}
LONGEST_SHOWN = 20_000         # characters of what a command said


def problem_text(code, detail=""):
    """What went wrong, in words. detail: the words of goose or the provider."""
    text = {
        "no-goose": _("The package lychee-goose is not installed. Pit Crew needs it."),
        "no-bubblewrap": _("The package bubblewrap is not installed. Without it Pit Crew cannot be shut in, so it does not start."),
        "not-running": _("Pit Crew stopped unexpectedly. Ask your question again."),
        "late": _("Pit Crew does not answer. Close the window and try again."),
        "no-keyring": _("There is no keyring to keep your key in, so it was not saved."),
        "locked": _("The keyring is locked. Try again and type the password of your keyring."),
        "no-key": _("There is no key yet."),
        "key-refused": _("The provider does not accept this key. Check that you copied all of it."),
        "no-credit": _("There is no credit left on your account with the provider."),
        "no-model": _("This key cannot use the chosen model. Choose another one."),
        "privacy": _("This free model only works when you allow it in the privacy settings on the website of OpenRouter. Or choose another model."),
        "day-limit": _("The free questions of today are used up. You can go on tomorrow, or choose another provider."),
        "too-many": _("The provider gets too many questions from your account. Wait a minute and try again."),
        "provider-down": _("The provider has a problem at the moment. Try again later."),
        "no-connection": _("The provider cannot be reached. Check your internet connection."),
        "folder-missing": _("The chosen folder is not there any more. Choose another one."),
        "folder-home": _("Not your whole home folder: your settings and keys are in it too. Choose a folder inside it."),
        "folder-closed": _("You may not write in this folder. Choose another one."),
        "folder-system": _("This folder belongs to the system. Choose one in your home folder or on a drive."),
        "folder-hidden": _("This is a hidden folder, with settings of programs. Choose another one."),
    }.get(code) or addons.problem_text(code, detail)
    if text is None:
        return _("It did not work: %s") % (detail or code)
    return text


def documents():
    return GLib.get_user_special_dir(GLib.UserDirectory.DIRECTORY_DOCUMENTS) or str(Path.home() / "Documents")


# The free models to begin with, the first one that is offered (which ones are free changes)
FREE = ("z-ai/glm-", "nvidia/nemotron-3-ultra", "openai/gpt-oss-120b")


def best(provider, models):
    """The model to begin with: the newest of the main kind."""
    names = [m[0] for m in models]
    if provider == "openrouter":
        for good in FREE:
            for name in names:
                if name.startswith(good):
                    return name
        return (names or [""])[0]
    start = "claude-opus-" if provider == "anthropic" else "gpt-"
    plain = [n for n in names if n.startswith(start) and not any(w in n for w in ("mini", "nano", "codex", "preview", "pro"))]
    return (plain or names or [""])[0]


class Talk(QAbstractListModel):
    """The conversation as rows: me, text, code, tool, bad."""
    ROLES = {Qt.ItemDataRole.UserRole + 1 + i: name for i, name in enumerate(("kind", "text", "title", "state", "detail"))}

    def __init__(self, parent=None):
        super().__init__(parent)
        self.rows = []
        self._raw, self._first = "", 0      # the piece of answer that is being made, and its first row

    def rowCount(self, _parent=QModelIndex()):
        return len(self.rows)

    def data(self, index, role):
        return self.rows[index.row()].get(self.ROLES.get(role), "") if index.isValid() else None

    def roleNames(self):
        return {role: QByteArray(name.encode()) for role, name in self.ROLES.items()}

    def clear(self):
        self.beginResetModel()
        self.rows = []
        self._raw = ""
        self.endResetModel()

    def add(self, kind, text="", **more):
        self._raw = ""
        self._insert({"kind": kind, "text": text, **more})

    def _insert(self, row):
        n = len(self.rows)
        self.beginInsertRows(QModelIndex(), n, n)
        self.rows.append(row)
        self.endInsertRows()

    def change(self, n, **values):
        if any(self.rows[n].get(k) != v for k, v in values.items()):
            self.rows[n].update(values)
            self.dataChanged.emit(self.index(n), self.index(n))

    def write(self, text):
        """More of the answer. Only the rows that differ are drawn again."""
        if not self._raw:
            self._first = len(self.rows)
        self._raw += text
        for i, (kind, piece) in enumerate(blocks(self._raw), self._first):
            piece = harmless(piece) if kind == "text" else piece
            if i < len(self.rows):
                self.change(i, kind=kind, text=piece)
            else:
                self._insert({"kind": kind, "text": piece})

    def tool(self, event):
        """Something it does: a new row, or more about one that is there."""
        said = "\n".join(c["content"]["text"] for c in event.get("content") or []
                         if isinstance(c, dict) and isinstance(c.get("content"), dict) and c["content"].get("text"))
        n = next((i for i in range(len(self.rows) - 1, -1, -1) if self.rows[i].get("id") == event["id"]), None)
        if n is None:
            what, detail = described(event.get("tool", ""), event.get("title", ""), event.get("input"), self.names())
            self.add("tool", shown(said[:LONGEST_SHOWN]), id=event["id"], title=what, detail=detail, state=event.get("status") or "pending")
            return
        values = {"state": event["status"]} if event.get("status") else {}
        if said:
            values["text"] = shown(said[:LONGEST_SHOWN])
        self.change(n, **values)


def described(tool, title, values, names=None):
    """What a tool does, in a few words, and exactly (the command, the text of the file).
    names: of the extensions, {id: name}."""
    values = values if isinstance(values, dict) else {}
    path = shown(str(values.get("path") or values.get("source") or ""))
    if tool == "shell":
        return _("Run a command"), shown(str(values.get("command", "")))
    if tool == "write":
        return _("Write the file %s") % path, shown(str(values.get("content", "")))
    if tool == "edit":
        old, new = (shown(str(values.get(k, ""))) for k in ("before", "after"))
        return _("Change the file %s") % path, "\n".join(["- " + x for x in old.split("\n")] + ["+ " + x for x in new.split("\n")])
    if tool == "tree":
        return _("Look at the files in the folder"), path
    if tool == "read_image":
        return _("Look at the picture %s") % path, ""
    addon, between, name = tool.partition("__")
    if between and names and addon in names:
        what = _("Use %1 of the extension %2").replace("%1", shown(name)).replace("%2", shown(names[addon]))
    else:
        what = _("Use %s") % shown(tool or title)
    return what, shown(json.dumps(values, ensure_ascii=False, indent=2)) if values else ""


class Crew(QObject):
    changed = Signal()
    titled = Signal()                  # the list of conversations
    failed = Signal(str)
    done = Signal(str)
    _event = Signal(object, object)    # from the threads
    _ready = Signal(object, object, object)

    words_for = staticmethod(problem_text)
    engine_class = Engine              # a test gives another
    url = None

    def __init__(self):
        super().__init__()
        self.talk = Talk(self)
        self._addons = addons.Addons(self, state_folder())
        self.talk.names = self._addons.names
        self._engine = None
        self._chats, self._current = [], ""
        self._firsts = Path(state_folder()) / "titles.json"      # the first question, where goose makes no title
        self._busy = ""                # "", starting, opening, answering, stopping, checking
        self._problem = ""
        self._asks = []                # questions for permission that wait
        self._always = set()           # tools that may go on in this conversation
        self._has = {}                 # which providers have a key; empty: not looked yet
        self._models = {}
        self._thinks = False
        self._buffer = ""
        self._folders = FileWindow(self, self._folder_chosen, lambda text: self.failed.emit(text))
        self._read()
        self._event.connect(self._happened)
        self._ready.connect(lambda done, value, error: done(value, error))
        self._pace = QTimer(self, interval=80, singleShot=True)      # the answer grows a few times a second, not at every word
        self._pace.timeout.connect(self._flush)
        self._work = queue.Queue()
        threading.Thread(target=self._worker, daemon=True).start()

    # ---- the choices --------------------------------------------------------------

    def _read(self):
        try:
            saved = json.loads(CHOICES.read_text())
        except (OSError, ValueError):
            saved = {}
        saved = saved if isinstance(saved, dict) else {}
        self._provider = saved.get("provider") if saved.get("provider") in NAMES else "openrouter"
        chosen = saved.get("models")
        self._model = {k: v for k, v in (chosen if isinstance(chosen, dict) else {}).items() if k in NAMES and isinstance(v, str)}
        self._folder = saved.get("folder") if isinstance(saved.get("folder"), str) else os.path.join(documents(), "Pit Crew")

    def _save(self):
        CHOICES.parent.mkdir(parents=True, exist_ok=True)
        new = CHOICES.with_suffix(".new")
        new.write_text(json.dumps({"provider": self._provider, "models": self._model, "folder": self._folder}, indent=1))
        new.replace(CHOICES)

    # ---- threads --------------------------------------------------------------------

    def _worker(self):
        """goose and the keyring let you wait; one thing at a time, in the order it was asked."""
        while True:
            self._try(*self._work.get())

    def _try(self, work, done):
        try:
            value, error = work(), None
        except Exception as e:      # noqa: BLE001  (every fault becomes a text in the window)
            value, error = None, (str(e), getattr(e, "detail", ""))
        try:
            self._ready.emit(done, value, error)
        except RuntimeError:
            pass                    # the window is closed

    def _do(self, busy, work, done):
        self._busy = busy
        self.changed.emit()
        self._work.put((work, done))

    def _tell(self, engine):
        def tell(event):
            try:
                self._event.emit(engine[0], event)
            except RuntimeError:
                pass
        return tell

    # ---- starting ---------------------------------------------------------------------

    def start(self):
        def look():
            ring = Keys()
            return {p: ring.get(p) is not None for p in NAMES}

        def looked(has, error):
            self._busy = ""
            self._has = has or dict.fromkeys(NAMES, False)
            self._problem = problem_text(*error) if error else ""
            if not self._has[self._provider]:
                other = next((p for p in NAMES if self._has[p]), None)
                self._provider = other or self._provider
            self._begin()
        self._do("starting", look, looked)

    def _begin(self, then=None):
        """Start goose with the choices of now. then: what to do when it runs."""
        old, self._engine = self._engine, None
        self._asks = []
        if not self._has.get(self._provider):
            if old:
                self._work.put((old.stop, lambda *_: None))
            self._busy = ""
            self.changed.emit()
            return
        provider, model, folder = self._provider, self._model.get(self._provider), self._folder
        on = self._addons.active()

        def work():
            if old:
                old.stop()
            models = self._models.get(provider)
            chosen = model
            if not models:
                try:
                    models = gate.models(provider, Keys().get(provider) or "", self.url)
                except gate.ProviderError:
                    if not chosen:
                        raise
                    models = []        # offline: the old conversations can still be read
            chosen = chosen or best(provider, models)
            if folder == os.path.join(documents(), "Pit Crew"):
                os.makedirs(folder, exist_ok=True)
            holder = [None]
            engine = holder[0] = self.engine_class(folder, provider, chosen, lambda: Keys().get(provider), self._tell(holder), url=self.url,
                                                   addons=on, secret=lambda name: Keys().get(name))
            engine.start()
            return engine, models, chosen, engine.sessions()

        def begun(value, error):
            self._busy = ""
            if error:
                self._problem = problem_text(*error)
            else:
                self._engine, models, chosen, chats = value
                if models:
                    self._models[provider] = models
                self._model[provider] = chosen
                self._problem = ""
                self._list(chats)
                if then:
                    then()
            self.changed.emit()
        self._do("starting", work, begun)

    def _again(self):
        """After another choice: the conversation that was open goes on with it."""
        current = self._current
        self._save()
        self._begin(lambda: self.open(current) if current else None)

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

    # ---- conversations ------------------------------------------------------------------

    def _list(self, chats):
        def when(text):
            try:
                time = datetime.fromisoformat(text).astimezone()
            except (TypeError, ValueError):
                return ""
            here = QLocale.system()
            if time.date() == datetime.now().date():
                return _("Today")
            return here.toString(time.date(), QLocale.FormatType.ShortFormat)
        firsts = self._titles()
        for c in chats:
            if c.get("title") in (None, "", NAMELESS):
                c["title"] = firsts.get(c["sessionId"])
        self._chats = [{"id": c["sessionId"], "title": c.get("title") or _("New conversation"), "when": c.get("when") or when(c.get("updatedAt"))} for c in chats]
        self.titled.emit()

    def _titles(self, **changed):
        """The first question of every conversation. changed: id=title, or None when it is deleted."""
        try:
            saved = json.loads(self._firsts.read_text())
            saved = saved if isinstance(saved, dict) else {}
        except (OSError, ValueError):
            saved = {}
        if changed:
            saved = {k: v for k, v in {**saved, **changed}.items() if v}
            self._firsts.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
            self._firsts.write_text(json.dumps(saved, ensure_ascii=False))
            self._firsts.chmod(0o600)
        return saved

    def _refresh(self):
        engine = self._engine
        if engine:
            self._work.put((engine.sessions, lambda chats, error: self._list(chats) if chats is not None and engine is self._engine else None))

    def _empty(self):
        self._flush()
        self._current, self._always, self._asks = "", set(), []
        self.talk.clear()

    @Slot()
    def newChat(self):
        if not self._busy:
            self._empty()
            self.changed.emit()

    @Slot(str)
    def open(self, chat):
        engine = self._engine
        if self._busy or not engine:
            return
        self._empty()
        self._current = chat

        def opened(_value, error):
            self._flush()
            self._busy = ""
            if error:
                self._current = ""
                self.failed.emit(problem_text(*error))
            else:
                self._addons.told(engine.lame)
            self.changed.emit()
        self._do("opening", lambda: engine.load(chat), opened)

    @Slot(str)
    def remove(self, chat):
        engine = self._engine
        if self._busy or not engine:
            return

        def removed(_value, error):
            self._busy = ""
            if error:
                self.failed.emit(problem_text(*error))
            else:
                self._titles(**{chat: None})
                if chat == self._current:
                    self._empty()
            self._refresh()
            self.changed.emit()
        self._do("opening", lambda: engine.delete(chat), removed)

    @Slot(str, result=bool)
    def ask(self, text):
        engine = self._engine
        if self._busy or not engine or not text.strip():
            return False
        self._busy, self._thinks = "answering", True
        self.talk.add("me", text.strip())
        self.changed.emit()
        chat = self._current

        def work():
            return chat or engine.new()

        def begun(value, error):
            if engine is not self._engine:
                return
            if error:
                return self._answered(None, error)
            fresh, self._current = not self._current, value
            if fresh:
                self._addons.told(engine.lame)
                self._titles(**{value: text.strip().split("\n")[0][:60]})
                self._list([{"sessionId": value, "title": None, "updatedAt": datetime.now().astimezone().isoformat()}]
                           + [{"sessionId": c["id"], "title": c["title"], "when": c["when"]} for c in self._chats])
            if self._busy == "stopping":         # Stop was pressed before it began
                return self._answered("cancelled", None)
            # A thread of its own: this waits until the whole answer is there
            threading.Thread(target=self._try, daemon=True, args=(
                lambda: engine.ask(value, text.strip()),
                lambda why, wrong: self._answered(why, wrong) if engine is self._engine else None)).start()
        self._work.put((work, begun))
        return True

    def _answered(self, why, error):
        self._flush()
        fault = self._engine.fault if self._engine else None
        self._busy, self._thinks, self._asks = "", False, []
        for n, row in enumerate(self.talk.rows):       # what was stopped is not still going on
            if row["kind"] == "tool" and row["state"] in ("pending", "in_progress"):
                self.talk.change(n, state="stopped")
        if error:
            self.talk.add("bad", problem_text(*(fault or error)))
        elif why == "cancelled":
            self.talk.add("bad", _("Stopped."))
        elif why == "max_tokens":
            self.talk.add("bad", _("The answer became too long and was cut off. Ask Pit Crew to go on."))
        elif why == "refusal":
            self.talk.add("bad", _("The model does not want to answer this."))
        if error and error[0] == "not-running":
            self._begin(None)
        else:
            self._refresh()
        self.changed.emit()

    @Slot()
    def stop(self):
        engine, chat = self._engine, self._current
        if self._busy != "answering" or not engine:
            return
        self._busy, self._asks = "stopping", []
        self.changed.emit()
        if chat:
            try:
                engine.cancel(chat)
            except EngineError:
                pass                                   # it ended just now

    # ---- what happens ---------------------------------------------------------------------

    def _flush(self):
        if self._buffer:
            text, self._buffer = self._buffer, ""
            self.talk.write(text)

    def _happened(self, engine, event):
        kind = event["kind"]
        if engine is not self._engine or (event.get("session") and event["session"] != self._current and kind != "title"):
            return
        if kind == "text":
            self._buffer += event["text"]
            if not self._pace.isActive():
                self._pace.start()
            self._thinking(False)
            return
        if kind == "title":
            self._chats = [{**c, "title": event["text"]} if c["id"] == event["session"] else c for c in self._chats]
            self.titled.emit()
            return
        if kind == "thought":
            self._thinking(True)
            return
        self._flush()
        if kind == "said":
            self.talk.add("me", event["text"])
        elif kind == "tool":
            self.talk.tool(event)
            self._thinking(event.get("status") in ("completed", "failed"))
        elif kind == "ask":
            if event["tool"] in self._always and self._busy == "answering":
                self._answer(event["id"], True)
            else:
                what, detail = described(event["tool"], event["title"], event["input"], self._addons.names())
                self._asks.append({"id": event["id"], "tool": event["tool"], "what": what, "detail": detail})
                self.changed.emit()
        elif kind == "stopped" and self._busy == "":
            self._begin(None)

    def _thinking(self, on):
        if self._busy == "answering" and on != self._thinks:
            self._thinks = on
            self.changed.emit()

    def _answer(self, number, yes):
        try:
            self._engine.answer(number, yes)
        except (EngineError, AttributeError):
            pass                                       # it stopped; that is told separately

    @Slot(str, bool, bool)
    def reply(self, number, yes, always):
        """The permission card. always: also the next times, for this tool in this conversation."""
        ask = next((a for a in self._asks if str(a["id"]) == number), None)
        if not ask:
            return
        self._asks.remove(ask)
        self._answer(ask["id"], yes)
        if yes and always:
            self._always.add(ask["tool"])
            for other in [a for a in self._asks if a["tool"] == ask["tool"]]:
                self._asks.remove(other)
                self._answer(other["id"], True)
        self.changed.emit()

    @Slot()
    def askAgain(self):
        self._always = set()
        self.changed.emit()

    # ---- key, model and folder ----------------------------------------------------------------

    @Slot(str)
    def chooseProvider(self, provider):
        if not self._busy and provider in NAMES and provider != self._provider:
            self._provider = provider
            self._problem = ""
            self._again()

    @Slot(str)
    def chooseModel(self, model):
        if not self._busy and model:
            self._model[self._provider] = model
            self._again()

    @Slot()
    def chooseFolder(self):
        if not self._busy:
            self._folders.folder(_("Folder for Pit Crew"), _("Choose"), self._folder if os.path.isdir(self._folder) else None)

    def _folder_chosen(self, path):
        try:
            path = fence.check_folder(path)
        except fence.FenceError as error:
            self.failed.emit(problem_text(str(error)))
            return
        if path != self._folder and not self._busy:
            self._folder = path
            self._empty()
            self._save()
            self._begin()

    @Slot(str)
    def saveKey(self, key):
        """Try it first: asking which models there are costs nothing."""
        provider, key = self._provider, "".join(key.split())
        if self._busy or not key:
            return

        def work():
            if not key.isascii() or not key.isprintable():
                raise gate.ProviderError("key-refused")
            models = gate.models(provider, key, self.url)
            Keys().set(provider, key)
            return models

        def saved(models, error):
            self._busy = ""
            if error:
                self.failed.emit(problem_text(*error))
                self.changed.emit()
                return
            self._has[provider], self._models[provider] = True, models
            if self._model.get(provider) not in [m[0] for m in models]:
                self._model[provider] = best(provider, models)
            self.done.emit(_("The key works and is in your keyring."))
            self._again()
        self._do("checking", work, saved)

    @Slot()
    def removeKey(self):
        provider = self._provider
        if self._busy:
            return

        def removed(_value, error):
            self._busy = ""
            if error:
                self.failed.emit(problem_text(*error))
            else:
                self._has[provider] = False
                self._models.pop(provider, None)
                self._empty()
                self.done.emit(_("The key is removed from this Pi. To make it useless everywhere, delete it on the website of the provider too."))
                self._begin()
            self.changed.emit()
        self._do("checking", lambda: Keys().remove(provider), removed)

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

    def close(self):
        """The window is closed: nothing may stay behind."""
        engine, self._engine = self._engine, None
        if engine:
            engine.stop()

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
    models = Property("QVariantList", lambda self: [{"value": i, "label": n} for i, n in self._models.get(self._provider, [])], notify=changed)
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
        self.path = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}", "lychee-assistant.sock")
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

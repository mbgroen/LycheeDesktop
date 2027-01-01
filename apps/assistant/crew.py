"""What Pit Crew does, for the window (assistant.py) and the terminal (terminal.py): the choices
(~/.config/lychee/assistant.json), the conversations, what happens in them and asking permission.

No Qt here. Who uses it makes a class of Core, with
    changed, titled, failed, done   something to tell, with connect and emit (Qt's signals, or Told)
    talk, _addons                   the rows of the conversation, and the extensions
    _give, _report                  bring something from a thread to the thread of the screen
    _soon                           call _flush() within a tenth of a second
"""
import json
import os
import queue
import socket
import threading
from datetime import datetime
from pathlib import Path

from gi.repository import GLib

import chats
import fence
import files
import gate
from engine import Engine, EngineError, state_folder
from keys import Keys
from languages import _
from texts import problem_text
from words import blocks, harmless, shown

NAMELESS = "New Chat"          # what goose calls a conversation before it has a title
CHOICES = Path.home() / ".config" / "lychee" / "assistant.json"
NAMES = {"openrouter": "OpenRouter", "anthropic": "Anthropic", "openai": "OpenAI"}
KEY_PAGES = {"openrouter": "https://openrouter.ai/settings/keys", "anthropic": "https://platform.claude.com/settings/keys", "openai": "https://platform.openai.com/api-keys"}
LONGEST_SHOWN = 20_000         # characters of what a command said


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


def meeting_place():
    """The socket of the window that is open (assistant.Only)."""
    return os.path.join(os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}", "lychee-assistant.sock")


def window_open():
    try:
        with socket.socket(socket.AF_UNIX) as other:
            other.settimeout(2)
            other.connect(meeting_place())
        return True
    except OSError:
        return False


class Told:
    """A signal without Qt."""
    def __init__(self):
        self.who = []

    def connect(self, who):
        self.who.append(who)

    def emit(self, *what):
        for who in self.who:
            who(*what)


class Rows:
    """The conversation as rows: me (detail: the names of added files), text, code, tool, bad."""

    def __init__(self):
        self.rows = []
        self._raw, self._first = "", 0      # the piece of answer that is being made, and its first row

    def add(self, kind, text="", **more):
        self._raw = ""
        self._insert({"kind": kind, "text": text, **more})

    def clear(self):
        self.rows = []
        self._raw = ""

    def _insert(self, row):
        self.rows.append(row)

    def added(self, name):
        """A file that came with the question above."""
        if not self.rows or self.rows[-1]["kind"] != "me":
            self.add("me")
        before = self.rows[-1].get("detail", "")
        self.change(len(self.rows) - 1, detail=before + "\n" * bool(before) + shown(name))

    def change(self, n, **values):
        """True when something is different now."""
        new = any(self.rows[n].get(k) != v for k, v in values.items())
        self.rows[n].update(values)
        return new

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


class Core:
    words_for = staticmethod(problem_text)
    engine_class = Engine              # a test gives another
    url = None

    def _prepare(self):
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
        self._kept = chats.Chats(state_folder())
        self._mine = {}                # the options of this conversation (chats.py)
        self._files = []               # added, for the next question (files.py)
        self.locked = False            # the keyring wants its password first
        self._read()
        self._work = queue.Queue()
        self._work.put((self._kept.tidy, lambda *_: None))
        threading.Thread(target=self._worker, daemon=True).start()

    @staticmethod
    def ring():
        return Keys()

    @staticmethod
    def _date(day):
        return day.strftime("%x")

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
        self._give(done, value, error)

    def _do(self, busy, work, done):
        self._busy = busy
        self.changed.emit()
        self._work.put((work, done))

    def _tell(self, engine):
        def tell(event):
            self._report(engine[0], event)
        return tell

    # ---- starting ---------------------------------------------------------------------

    def start(self):
        def look():
            ring = self.ring()
            return {p: ring.get(p) is not None for p in NAMES}

        def looked(has, error):
            self._busy = ""
            self._has = has or dict.fromkeys(NAMES, False)
            self._problem = problem_text(*error) if error else ""
            self.locked = bool(error) and error[0] == "locked"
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
        mine, on = self._mine, self._taking_part()
        own = mine.get("models", {}).get(provider)
        box = mine.get("box") or self._kept.new_box()

        def work():
            if old:
                old.stop()
            models = self._models.get(provider)
            chosen = model
            if not models:
                try:
                    models = gate.models(provider, self.ring().get(provider) or "", self.url)
                except gate.ProviderError:
                    if not chosen:
                        raise
                    models = []        # offline: the old conversations can still be read
            chosen = chosen or best(provider, models)
            use = own if own and (not models or own in [m[0] for m in models]) else chosen
            if folder == os.path.join(documents(), "Pit Crew"):
                os.makedirs(folder, exist_ok=True)
            holder = [None]
            engine = holder[0] = self.engine_class(folder, provider, use, lambda: self.ring().get(provider), self._tell(holder), url=self.url,
                                                   addons=on, secret=lambda name: self.ring().get(name), internet=mine.get("internet", chats.STANDARD),
                                                   effort=mine.get("effort"), files=self._kept.box(box))
            engine.made_for, engine.box, engine.taken = self._wants(provider, on, mine), box, "box" in mine
            engine.start()
            return engine, models, chosen, engine.sessions()

        def begun(value, error):
            self._busy = ""
            if error:
                self._problem = problem_text(*error)
                if not self._current:
                    self._mine.pop("box", None)      # the files of a conversation that did not open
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

    # ---- what counts for this conversation ------------------------------------------------

    def _taking_part(self):
        """The extensions of this conversation: those that are on, unless it says otherwise."""
        own = self._mine.get("addons", {})
        return [a for a in self._addons.every() if own.get(a["id"], a["on"])]

    @staticmethod
    def _wants(provider, on, mine):
        return provider, [a["id"] for a in on], mine.get("internet", chats.STANDARD), mine.get("effort"), mine.get("models", {}).get(provider)

    def _suits(self):
        """Is goose running with the options of this conversation? The files of another one may
        not be in its fence either."""
        engine, box = self._engine, self._mine.get("box")
        return bool(engine) and engine.made_for == self._wants(self._provider, self._taking_part(), self._mine) and (
            engine.box == box if box else not engine.taken)

    def _option(self, name, value):
        """value: None for the same as all conversations."""
        if self._busy or self._mine.get(name) == value:
            return
        self._mine = {k: v for k, v in {**self._mine, name: value}.items() if v is not None}
        if self._current:
            self._kept.set(self._current, self._mine)
        self._again()

    def modelNow(self):
        own = self._mine.get("models", {}).get(self._provider)
        there = [m[0] for m in self._models.get(self._provider, [])]
        return own if own and (not there or own in there) else self._model.get(self._provider, "")

    def blind(self):
        """The model of this conversation cannot look at pictures."""
        return any(m[0] == self.modelNow() and m[2] is False for m in self._models.get(self._provider, []))

    def chatModel(self, model):
        if model and model != self.modelNow():
            self._option("models", {**self._mine.get("models", {}), self._provider: model})

    def chatInternet(self, value):
        if value == "on" and not fence.has_network():
            self.failed.emit(problem_text("net-missing"))
        elif value in chats.INTERNET:
            self._option("internet", None if value == chats.STANDARD else value)

    def chatEffort(self, value):
        """low, high, or "" for the standard."""
        if value in ("", "low", "high") and value != self._mine.get("effort", ""):
            self._option("effort", value)

    def chatAddon(self, which, on):
        always = next((a["on"] for a in self._addons.every() if a["id"] == which), None)
        if always is None:
            return
        own = {k: v for k, v in self._mine.get("addons", {}).items() if k != which}
        self._option("addons", ({**own, which: on} if on != always else own) or None)

    # ---- files for the next question --------------------------------------------------------

    def addFile(self, path):
        try:
            if len(self._files) >= files.MOST:
                raise files.FileError("file-many")
            one = files.look(path, self._folder)
        except files.FileError as error:
            self.failed.emit(problem_text(str(error)))
            return False
        if one["path"] not in [f.get("path") for f in self._files]:
            self._files.append(one)
            self.changed.emit()
        return True

    def addPicture(self, data):
        """data: a picture (PNG) that was copied."""
        if len(self._files) >= files.MOST or len(data) > files.LARGEST:
            self.failed.emit(problem_text("file-many" if len(self._files) >= files.MOST else "file-large"))
            return
        self._files.append({"name": files.safe_name(_("Picture") + ".png"), "data": data, "picture": True})
        self.changed.emit()

    def dropFile(self, n):
        if 0 <= n < len(self._files):
            del self._files[n]
            self.changed.emit()

    def _still_there(self):
        """The added files, as they are now; it says so when one is not."""
        for one in self._files:
            try:
                if "path" in one and files.look(one["path"], self._folder)["path"] != one["path"]:
                    raise files.FileError("file-gone")
            except files.FileError as error:
                self.failed.emit(shown(one["name"]) + ": " + problem_text(str(error)))
                return False
        return True

    # ---- conversations ------------------------------------------------------------------

    def _list(self, chats):
        def when(text):
            try:
                time = datetime.fromisoformat(text).astimezone()
            except (TypeError, ValueError):
                return ""
            if time.date() == datetime.now().date():
                return _("Today")
            return self._date(time.date())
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
        self._mine = {}
        self.talk.clear()

    def newChat(self):
        if not self._busy:
            self._empty()
            if self._has.get(self._provider) and not self._suits():
                self._begin()
            self.changed.emit()

    def open(self, chat):
        if self._busy or not self._engine:
            return
        self._empty()
        self._mine = self._kept.get(chat)
        if self._suits():
            self._load(chat)
        else:
            self._begin(lambda: self._load(chat))

    def _load(self, chat):
        engine, self._current = self._engine, chat

        def opened(_value, error):
            self._flush()
            self._busy = ""
            if error:
                self._current, self._mine = "", {}
                self.failed.emit(problem_text(*error))
                if not self._suits():
                    return self._begin()
            else:
                self._addons.told(engine.lame)
            self.changed.emit()
        self._do("opening", lambda: engine.load(chat), opened)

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
                self._kept.forget(chat)
                if chat == self._current:
                    self._empty()
                    if not self._suits():
                        return self._begin()       # it still has what belonged to that conversation
            self._refresh()
            self.changed.emit()
        self._do("opening", lambda: engine.delete(chat), removed)

    def ask(self, text):
        engine = self._engine
        if self._busy or not engine or not text.strip() or not self._still_there():
            return False
        if self._current:                        # the window and the terminal can both change them
            self._mine = self._kept.get(self._current)
        if not self._suits():
            self.failed.emit(_("The options of this conversation were changed in another Pit Crew. Send your question again."))
            self._again()
            return False
        added, self._files = self._files, []
        self._busy, self._thinks = "answering", True
        self.talk.add("me", text.strip())
        for one in added:
            self.talk.added(one["name"])
        if any("data" in f or not f["path"].startswith(os.path.realpath(self._folder) + "/") for f in added):
            self._mine, engine.taken = {**self._mine, "box": engine.box}, True
        self.changed.emit()
        chat, mine, folder = self._current, self._mine, self._folder

        def work():
            # Known before the copies are there, so deleting the conversation takes them along
            if chat and added:
                self._kept.set(chat, mine)
            pieces = files.put(added, self._kept.box(engine.box), folder) if added else []
            session = chat or engine.new()
            if not chat and mine:
                self._kept.set(session, mine)
            return session, pieces

        def begun(value, error):
            if engine is not self._engine:
                return
            if error:
                return self._answered(None, error)
            value, pieces = value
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
                lambda: engine.ask(value, text.strip(), pieces),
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
            self._soon()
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
        elif kind == "added":
            self.talk.added(event["name"])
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

    def askAgain(self):
        self._always = set()
        self.changed.emit()

    # ---- key, model and folder ----------------------------------------------------------------

    def chooseProvider(self, provider):
        if not self._busy and provider in NAMES and provider != self._provider:
            self._provider = provider
            self._problem = ""
            self._again()

    def chooseModel(self, model):
        if not self._busy and model:
            self._model[self._provider] = model
            self._again()

    def useFolder(self, path):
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

    def saveKey(self, key):
        """Try it first: asking which models there are costs nothing."""
        provider, key = self._provider, "".join(key.split())
        if self._busy or not key:
            return

        def work():
            if not key.isascii() or not key.isprintable():
                raise gate.ProviderError("key-refused")
            models = gate.models(provider, key, self.url)
            self.ring().set(provider, key)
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
        self._do("checking", lambda: self.ring().remove(provider), removed)

    def close(self):
        """It ends: nothing may stay behind."""
        engine, self._engine = self._engine, None
        if engine:
            engine.stop()

"""The engine of the assistant: goose behind the fence, driven over ACP.

The Agent Client Protocol is lines of JSON over stdin and stdout of `goose acp`. The window
and the terminal version both use this class; it knows nothing of Qt. What happens comes to
`tell(event)`, a dictionary with `kind`, from a thread of its own:

    text, thought     session, text: the answer, while it is made
    said              session, text: what the user said, when a conversation is loaded
    added             session, name: a file that came with it
    tool              session, id, and what is known of tool, title, status, input, content
    ask               session, id, tool, title, input: may it do this? Reply with answer(id, yes)
    title             session, text: the name goose made up for a conversation
    stopped           goose ended by itself; `code` is its exit code

A conversation has options (chats.py). What belongs to the fence (the internet, the extensions, the
added files) is fixed while goose runs: another choice starts it again, so it cannot be half true.

The methods wait for goose, so call them from a thread; `ask` waits until the answer is complete.
"""
import json
import os
import shutil
import subprocess
import tempfile
import threading
from collections import deque
from concurrent.futures import Future, TimeoutError as Late

import extensions
import fence
import files
from gate import PROVIDERS, Gate

WAIT = 30                      # seconds for anything but an answer of the model
PRETEND = "added-outside-the-fence"
# goose gives a model that it does not know yet 4096, too few when the model also thinks
MORE = {"anthropic": {"GOOSE_MAX_TOKENS": "32000"},
        # Free, but with few questions a day: none is spent on making up a title
        "openrouter": {"GOOSE_DISABLE_SESSION_NAMING": "true"}}
# Goes along with every question, so the assistant does not try what cannot work
ABOUT = ("You are Pit Crew, the assistant of Lychee Desktop on a Raspberry Pi. Commands run in a "
         "sandbox: only the working directory can be changed, there is %s, no sudo and no "
         "access to the desktop or other files. Files that the user added to the conversation are in "
         + fence.FILES + ", read-only. If a task needs something you cannot do, explain in plain words "
         "what the user can do.")
NETWORK = {False: "no network", True: "access to the internet and the home network, but not to services of this Pi"}

# goose's settings, read-only for goose itself: the tools to look, change files and run commands.
# What goose turns on by itself is off: changing its own extensions, making apps, starting
# more assistants, analysing code. That also makes every question shorter, so cheaper.
OFF = ["analyze", "apps", "extensionmanager", "summon"]
SETTINGS = "extensions:\n" + "".join(
    f"  {name}:\n    type: platform\n    name: {name}\n    description: ''\n    enabled: {on}\n"
    for name, on in [("developer", "true"), *((name, "false") for name in OFF)])


class EngineError(Exception):
    """str(error) is a code: no-goose, no-bubblewrap, not-running, late, refused; detail: goose's words."""

    def __init__(self, code, detail=""):
        super().__init__(code)
        self.detail = detail
        if detail:
            self.add_note(detail)              # for a log; the window has texts of its own


def state_folder():
    base = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
    return os.path.join(base, "lychee", "assistant")


class Engine:
    def __init__(self, folder, provider, model, key, tell, state=None, goose=None, url=None,
                 addons=(), secret=None, internet="extensions", effort=None, files=""):
        """key: a function that gives the key of the provider (Keys().get).
        addons: the extensions that are on (extensions.Store); secret: gives a key of one by its name.
        internet: off, extensions (only those that may) or on (commands too); effort: how long the
        model thinks, None, low, high or "" (back to the standard); files: the folder with what the
        user added. state, goose and url are for the tests."""
        self.folder = fence.check_folder(folder)
        self.provider, self.model, self.key, self.tell = provider, model, key, tell
        self.state = state or state_folder()
        self.goose = goose or fence.GOOSE
        self.url = url
        self.internet, self.effort, self.files = internet if internet in ("extensions", "on") else "off", effort, files
        self.addons = extensions.without_internet(addons) if self.internet == "off" else list(addons)
        self.secret, self.outlets = secret, None
        self.efforts = []                      # what goose can choose from for this model; empty: not known
        self.process = self.gate = self.sockets = None
        self.words = deque(maxlen=40)          # the last lines goose wrote, for a fault
        self._lock = threading.Lock()
        self._number, self._waiting, self._asked, self._tools = 0, {}, {}, {}
        self._closing = False

    # Starting and stopping

    def start(self):
        if not os.access(self.goose, os.X_OK):
            raise EngineError("no-goose")
        if not shutil.which("bwrap"):
            raise EngineError("no-bubblewrap")
        for name in ("config", "data", "state"):
            os.makedirs(os.path.join(self.state, name), mode=0o700, exist_ok=True)
        self._settle_in(os.path.join(self.state, "config", "config.yaml"))
        if self.files:
            os.makedirs(self.files, mode=0o700, exist_ok=True)
        self._closing = False
        self.sockets = tempfile.mkdtemp(prefix="lychee-assistant-",
                                        dir=os.environ.get("XDG_RUNTIME_DIR"))
        try:
            self.gate = Gate(os.path.join(self.sockets, "gate.sock"), self.provider,
                             self.key, self.url)
            self.outlets = extensions.Outlets(self.addons, self.state, self.folder, self.secret, self.sockets)
            self.process = subprocess.Popen(
                fence.command(self.folder, self.state, self.sockets, self._environment(), self.goose, self.files, self.internet == "on"),
                stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                text=True, encoding="utf-8", errors="replace", bufsize=1)
            threading.Thread(target=self._read, args=(self.process,), daemon=True).start()
            threading.Thread(target=self._listen, args=(self.process,), daemon=True).start()
            self._call("initialize", {"protocolVersion": 1, "clientCapabilities": {},
                                      "clientInfo": {"name": "lychee-assistant", "version": "1"}})
        except BaseException:
            self.stop()
            raise

    @staticmethod
    def _settle_in(path):
        """goose's settings; left alone when they are right, since another Pit Crew (the window and
        the terminal) may be reading them."""
        try:
            with open(path) as file:
                if file.read() == SETTINGS:
                    return
        except OSError:
            pass
        with open(path, "w") as file:
            file.write(SETTINGS)

    def _environment(self):
        name = PROVIDERS[self.provider]["goose"]
        return {"GOOSE_PROVIDER": name, "GOOSE_MODEL": self.model,
                name.upper() + "_HOST": f"http://127.0.0.1:{fence.PORT}",
                name.upper() + "_API_KEY": PRETEND,
                "GOOSE_MODE": "approve",             # goose's own default asks nothing
                "GOOSE_DISABLE_KEYRING": "1",        # there is none in the fence, and no key
                "GOOSE_TELEMETRY_ENABLED": "false", "OTEL_SDK_DISABLED": "true",
                "GOOSE_MOIM_MESSAGE_TEXT": ABOUT % NETWORK[self.internet == "on"], **MORE.get(self.provider, {}),
                "LANG": os.environ.get("LANG", "C.UTF-8")}

    def stop(self):
        self._closing = True
        process, self.process = self.process, None
        if process:
            process.terminate()                      # bubblewrap takes all inside along
            try:
                process.wait(5)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()
            try:
                process.stdin.close()
            except OSError:
                pass                                 # what goose no longer read
        if self.outlets:
            self.outlets.close()
            self.outlets = None
        if self.gate:
            self.gate.close()
            self.gate = None
        if self.sockets:
            shutil.rmtree(self.sockets, ignore_errors=True)
            self.sockets = None
        if self.files:
            try:
                os.rmdir(self.files)                 # only when nothing was added
            except OSError:
                pass

    # Conversations

    def _open(self, method, **values):
        """A conversation, with the extensions that are on. One that does not work is left out;
        why is in `lame`: {id: (code, detail)}."""
        outlets = self.outlets
        if not outlets:
            raise EngineError("not-running")
        try:
            return self._call(method, {**values, "cwd": self.folder, "mcpServers": outlets.open()},
                              wait=WAIT + (150 if self.addons else 0))
        finally:
            outlets.shut()

    @property
    def lame(self):
        return dict(self.outlets.faults) if self.outlets else {}

    def new(self):
        made = self._open("session/new")
        self._think(made["sessionId"], made)
        return made["sessionId"]

    def _set(self, session, name, value):
        return self._call("session/set_config_option", {"sessionId": session, "configId": name, "value": value})

    def _think(self, session, told):
        """How long it thinks, as far as this model has that choice. told: what goose answered last."""
        option = next((o for o in told.get("configOptions") or [] if o.get("id") == "thinking_effort"), {})
        self.efforts = [o.get("value") for o in option.get("options") or [] if isinstance(o, dict)]
        if self.effort is None or not set(self.efforts) - {"off"}:
            return
        # goose cannot forget a choice, so the standard is then the one in the middle
        value = next((e for e in (self.effort or "medium", "high") if e in self.efforts), self.efforts[-1])
        self._set(session, "thinking_effort", value)

    def sessions(self):
        return self._call("session/list", {"cwd": self.folder}).get("sessions", [])

    def load(self, session):
        """Go on with a conversation; what was said comes as events first. It remembers its own
        provider and model, so it is told the ones that are chosen now."""
        self._open("session/load", sessionId=session)
        for name, value in (("provider", PROVIDERS[self.provider]["goose"]), ("model", self.model)):
            told = self._set(session, name, value)
        self._think(session, told)

    def delete(self, session):
        self._call("session/delete", {"sessionId": session})

    @property
    def fault(self):
        """Why the provider did not answer the last question: (code, its words), or None."""
        return self.gate.fault if self.gate else None

    def ask(self, session, text, more=()):
        """more: the pieces for what was added, from files.put().
        Returns why it ended: end_turn, cancelled, max_tokens, refusal…"""
        answer = self._call("session/prompt", {"sessionId": session, "prompt": [
            {"type": "text", "text": text}, *more]}, wait=None)
        return answer.get("stopReason")

    def cancel(self, session):
        self._send({"method": "session/cancel", "params": {"sessionId": session}})
        for number, (asked, _) in list(self._asked.items()):
            if asked == session:
                self._settle(number, {"outcome": "cancelled"})

    def answer(self, number, yes):
        """The reply to an `ask` event. Allowing is for this one time: goose cannot remember it."""
        options = self._asked.get(number, (None, []))[1]
        wanted = "allow_once" if yes else "reject_once"
        choice = next((o["optionId"] for o in options if o.get("kind") == wanted), None)
        self._settle(number, {"outcome": "selected", "optionId": choice} if choice
                     else {"outcome": "cancelled"})

    def _settle(self, number, outcome):
        if self._asked.pop(number, None):
            self._send({"id": number, "result": {"outcome": outcome}})

    # Lines of JSON

    def _send(self, message):
        process = self.process
        try:
            with self._lock:
                process.stdin.write(json.dumps({"jsonrpc": "2.0", **message}) + "\n")
                process.stdin.flush()
        except (AttributeError, OSError, ValueError):
            raise EngineError("not-running") from None

    def _call(self, method, params, wait=WAIT):
        with self._lock:
            self._number += 1
            number = self._number
            future = self._waiting[number] = Future()
        try:
            self._send({"id": number, "method": method, "params": params})
            return future.result(wait) or {}
        except Late:
            raise EngineError("late", method) from None
        finally:
            self._waiting.pop(number, None)

    def _listen(self, process):
        for line in process.stderr:
            self.words.append(line.rstrip())

    def _read(self, process):
        for line in process.stdout:
            try:
                message = json.loads(line)
            except ValueError:
                continue
            if isinstance(message, dict):
                self._receive(message)
        code = process.wait()
        for future in list(self._waiting.values()):
            if not future.done():
                future.set_exception(EngineError("not-running"))
        self._asked.clear()
        if not self._closing:
            self.tell({"kind": "stopped", "code": code})

    def _receive(self, message):
        method, number = message.get("method"), message.get("id")
        params = message.get("params") or {}
        if method is None:
            future = self._waiting.get(number)
            if future and not future.done():
                if "error" in message:
                    said = message["error"]
                    future.set_exception(EngineError("refused", " ".join(
                        str(said[part]) for part in ("message", "data") if said.get(part))))
                else:
                    future.set_result(message.get("result"))
        elif method == "session/update":
            self._update(params.get("sessionId"), params.get("update") or {})
        elif method == "session/request_permission":
            call = params.get("toolCall") or {}
            self._asked[number] = (params.get("sessionId"), params.get("options") or [])
            self.tell({"kind": "ask", "session": params.get("sessionId"), "id": number,
                       "tool": self._tools.get(call.get("toolCallId"), ""), "title": call.get("title") or "", "input": call.get("rawInput")})
        elif number is not None:                     # something we do not offer
            self._send({"id": number, "error": {"code": -32601, "message": "not supported"}})

    def _update(self, session, update):
        what = update.get("sessionUpdate")
        if what in ("agent_message_chunk", "agent_thought_chunk", "user_message_chunk"):
            text = (update.get("content") or {}).get("text")
            if text:
                kind = {"agent_message_chunk": "text", "agent_thought_chunk": "thought"}.get(what, "said")
                text, names = files.told(text) if kind == "said" else (text, [])
                if text:
                    self.tell({"kind": kind, "session": session, "text": text})
                for name in names:
                    self.tell({"kind": "added", "session": session, "name": name})
        elif what == "session_info_update" and update.get("title"):
            self.tell({"kind": "title", "session": session, "text": update["title"]})
        elif what in ("tool_call", "tool_call_update"):
            event = {"kind": "tool", "session": session, "id": update.get("toolCallId")}
            about = ((update.get("_meta") or {}).get("goose") or {}).get("toolCall") or {}
            if about.get("toolName"):
                event["tool"] = self._tools[event["id"]] = about["toolName"]
            for name, ours in (("title", "title"), ("status", "status"), ("rawInput", "input"),
                               ("content", "content")):
                if update.get(name) is not None:
                    event[ours] = update[name]
            self.tell(event)

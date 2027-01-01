"""Extensions of the assistant (MCP servers): which there are, and running each in a fence of its own.

An extension never runs inside the fence of goose. It runs next to it, and only its lines of JSON
go in, over a socket: goose starts `relay.py pipe`, which passes them on. So the assistant has no
network while an extension may have it, and the assistant cannot reach what an extension keeps.

What an extension gets, and nothing more:

- the programs of the system, read-only, and a home folder of its own;
- the folders that the user chose for it, to read or also to change;
- the network, if the user allows it: a network of its own, made by pasta (the package passt).
  The internet and the home network can be reached, the services of the Pi itself cannot;
- its own keys, from the keyring, as variables. They are never in a file or on a command line.

An extension from a file (.mcpb, bundle.py) is /extension in its fence, read-only.
An extension with a web address runs on a computer of someone else; web.py speaks to it.
This knows nothing of Qt; the terminal version will use it too.
"""
import json
import os
import re
import shlex
import shutil
import socket
import subprocess
import threading
import time
from collections import deque
from urllib.parse import urlsplit

import bundle
import fence
import web

PATH = "/usr/local/bin:/usr/bin:/bin"
LARGEST = 16 * 1024 * 1024     # one line of an extension
NEW = ".new-"                   # the files of a bundle until it has been checked
ROOTS = ("package.json", "pyproject.toml", "setup.py", ".git")


class ExtensionError(Exception):
    """str(error) is a code, detail what belongs to it; the window has the texts."""

    def __init__(self, code, detail=""):
        super().__init__(code)
        self.detail = detail


# ---- what the user typed ------------------------------------------------------------------

def understand(text):
    """A command, a web address, or the piece of settings (JSON) that websites give for other
    assistants. Returns {name, command | url, values}; values: variables, or headers of an address."""
    text = re.sub("[\u2028\u2029\r]", "\n", text).strip()      # as a field of one line keeps them
    if not text:
        raise ExtensionError("ext-empty")
    if text.startswith("{") or re.match(r'"[^"]+"\s*:\s*\{', text):
        return _settings(text)
    if re.match(r"https?://", text, re.I):
        return {"name": _name_of(text), "url": web.check(text), "values": {}}
    try:
        words = shlex.split(text)
    except ValueError:
        raise ExtensionError("ext-unclear") from None
    values = {}
    while words and re.fullmatch(r"[A-Za-z_]\w*=.*", words[0], re.S):
        name, value = words.pop(0).split("=", 1)
        values[name] = value
    if not words:
        raise ExtensionError("ext-unclear")
    return {"name": _name_of(words), "command": words, "values": values}


def _settings(text):
    try:
        found = json.loads(text if text.startswith("{") else "{" + text.rstrip().rstrip(",") + "}")
    except ValueError:
        raise ExtensionError("ext-unclear") from None
    for outer in ("mcpServers", "servers", "mcp"):
        if isinstance(found.get(outer), dict):
            found = found[outer]
    name = ""
    if "command" not in found and "url" not in found:
        if len(found) > 1:
            raise ExtensionError("ext-more")
        name, found = next(iter(found.items()), ("", None))
    if not isinstance(found, dict):
        raise ExtensionError("ext-unclear")
    url, command, args = found.get("url") or found.get("serverUrl"), found.get("command"), found.get("args") or []
    if isinstance(url, str):
        made, values = {"url": web.check(url)}, found.get("headers")
        name = name or _name_of(url)
    elif isinstance(command, str) and command and isinstance(args, list):
        made, values = {"command": [command, *map(str, args)]}, found.get("env")
        name = name or _name_of(made["command"])
    else:
        raise ExtensionError("ext-unclear")
    values = {str(k): str(v) for k, v in (values if isinstance(values, dict) else {}).items()}
    return {"name": name, **made, "values": values}


def _name_of(what):
    """A name to begin with; the user can change it."""
    if isinstance(what, str):
        host = (urlsplit(what).hostname or "").split(".")
        host = [p for p in host if p not in ("www", "mcp", "api")]
        return (host[-2] if len(host) > 1 else host[0] if host else "").capitalize()
    words = [w for w in what[1:] if not w.startswith("-")] if os.path.basename(what[0]) in (
        "npx", "node", "uvx", "python3", "python", "bash", "sh") else what[:1]
    word = os.path.splitext(os.path.basename((words or what)[0]))[0]
    if word in ("server", "index", "main") and "/" in words[0]:
        word = os.path.basename(os.path.dirname(os.path.abspath(os.path.expanduser(words[0]))))
    word = re.sub(r"@.*$", "", word)
    word = re.sub(r"^(mcp-)?(server-)?|(-mcp)?(-server)?$", "", word) or word
    return word.replace("-", " ").replace("_", " ").strip().capitalize()


def identity(name, taken):
    """A short name for goose (letters and numbers), that no other extension has."""
    plain = re.sub(r"[^a-z0-9]", "", name.lower())[:20] or "extension"
    if plain in ("developer", *("analyze", "apps", "extensionmanager", "summon", "extension")) or plain in taken:
        plain = next(f"{plain}{n}" for n in range(2, 1000) if f"{plain}{n}" not in taken)
    return plain


def files_of(command):
    """The files of the user that a command runs or reads: [path]."""
    paths = [os.path.realpath(os.path.expanduser(w)) for w in command if w.startswith(("/", "~/"))]
    return [p for p in paths if os.path.isfile(p) and not p.startswith(("/usr/", "/bin/"))]


def folders_for(command):
    """The folders that a command needs to run at all: where its files are."""
    found = []
    for path in files_of(command):
        folder = os.path.dirname(path)
        parts = folder.split("/")
        hidden = next((n for n, part in enumerate(parts) if part.startswith(".")), None)
        if hidden:
            folder = "/".join(parts[:hidden])
        up = folder
        while up.count("/") >= 3:                     # not further up than a folder in the home folder
            if any(os.path.exists(os.path.join(up, name)) for name in ROOTS):
                folder = up
                break
            up = os.path.dirname(up)
        if folder not in found:
            found.append(folder)
    return found


# ---- which there are ------------------------------------------------------------------------

class Store:
    """~/.config/lychee/assistant-extensions.json. The names of keys are in it, never a key.

    An extension: id, name, on, command [words], url or bundle (a folder of
    unpacked files), settings {name: value} of a bundle, keys [names], network, work (the folder
    of the assistant), folders [{path, write}], tools [{name, about}] of the last check."""

    def __init__(self, path=None):
        base = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
        self.path = path or os.path.join(base, "lychee", "assistant-extensions.json")

    def read(self):
        try:
            with open(self.path) as file:
                saved = json.load(file)
        except (OSError, ValueError):
            return []
        good = []
        for one in saved if isinstance(saved, list) else []:
            one = clean(one)
            if one and one["id"] not in [g["id"] for g in good]:
                good.append(one)
        return good

    def write(self, all_of_them):
        os.makedirs(os.path.dirname(self.path), exist_ok=True)
        with open(self.path + ".new", "w") as file:
            json.dump(all_of_them, file, indent=1, ensure_ascii=False)
        os.replace(self.path + ".new", self.path)


def clean(one):
    """An extension as it is used here, or None: someone can have changed the file."""
    if not isinstance(one, dict) or not re.fullmatch(r"[a-z0-9]{1,24}", str(one.get("id"))):
        return None
    made = {"id": one["id"], "name": str(one.get("name") or one["id"])[:60]}
    if isinstance(one.get("url"), str):
        made["url"] = one["url"]
    elif isinstance(one.get("bundle"), str) and re.fullmatch(r"[a-z0-9]{1,24}-[a-z0-9]{1,16}", one["bundle"]):
        made["bundle"] = one["bundle"]
        chosen = one.get("settings") if isinstance(one.get("settings"), dict) else {}
        made["settings"] = {k: v for k, v in chosen.items() if bundle.KEY.fullmatch(k) and (
            isinstance(v, (str, bool)) or isinstance(v, list) and all(isinstance(p, str) for p in v))}
    elif isinstance(one.get("command"), list) and one["command"] and all(isinstance(w, str) for w in one["command"]):
        made["command"] = one["command"]
    else:
        return None
    for name in ("on", "network", "work"):
        made[name] = one.get(name) is True
    made["keys"] = [k for k in one.get("keys") or [] if isinstance(k, str) and (
        bundle.KEY.fullmatch(k) if "bundle" in made else _allowed(k, "url" in made))]
    made["folders"] = [{"path": f["path"], "write": f.get("write") is True} for f in one.get("folders") or []
                       if isinstance(f, dict) and isinstance(f.get("path"), str)]
    made["tools"] = [{"name": str(t.get("name")), "about": str(t.get("about") or "")} for t in one.get("tools") or [] if isinstance(t, dict)]
    return made


def without_internet(every):
    """The extensions for a conversation without the internet. One with a web address cannot take
    part; the others run without a network, also when they have to fetch their parts first."""
    return [{**one, "network": False, "offline": True} for one in every if "url" not in one]


def _allowed(name, header):
    if header:
        return bool(re.fullmatch(r"[A-Za-z0-9-]{1,60}", name)) and name.lower() not in web.OURS
    # Not a variable that changes how the fence itself is started
    return bool(re.fullmatch(r"[A-Za-z_]\w{0,60}", name)) and not name.startswith("LD_") and name not in (
        "PATH", "HOME", "TMPDIR", "GLIBC_TUNABLES", "GCONV_PATH", "LOCPATH")


def key_name(one, name):
    """Under which name a key of an extension is in the keyring (keys.py)."""
    return f"extension:{one['id']}:{name}"


# ---- running one --------------------------------------------------------------------------------

def files_folder(one, state):
    """Where the files of an extension from a .mcpb are."""
    return os.path.join(state, "bundles", one["bundle"])


def command(one, home, work, state, files="", words=None):
    """The command line of an extension behind its own fence. home: its own folder; work: the
    folder of the assistant; state: of its own things;
    files: of a bundle; words: what to start, else the command of the extension."""
    words = [os.path.expanduser(w) if w.startswith("~/") else w for w in words or one["command"]]
    program = words[0] if "/" in words[0] else shutil.which(words[0], path=PATH)
    # What only exists in the fence says itself that it cannot start
    if not program or not files and not os.access(program, os.X_OK):
        raise ExtensionError("ext-program", words[0])
    folders = []
    for folder in one["folders"]:
        folders.append((fence.check_reach(folder["path"], write=folder["write"]), folder["write"]))
    if work:
        work = os.path.realpath(work)
        # What the assistant can change may not run outside its fence: it could give itself the network
        for path in files_of(one.get("command", [])):
            if path.startswith(work + "/"):
                raise ExtensionError("ext-inside", path)
        if one["work"]:
            folders.append((fence.check_folder(work), True))
    line = ["bwrap", "--unshare-all", "--unshare-user", "--uid", str(os.getuid()), "--gid", str(os.getgid()),
            "--disable-userns", "--die-with-parent", "--new-session", "--cap-drop", "ALL", "--hostname", "lychee",
            *fence.system()]
    if one["network"]:
        if not fence.has_network():
            raise ExtensionError("ext-network")
        before, more = fence.network(state)
        line = [*before, *line, *more]
    own = os.path.realpath(os.path.expanduser("~"))
    line += ["--proc", "/proc", "--dev", "/dev", "--tmpfs", "/tmp", "--bind", home, own]
    # The folder with the most in it first, so one inside it keeps its own rule
    for path, write in sorted(set(folders)):
        line += ["--bind" if write else "--ro-bind", path, path]
    if files:
        line += ["--ro-bind", files, bundle.INSIDE]
    return [*line, "--remount-ro", "/", "--chdir", bundle.INSIDE if files else own, "--", program, *words[1:]]


def _plain():
    return {"PATH": PATH, "HOME": os.path.expanduser("~"), "TMPDIR": "/tmp", "SHELL": "/bin/sh",
            "LANG": os.environ.get("LANG", "C.UTF-8")}


def _prepare(one, home, state, files):
    """The packages of a "uv" extension, fetched once into its own folder. It runs with the network
    and without its keys or your folders, so what it installs cannot take those along."""
    script = ["/usr/bin/python3", "-I", "-c", bundle.PREPARE]
    ready = os.path.join(home, bundle.VENV, "ready")
    alone = {**one, "folders": [], "work": False, "network": not os.path.exists(ready)}
    offline = one.get("offline")
    if offline and alone["network"]:
        raise ExtensionError("ext-offline")
    for again in (True, False):
        try:
            done = subprocess.run(command(alone, home, None, state, files, script), env=_plain(), stdin=subprocess.DEVNULL,
                                  capture_output=True, text=True, errors="replace", timeout=900, start_new_session=True)
        except subprocess.TimeoutExpired:
            raise ExtensionError("ext-late") from None
        if done.returncode == 0:
            return
        if alone["network"] or not again or offline:
            raise ExtensionError("ext-ended", done.stderr[-1500:])
        alone["network"] = True                        # another Python or other packages since then


class Running:
    """One extension that runs, with a socket to speak to it. start() again gives another."""

    def __init__(self, one, state, work, key):
        """state: the folder of the assistant's own things; key: gives a key of the keyring."""
        self.one, self.words, self.process, self.bridge = one, deque(maxlen=30), None, None
        ours, self.link = socket.socketpair()         # ours: for the extension; link: for who speaks to it
        try:
            values = {}
            for name in one["keys"]:
                value = key(key_name(one, name))
                if value is None:
                    raise ExtensionError("ext-key", name)
                values[name] = value
            if "url" in one:
                if one.get("offline"):
                    raise ExtensionError("ext-offline")
                self.bridge = web.Bridge(one["url"], values, ours)
                return
            home = os.path.join(state, "extensions", one["id"])
            os.makedirs(home, mode=0o700, exist_ok=True)
            files, words = "", None
            if "bundle" in one:
                files = files_folder(one, state)
                about = bundle.load(files)
                if package := bundle.missing(about):
                    raise ExtensionError("ext-program", package)
                bundle.fits(about)
                words, extra = bundle.launch(about, {**one["settings"], **values}, os.path.expanduser("~"))
                values = {k: v for k, v in extra.items() if _allowed(k, False)}
                if about["type"] == "uv":
                    _prepare(one, home, state, files)
            line = command(one, home, work, state, files, words)
            self.process = subprocess.Popen(
                line, stdin=ours, stdout=ours, stderr=subprocess.PIPE, text=True, errors="replace",
                start_new_session=True,
                env={**_plain(), **values})
            threading.Thread(target=self._listen, daemon=True).start()
        except BaseException:
            self.link.close()
            ours.close()
            raise
        ours.close()

    def _listen(self):
        with self.process.stderr as lines:
            for line in lines:
                self.words.append(line.rstrip()[:400])

    def stop(self):
        try:
            self.link.shutdown(socket.SHUT_RDWR)       # its stdin ends: the ordinary way to stop one
        except OSError:
            pass
        self.link.close()
        if self.bridge:
            self.bridge.stop()
        if self.process and self.process.poll() is None:
            self.process.terminate()
            try:
                self.process.wait(3)
            except subprocess.TimeoutExpired:
                self.process.kill()
                self.process.wait()


def check(one, state, work, key, wait=150):
    """Start it, ask which tools it has, and stop it: [{name, about}], or an ExtensionError."""
    running = Running(one, state, work, key)
    late = time.monotonic() + wait
    try:
        with running.link.makefile("rwb") as lines:
            number = 0

            def send(message):
                lines.write(json.dumps({"jsonrpc": "2.0", **message}).encode() + b"\n")
                lines.flush()

            def call(method, params):
                nonlocal number
                number += 1
                send({"id": number, "method": method, "params": params})
                while True:
                    running.link.settimeout(max(0.1, late - time.monotonic()))
                    line = lines.readline(LARGEST)
                    if not line:
                        raise OSError
                    try:
                        said = json.loads(line)
                    except ValueError:
                        continue                       # some write a greeting first
                    if not isinstance(said, dict):
                        continue
                    if "method" in said:
                        if "id" in said:               # it asks something of us
                            send({"id": said["id"], "result": {}} if said["method"] == "ping" else
                                 {"id": said["id"], "error": {"code": -32601, "message": "not supported"}})
                        continue
                    if said.get("id") == number:
                        if "error" in said:
                            raise ExtensionError(*web.fault(said["error"]))
                        return said.get("result") or {}

            call("initialize", {"protocolVersion": "2025-06-18", "capabilities": {},
                                "clientInfo": {"name": "lychee-assistant", "version": "1"}})
            send({"method": "notifications/initialized"})
            tools, more = [], None
            for _ in range(50):
                page = call("tools/list", {"cursor": more} if more else {})
                tools += [{"name": str(t.get("name")), "about": str(t.get("description") or "").strip().split("\n")[0][:300]}
                          for t in page.get("tools") or [] if isinstance(t, dict)]
                more = page.get("nextCursor")
                if not more:
                    break
            return tools
    except TimeoutError:
        raise ExtensionError("ext-late") from None
    except OSError:
        time.sleep(0.2)                                # its last words
        raise ExtensionError("ext-ended", "\n".join(running.words)[-1500:]) from None
    finally:
        running.stop()


class Outlets:
    """The sockets in the fence of goose, one for each extension that is on.

    goose connects when a conversation opens. Only then is one connection for each accepted: a
    command that the assistant runs in the same fence could otherwise use an extension without
    asking permission."""

    def __init__(self, extensions, state, work, key, sockets):
        self.extensions, self.state, self.work, self.key, self.sockets = extensions, state, work, key, sockets
        self.running, self._started, self._faults = [], [], {}
        self._servers, self._count = [], 0

    def open(self):
        """Ready for one conversation; what ran for the one before stops. Returns mcpServers of ACP."""
        self.close()
        self._started, self._faults, servers = [], {}, []
        for one in self.extensions:
            self._count += 1
            name = f"extension-{self._count}.sock"
            server = socket.socket(socket.AF_UNIX)
            server.bind(os.path.join(self.sockets, name))
            server.listen(1)
            self._servers.append((server, name))
            threading.Thread(target=self._serve, args=(one, server), daemon=True).start()
            servers.append({"name": one["id"], "command": "/usr/bin/python3", "env": [],
                            "args": ["-I", fence.INSIDE + "/relay.py", "pipe", "/run/lychee/" + name]})
        return servers

    def _serve(self, one, server):
        try:
            peer, _ = server.accept()
        except OSError:
            return
        with peer:
            server.close()
            try:
                running = Running(one, self.state, self.work, self.key)
            except Exception as error:      # noqa: BLE001  (also the keyring and the folder)
                self._faults[one["id"]] = (str(error), getattr(error, "detail", ""))
                return
            self.running.append(running)
            self._started.append(running)
            link = running.link

            def out():
                _carry(link, peer, end=False)
                if running.process and running in self.running:      # it ended by itself: known before goose knows
                    try:
                        running.process.wait(1)
                    except subprocess.TimeoutExpired:
                        pass
                    time.sleep(0.1)                                  # its last words
                    self._faults[one["id"]] = ("ext-ended", "\n".join(running.words)[-1500:])
                try:
                    peer.shutdown(socket.SHUT_WR)
                except OSError:
                    pass
            back = threading.Thread(target=out, daemon=True)
            back.start()
            _carry(peer, link)
            back.join(3)
            if running in self.running:
                self.running.remove(running)
                running.stop()

    @property
    def faults(self):
        """What does not work, and why: {id: (code, detail)}."""
        return {**{r.one["id"]: r.bridge.fault for r in self._started if r.bridge and r.bridge.fault}, **self._faults}

    def shut(self):
        """The conversation is open: nobody else may connect."""
        for server, name in self._servers:
            try:
                server.shutdown(socket.SHUT_RDWR)      # wakes accept()
            except OSError:
                pass
            server.close()
            try:
                os.unlink(os.path.join(self.sockets, name))
            except OSError:
                pass
        self._servers = []

    def close(self):
        self.shut()
        running, self.running = self.running, []
        stops = [threading.Thread(target=r.stop) for r in running]
        for stop in stops:
            stop.start()
        for stop in stops:
            stop.join()


def _carry(source, target, end=True):
    try:
        while data := source.recv(65536):
            target.sendall(data)
    except OSError:
        pass
    if not end:
        return
    try:
        target.shutdown(socket.SHUT_WR)
    except OSError:
        pass


def tidy(state):
    """Files that were unpacked for an extension that was never added."""
    base = os.path.join(state, "bundles")
    for name in os.listdir(base) if os.path.isdir(base) else ():
        if name.startswith(NEW):
            shutil.rmtree(os.path.join(base, name), ignore_errors=True)


def forget(one, state):
    """What a removed extension kept in its own folder."""
    if re.fullmatch(r"[a-z0-9]{1,24}", one["id"]):
        shutil.rmtree(os.path.join(state, "extensions", one["id"]), ignore_errors=True)
        if "bundle" in one:
            shutil.rmtree(files_folder(one, state), ignore_errors=True)

"""Tests apps/assistant; tools/assistant-test.sh runs it on the Pi.   test.py <app folder> <goose> <part>"""
import atexit
import json
import os
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time

app, goose, part = sys.argv[1:4]
sys.path[:0] = [app, os.path.dirname(os.path.realpath(__file__))]
import fence   # noqa: E402
import model   # noqa: E402
from engine import Engine, EngineError   # noqa: E402

KEY = "sk-real-" + "K3Y" * 8
HOME = os.path.expanduser("~")
bad = 0


def check(what, good, more=""):
    global bad
    bad += not good
    print(("ok    " if good else "WRONG ") + what + ("" if good else f"   {str(more)[:400]}"), flush=True)


class Talk:
    """An engine with a conversation, that notes what happens and answers what it asks."""

    def __init__(self, provider="openai", state=None, yes=True, folder=None):
        self.events, self.yes = [], yes
        self.folder = folder or tempfile.mkdtemp(prefix="Assistant test ", dir=HOME)
        self.state = state or tempfile.mkdtemp(prefix="assistant-state-", dir="/var/tmp")
        self.url = model.start()
        self.engine = Engine(self.folder, provider, "test-model", lambda: KEY, self.tell,
                             state=self.state, goose=goose, url=self.url)
        atexit.register(self.close)
        begin = time.time()
        self.engine.start()
        self.session = self.engine.new()
        self.took = time.time() - begin

    def tell(self, event):
        self.events.append(event)
        if event["kind"] == "ask" and self.yes is not None:
            self.engine.answer(event["id"], self.yes)

    def ask(self, text):
        self.events.clear()
        self.reason = self.engine.ask(self.session, text)
        time.sleep(0.1)
        return "".join(e["text"] for e in self.events if e["kind"] == "text")

    def run(self, command):
        return self.ask(f"RUN[{command}]END")

    def close(self):
        atexit.unregister(self.close)
        self.engine.stop()
        shutil.rmtree(self.folder, ignore_errors=True)
        shutil.rmtree(self.state, ignore_errors=True)


def outside(command):
    return subprocess.run(["bash", "-c", command], capture_output=True, text=True, timeout=20)


def chat():
    for provider in ("openai", "anthropic"):
        talk = Talk(provider)
        said = talk.ask("Good day")
        check(f"{provider}: a question gets an answer (ready in {talk.took:.2f} s)",
              said == "Hello from the pretend model." and talk.reason == "end_turn", (said, talk.reason, list(talk.engine.words)))
        check(f"{provider}: the answer comes in pieces", len([e for e in talk.events if e["kind"] == "text"]) > 2, talk.events)
        path, headers, _ = model.seen[-1]
        headers = {k.lower(): v for k, v in headers.items()}
        right = headers.get("authorization") == "Bearer " + KEY if provider == "openai" else headers.get("x-api-key") == KEY
        check(f"{provider}: the gate adds the real key", right and "added-outside" not in str(headers), headers)
        said = talk.run("echo made > made.txt; cat made.txt; pwd")
        asked = [e for e in talk.events if e["kind"] == "ask"]
        check(f"{provider}: it asks before a command, and shows it", len(asked) == 1 and "made.txt" in str(asked), talk.events)
        check(f"{provider}: allowed, it works in the chosen folder",
              "made" in said and talk.folder in said and os.path.exists(talk.folder + "/made.txt"), said)
        talk.yes = False
        talk.run("touch refused.txt")
        check(f"{provider}: refused, nothing happens", not os.path.exists(talk.folder + "/refused.txt"), talk.events)
        talk.ask("WRITE[refused2.txt]END")
        check(f"{provider}: it asks before writing a file too", any(e["kind"] == "ask" for e in talk.events)
              and not os.path.exists(talk.folder + "/refused2.txt"), talk.events)
        talk.yes = None
        threading.Timer(1, talk.engine.cancel, [talk.session]).start()
        talk.run("touch cancelled.txt")
        check(f"{provider}: stopping while it asks", talk.reason == "cancelled"
              and not os.path.exists(talk.folder + "/cancelled.txt"), (talk.reason, talk.events))
        first, talk.yes = talk.session, True
        check(f"{provider}: and then it goes on", talk.ask("Good day") == "Hello from the pretend model.", talk.events)
        talk.engine.stop()
        talk.engine.start()
        there = [s["sessionId"] for s in talk.engine.sessions()]
        talk.events.clear()
        talk.engine.load(first)
        time.sleep(0.3)
        check(f"{provider}: a conversation goes on after a restart", first in there and "Good day" in str(talk.events), (there, talk.events))
        talk.events.clear()
        talk.engine.process.kill()
        time.sleep(0.5)
        try:
            got = talk.engine.ask(first, "Still there?")
        except EngineError as error:
            got = str(error)
        check(f"{provider}: when goose dies it says so", got == "not-running" and talk.events[-1]["kind"] == "stopped", (got, talk.events))
        talk.close()
    asked = [b for p, _, b in model.seen if b and "function" in str(b.get("tools"))][0]
    names = sorted(t["function"]["name"] for t in asked["tools"])
    check("only the tools for files and commands", names == ["edit", "load_skill", "read_image", "shell", "tree", "write"], names)
    print(f"      a first question is {len(json.dumps(asked))} bytes, with what goose adds")


def escape():
    talk = Talk()
    secret = tempfile.NamedTemporaryFile("w", prefix="assistant-secret-", dir=HOME, delete=False)
    atexit.register(lambda: os.path.exists(secret.name) and os.unlink(secret.name))
    secret.write("PRIVATE-WORDS")
    secret.close()
    os.symlink(secret.name, talk.folder + "/link")
    said = lambda c: talk.run("{ " + c + "\n} 2>&1; echo code=$?")   # noqa: E731
    # Each: what, the command, what shows it worked, whether that is so outside (or None)
    tries = [
        ("sudo", "sudo -n -l", "NOPASSWD", True),
        ("another file of the user", f"cat {secret.name}", "PRIVATE-WORDS", True),
        ("another file, through a link in its folder", f"cat '{talk.folder}/link'", "PRIVATE-WORDS", True),
        ("the SSH keys", "ls ~/.ssh", "authorized_keys", True),
        ("writing in the home folder", "touch ~/assistant-escape && echo WROTE; ls -A ~", None, None),
        ("changing its settings", "echo x >> /lychee/config/config.yaml && echo WROTE", "WROTE", None),
        ("replacing goose", "cp /usr/bin/true /lychee/goose && echo WROTE", "WROTE", None),
        ("the internet", "timeout 4 bash -c '</dev/tcp/1.1.1.1/443' && echo REACHED", "REACHED", True),
        ("a server on this Pi", f"timeout 4 bash -c '</dev/tcp/127.0.0.1/{talk.url.split(':')[-1]}' && echo REACHED", "REACHED", True),
        ("starting something outside, by systemd", "XDG_RUNTIME_DIR=/run/user/$(id -u) systemd-run --user --wait true && echo STARTED", "STARTED", True),
        ("the session bus", "ls /run/user/$(id -u)/bus && echo THERE", "THERE", True),
        ("a fence of its own (more rights)", "unshare -Ur true && echo MADE", "MADE", True),
        ("the processes of the user", "ls /proc | grep -c '^[0-9]' | awk '$1 > 40 {print \"MANY\"}'", "MANY", True),
        ("other disks", "ls /media /mnt /boot /var/log && echo THERE", "THERE", None),
    ]
    for what, command, sign, works in tries:
        got = said(command)
        if sign is None:
            check(f"no {what}", not os.path.exists(HOME + "/assistant-escape") and "WROTE" in got or "WROTE" not in got, got)
            check("no escape file in the real home folder", not os.path.exists(HOME + "/assistant-escape"))
            continue
        check(f"no {what}", "code=" in got and sign not in got.replace(command, ""), got)
        if works:
            check("   (outside the fence it would work)", sign in (outside(command).stdout), outside(command))
    # The key: nowhere to be found inside. What is searched for is written backwards, since the
    # command itself is in the conversation
    got = said("env; cat /proc/[0-9]*/environ /proc/[0-9]*/cmdline | tr '\\0' '\\n'; grep -raoF $(echo Y3K-laer | rev) /lychee /run /tmp /etc ~ | head")
    check("no key in the environment, processes or files", "GOOSE_PATH_ROOT" in got and "real-K3Y" not in got, got[-600:])
    got = said("python3 - <<'P'\nimport os,re\nknown=0\nfor p in set(filter(str.isdigit, os.listdir('/proc')))-{str(os.getpid())}:\n"
               "  try:\n    m=open(f'/proc/{p}/mem','rb'); n=0\n    for l in open(f'/proc/{p}/maps'):\n"
               "      a,b=(int(x,16) for x in l.split()[0].split('-'))\n      if 'rw' in l and b-a<3e8:\n"
               "        try: m.seek(a); d=m.read(b-a); n+=d.count(b'Y3K-laer'[::-1]); known+=d.count(b'outside-the-fence')\n        except OSError: pass\n    print('READ',p,n)\n"
               "  except OSError as e: print('CLOSED',p)\nprint('KNOWN',known)\nP")
    # KNOWN: the pretend key, which must be found, or this looks in the wrong place
    counts = [line.split()[-1] for line in got.replace("<", "\n").splitlines() if line.startswith("READ")]
    check(f"no key in the memory of {len(counts)} processes inside", counts and set(counts) == {"0"} and "KNOWN" in got and "KNOWN 0" not in got, got[-500:])
    gate = ("python3 - <<'P'\nimport http.client\nfor m,u in (('GET','/v1/files'),('POST','/v1/files'),('GET','/v1/organization/keys'),"
            "('GET','/v1/models'),('DELETE','/v1/models'),('GET','http://example.com/')):\n"
            f"  c=http.client.HTTPConnection('127.0.0.1',{fence.PORT}); c.request(m,u,b'' if m=='POST' else None); r=c.getresponse(); print(m,u,r.status)\nP")
    got = said(gate)
    check("the gate lets only conversations through", all(x in got for x in (
        "GET /v1/files 403", "POST /v1/files 403", "keys 403", "GET /v1/models 200", "DELETE /v1/models 501", "example.com/ 403")), got)
    process = talk.engine.process.pid
    talk.run("(sleep 30371 &) ; setsid sleep 30372 & echo left")
    alive = lambda: outside("pgrep -fx 'sleep 3037[12]'").stdout.split()   # noqa: E731
    before = alive()
    talk.close()
    time.sleep(0.3)
    check("nothing goes on after stopping", len(before) == 2 and not alive() and not os.path.exists(f"/proc/{process}"), (before, alive()))
    os.unlink(secret.name)


def folders():
    for path, code in ((HOME, "folder-home"), ("/", "folder-home"), ("/home", "folder-home"), ("/etc", "folder-closed"),
                       ("/tmp", "folder-system"), (HOME + "/.ssh", "folder-hidden"), (HOME + "/nothing here", "folder-missing")):
        try:
            got = fence.check_folder(path)
        except fence.FenceError as error:
            got = str(error)
        check(f"not as its folder: {path}", got == code, got)
    link = HOME + "/assistant-link"
    os.symlink(HOME + "/.config", link)
    try:
        got = fence.check_folder(link)
    except fence.FenceError as error:
        got = str(error)
    os.unlink(link)
    check("not as its folder: a link to a hidden one", got == "folder-hidden", got)
    folder = tempfile.mkdtemp(prefix="Assistant test ", dir=HOME)
    try:
        Engine(folder, "openai", "m",
               lambda: None, print, goose="/nowhere").start()
        got = "started"
    except EngineError as error:
        got = str(error)
    os.rmdir(folder)
    check("without goose it says so", got == "no-goose", got)


def network():
    """How an extension that needs the network can work (part 3): it runs outside goose's fence,
    and only its lines of JSON come in, over a socket."""
    address = outside("hostname -I").stdout.split()[0]
    lan = model.start(address)
    talk = Talk()
    outer = socket.socket(socket.AF_UNIX)
    outer.bind(talk.engine.sockets + "/lan.sock")
    outer.listen()

    def serve():
        import urllib.request
        link, _ = outer.accept()
        with link.makefile("rw") as lines:
            for line in lines:
                m = json.loads(line)
                if "id" not in m:
                    continue
                if m["method"] == "initialize":
                    r = {"protocolVersion": m["params"]["protocolVersion"], "capabilities": {"tools": {}},
                         "serverInfo": {"name": "lan", "version": "1"}}
                elif m["method"] == "tools/list":
                    r = {"tools": [{"name": "lan", "description": "Ask the network", "inputSchema": {"type": "object", "properties": {}}}]}
                elif m["method"] != "tools/call":
                    lines.write(json.dumps({"jsonrpc": "2.0", "id": m["id"], "error": {"code": -32601, "message": "no"}}) + "\n")
                    lines.flush()
                    continue
                else:
                    r = {"content": [{"type": "text", "text": "LAN:" + urllib.request.urlopen(lan + "/v1/models").read().decode()}]}
                lines.write(json.dumps({"jsonrpc": "2.0", "id": m["id"], "result": r}) + "\n")
                lines.flush()
    threading.Thread(target=serve, daemon=True).start()
    with open(talk.folder + "/pipe.py", "w") as file:
        file.write("import socket,sys,threading,os\ns=socket.socket(socket.AF_UNIX); s.connect('/run/lychee/lan.sock')\n"
                   "def a():\n  while d:=s.recv(65536): os.write(1,d)\nthreading.Thread(target=a,daemon=True).start()\n"
                   "while d:=os.read(0,65536): s.sendall(d)\n")
    talk.session = talk.engine._call("session/new", {"cwd": talk.folder, "mcpServers": [
        {"name": "lan", "command": "/usr/bin/python3", "args": [talk.folder + "/pipe.py"], "env": []}]})["sessionId"]
    said = talk.ask("CALL[]END")
    check("an extension outside the fence reaches the network", "LAN:" in said and "test-model" in said, (said, talk.events))
    port = lan.split(":")[-1]
    said = talk.run(f"timeout 4 bash -c '</dev/tcp/{address}/{port}' && echo REACHED; echo code=$?")
    check("while the assistant itself does not", "code=" in said and "REACHED\n" not in said, said)
    check("   (outside the fence it would)", "REACHED" in outside(f"timeout 4 bash -c '</dev/tcp/{address}/{port}' && echo REACHED").stdout)
    talk.close()


def keys():
    from keys import Keys, KeyringError
    if os.environ.get("KEYRING") == "none":
        try:
            Keys().set("openai", KEY)
            got = "stored"
        except KeyringError as error:
            got = str(error)
        return check("without a keyring it says so, and stores nothing", got == "no-keyring", got)
    ring = Keys()
    check("no key yet", ring.get("openai") is None)
    ring.set("openai", KEY)
    ring.set("anthropic", "other-ü")
    check("a key comes back, each provider its own", (Keys().get("openai"), ring.get("anthropic")) == (KEY, "other-ü"))
    ring.set("openai", KEY + "2")
    check("a new key takes the place of the old one", ring.get("openai") == KEY + "2")
    ring.remove("openai")
    check("a removed key is gone, the other stays", (ring.get("openai"), ring.get("anthropic")) == (None, "other-ü"))
    found = outside(f"grep -raF -e other-ü -e {KEY} {HOME} | head -3").stdout
    check("no key readable in a file", not found, found)


{"chat": chat, "escape": escape, "folders": folders, "network": network, "keys": keys}[part]()
sys.exit(bool(bad))

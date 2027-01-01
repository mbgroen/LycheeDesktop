"""Copies and pastes in the fields of one app, with the pretend mouse and keyboard of hands.py; run by tools/copy-paste-test.sh.

    python3 app.py <lychee folder> <folder for the pictures> settings|music|market|backup|drives|photos|assistant|setup|greeter

The app is real and its window fills the (pretend) screen. What other programs copy comes from wl-copy, and
wl-paste says what the app copied. The app closes itself when the checks are done."""
import importlib
import os
import subprocess
import sys
import tempfile
import time
import traceback
from pathlib import Path

code, out, name = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
here = Path(__file__).resolve().parent
sys.path[:0] = [str(here), str(here.parent / "desktop-icons"), str(code / "apps" / name), str(code / "apps/common")]
os.environ["LYCHEE_GREETER_PEOPLE"] = "Anna"
if name in ("assistant", "drives"):                       # with the pretend engine and disks of their own tests
    sys.path.insert(0, str(here.parent / {"assistant": "assistant", "drives": "drives-pages"}[name]))
    sys.argv = ["pretend.py", str(code), *{"assistant": ["chat"], "drives": ["/dev/sdb", "format"]}[name]]
    import pretend   # noqa: E402
sys.argv = [str(code / "apps" / name / (name + ".py")), *{"setup": ["--demo"], "greeter": ["--demo"], "backup": ["--system"]}.get(name, [])]
import lychee_app                                         # noqa: E402
import hands                                              # noqa: E402
import mouse                                              # noqa: E402
from importlib.util import module_from_spec, spec_from_file_location   # noqa: E402

spec = spec_from_file_location("login_keys", here.parent / "login" / "keys.py")     # Pit Crew has a keys.py too
login_keys = module_from_spec(spec)
spec.loader.exec_module(login_keys)
asker = login_keys.asker

failed = 0
FIND = """const all = []; const walk = i => { if (!i.visible) return; all.push(i); for (const c of i.children) walk(c); }; walk(contentItem);
const fields = all.filter(i => i.selectedText !== undefined && i.cut !== undefined && i.width > 0);
const field = fields.find(f => %s); const rows = all.filter(i => i.objectName.startsWith("edit-"));
const center = i => { const p = i.mapToItem(contentItem, i.width / 2, i.height / 2); return [p.x, p.y]; };"""


def check(what, got, wanted=True):
    global failed
    ok = got == wanted
    failed += not ok
    print(("ok   " if ok else "FAIL ") + f"{name}: {what}" + ("" if ok else f": {got!r}, not {wanted!r}"), flush=True)
    return ok


class Field:
    def __init__(self, app, win, ask, test="true"):
        self.app, self.win, self.test, self.question = app, win, test, ask

    def pump(self, seconds=0.25):
        end = time.monotonic() + seconds
        while time.monotonic() < end:
            self.app.processEvents()
            time.sleep(0.004)

    def ask(self, js):
        return self.question("(() => { " + FIND % self.test + " return " + js + " })()")

    def text(self):
        return self.ask("field.text")

    def run(self, *command, given=None):
        """Another program, while the app goes on."""
        p = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE if command[0] == "wl-paste" else subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        p.stdin.write((given or "").encode())
        p.stdin.close()
        end = time.monotonic() + 4
        while p.poll() is None and time.monotonic() < end:
            self.pump(0.02)
        if p.poll() is None:
            p.kill()
        return p.stdout.read().decode() if p.stdout else ""

    def copied(self):
        return self.run("wl-paste", "--no-newline")

    def elsewhere(self, text):
        self.run("wl-copy", "--type", "text/plain", given=text)
        self.pump(0.3)

    def right(self):
        self.hand.click(*self.ask("center(field)"), button=hands.RIGHT_BUTTON)
        self.pump(0.15)
        return self.ask("rows.map(r => r.objectName.slice(5))")

    def choose(self, action):
        """With the mouse, in the menu that is open."""
        at = self.ask(f'(r => r ? center(r) : null)(rows.find(r => r.objectName === "edit-{action}"))')
        if at:
            self.hand.click(*at)
        self.pump(0.15)

    def can(self):
        return self.ask("rows.filter(r => r.modelData.can).map(r => r.objectName.slice(5))")


def try_field(f, what, secret=False, sample="From afar"):
    """Everything in one field that can be changed."""
    def good(say, got, wanted=True):
        """got: a question is asked again until the answer is right, for two seconds: a busy computer is slower."""
        end = time.monotonic() + 2
        while callable(got) and got() != wanted and time.monotonic() < end:
            f.pump(0.1)
        return check(f"{what}: {say}", got() if callable(got) else got, wanted)
    f.elsewhere(sample)
    f.hand.click(*f.ask("center(field)"))
    f.hand.key("ctrl+a")
    f.hand.key("delete")
    good("a right-click opens the menu", f.right(), ["cut", "copy", "paste", "all"])
    good("and only Paste is possible in an empty field", f.can, ["paste"])
    f.win.grabWindow().save(str(out / f"copy-paste-{name}.png"))
    f.choose("paste")
    good("Paste", f.text, sample)
    good("the field keeps the keyboard", lambda: f.ask("field.activeFocus"))
    good("the menu is gone", lambda: f.ask("rows.length"), 0)
    f.hand.key("ctrl+a")
    f.hand.key("delete")
    f.hand.key("ctrl+v")
    good("Ctrl+V", f.text, sample)
    f.elsewhere("x")
    f.right()
    f.choose("all")
    good("Select all", lambda: f.ask("field.selectionEnd - field.selectionStart"), len(sample))
    f.right()
    if secret:
        good("a password cannot be copied or cut", f.can, ["paste", "all"])
        f.hand.key("esc")
        good("Escape closes the menu only", lambda: f.ask("[rows.length, field.text]"), [0, sample])
        f.hand.key("ctrl+c")
        f.hand.key("ctrl+x")
        good("nor with the keys", lambda: [f.copied(), f.text()], ["x", sample])
    else:
        f.choose("copy")
        good("Copy", f.copied, sample)
        f.elsewhere("x")
        f.hand.key("ctrl+a")
        f.hand.key("ctrl+c")
        good("Ctrl+C", f.copied, sample)
        f.elsewhere("x")
        f.right()
        f.choose("cut")
        good("Cut", lambda: [f.copied(), f.text()], [sample, ""])
        f.hand.key("ctrl+v")
        f.hand.key("ctrl+a")
        f.hand.key("ctrl+x")
        good("Ctrl+X", lambda: [f.copied(), f.text()], [sample, ""])
    f.hand.key("ctrl+a")
    f.hand.key("delete")
    f.elsewhere(sample)
    f.hand.key("shift+f10")
    good("Shift+F10 opens it, at the first that is possible", lambda: f.ask("rows.filter(r => r.reached).map(r => r.objectName)"), ["edit-paste"])
    f.hand.key("enter")
    good("and Enter does it", f.text, sample)
    if f.ask("field.echoMode !== undefined"):
        f.elsewhere("\n" + sample + "\n")
        f.hand.key("ctrl+a")
        f.hand.key("ctrl+v")
        good("the line breaks around a copied line stay out", f.text, sample)
    f.hand.key("ctrl+a")
    f.hand.key("delete")


def walk(app, engine):
    win = engine.rootObjects()[0]
    ask = asker(engine, win)
    first = Field(app, win, ask)
    win.showFullScreen()
    first.pump(1)
    # Their waiting is ours: the app goes on
    clock = type("Clock", (), {"sleep": staticmethod(first.pump), "monotonic": staticmethod(time.monotonic)})
    hands.time = mouse.time = clock
    Field.hand = hands.Hands()

    def one(what, test="true", **more):
        f = Field(app, win, ask, test)
        if check(f"{what}: is there", f.ask("field !== undefined")):
            try_field(f, what, **more)

    if name == "settings":
        one("the search field")
        ask('(() => { page = "network" })()')
        first.pump(1.5)
        ask("(() => { " + FIND % "true" + ' const t = all.find(i => i.placeholderText === "proxy.example.com:8080"); for (let i = t; i; i = i.parent) if (i.contentY !== undefined && i.contentHeight > i.height) { i.contentY = Math.max(0, t.mapToItem(i.contentItem, 0, 0).y - 200); break; } })()')
        first.pump(0.5)
        one("a field on a page", 'f.placeholderText === "proxy.example.com:8080"')
    elif name == "music":
        ask('(() => { page = "radio" })()')
        first.pump(0.5)
        one("the search field")
    elif name == "assistant":
        crew = engine._context["crew"]
        first.pump(1.5)
        one("the question", 'f.objectName === "field"', sample="Two lines\nof a question")
        crew.open("0")
        first.pump(2)
        f = Field(app, win, ask, "f.readOnly")
        f.hand.click(*f.ask("center(field)"))
        check("an answer has Copy and Select all only", f.right(), ["copy", "all"])
        f.choose("all")
        f.right()
        f.choose("copy")
        check("an answer can be copied", f.copied(), f.ask("field.getText(0, field.length)"))
        pretend.show = "key"
        win.setProperty("chosen", "setup")
        crew._has = {}
        crew.changed.emit()
        first.pump(1)
        one("the key", secret=True)
        ask("(() => { " + FIND % "true" + " fields[0].seen = true })()")
        one("the key, seen with the eye", secret=True)
    elif name == "backup":
        ask("(() => { " + FIND % "true" + ' const p = all.find(i => i.confirm !== undefined && i.use !== undefined); p.target = system.targets[0].value; p.confirm = true })()')
        first.pump(0.6)
        one("the password", secret=True)
    elif name == "drives":
        from PySide6.QtCore import QObject
        win.setProperty("device", "/dev/sdb")
        first.pump(1.5)
        win.findChild(QObject, "page").setProperty("formatting", True)
        first.pump(1)
        one("the name", 'f.echoMode === TextInput.Normal')
    elif name == "setup":
        for _ in range(12):
            if first.ask("fields.length > 0"):
                break
            ask("(() => { step = step + 1 })()")
            first.pump(1)
        one("the first field")
    elif name == "greeter":
        one("the password", secret=True)
    else:
        one("the search field")


def run_app(app, engine):
    try:
        walk(app, engine)
    except Exception:
        traceback.print_exc()
        print(f"FAIL {name}: stopped halfway", flush=True)
    sys.stdout.flush()
    os._exit(bool(failed))


lychee_app.run_app = run_app
if name == "backup":
    import disks   # noqa: E402
    GB = 1024 ** 3

    def disk(n, tran, model, mount):
        return {"name": n, "path": "/dev/" + n, "type": "disk", "tran": tran, "model": model, "size": 500 * GB, "disk-seq": 1, "ro": False, "mountpoints": [None], "children": [
            {"name": n + "1", "path": f"/dev/{n}1", "type": "part", "label": n, "fstype": "ext4", "size": 500 * GB, "uuid": n, "fsused": GB, "fsavail": 9 * GB, "mountpoint": mount, "mountpoints": [mount]}]}
    import json
    found = json.dumps({"blockdevices": [disk("mmcblk0", "mmc", None, "/"), disk("sda", "usb", "Portable SSD", None)]})
    real = disks.run
    disks.run = lambda *a, **k: found if a[0] == "lsblk" else "/dev/mmcblk01" if a[0] == "findmnt" else real(*a, **k)
module = importlib.import_module(name)
module.run_app = run_app
if name == "backup":
    module.run, module.can_copy = disks.run, lambda: {"problem": "", "need": 20 * GB}
if name == "assistant":
    module.main(pretend.make())
elif name == "photos":
    module.main(run_app)
else:
    module.main()

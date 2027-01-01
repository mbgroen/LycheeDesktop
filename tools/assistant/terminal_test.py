"""Uses Pit Crew in the terminal with a pretend keyboard, model and keyring, and the real goose;
run by tools/assistant-test.sh (part terminal).

    python3 terminal_test.py <apps/assistant> <goose> [pictures]
    python3 terminal_test.py <apps/assistant> <goose> run        the program itself, for in a terminal"""
import asyncio
import base64
import json
import os
import pty
import signal
import subprocess
import sys
import tempfile
import time
import traceback
from pathlib import Path

app_folder, goose = sys.argv[1:3]
way = sys.argv[3] if len(sys.argv) > 3 else ""
if way != "run":
    home = tempfile.mkdtemp(prefix="terminal-", dir="/var/tmp")
    os.environ.update(HOME=home, XDG_RUNTIME_DIR=home + "/run", LANGUAGE="en", LANG="C.UTF-8")
    for name in ("XDG_DATA_HOME", "XDG_CONFIG_HOME", "DBUS_SESSION_BUS_ADDRESS"):
        os.environ.pop(name, None)
    os.mkdir(home + "/run", 0o700)
sys.path[:0] = [app_folder, str(Path(__file__).resolve().parent)]
sys.dont_write_bytecode = True
ours = sys.argv[0]
sys.argv = [app_folder + "/terminal.py", "Good day"]       # its translations and help are next to it
import model   # noqa: E402
import terminal   # noqa: E402
from engine import Engine   # noqa: E402
from keys import KeyringError   # noqa: E402

bad = 0
PNG = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="
KEY = "sk-pretend-0123456789"


def check(what, good, more=""):
    global bad
    bad += not good
    print(("ok   " if good else "WRONG ") + what + ("" if good else f"   {str(more)[:600]}"), flush=True)


class Ring:
    kept, locked, password = {}, True, "test"

    def look(self):
        if Ring.locked:
            raise KeyringError("locked")

    def get(self, name):
        self.look()
        return self.kept.get(name)

    def set(self, name, key):
        self.look()
        self.kept[name] = key

    def remove(self, name):
        self.kept.pop(name, None)

    def unlock(self, password):
        Ring.locked = Ring.locked and password != self.password
        return not Ring.locked


class Real(Engine):
    def __init__(self, *args, **more):
        super().__init__(*args, goose=goose, **more)


terminal.Crew.engine_class, terminal.Crew.url, terminal.Crew.ring = Real, model.start(), lambda self: Ring()
if way == "run":
    Ring.locked, Ring.kept = False, {"openrouter": KEY}
    sys.exit(terminal.main())


async def walk():
    app = terminal.PitCrew()
    async with app.run_test(size=(80, 24)) as pilot:
        crew = app.crew

        async def until(what, seconds=15):
            end = time.time() + seconds
            while time.time() < end:
                await pilot.pause(0.05)
                if what():
                    await pilot.pause(0.1)
                    return True
            return False

        idle = lambda: until(lambda: crew._busy == "" and not app.dirty)   # noqa: E731
        front = lambda: type(app.screen).__name__   # noqa: E731

        async def write(text):
            for c in text:
                await pilot.press({" ": "space"}.get(c, c) if c.isalnum() or c == " " else c)

        async def send(text):
            app.box.insert(text)
            await pilot.press("enter")

        def seen():
            return "\n".join("".join(s.text for s in strip) for strip in app.screen._compositor.render_strips())

        rows = lambda kind=None: [r for r in crew.talk.rows if kind in (None, r["kind"])]   # noqa: E731
        asked = lambda: until(lambda: bool(crew._asks) and app.may.settled)   # noqa: E731

        def picture(name):
            if way:
                app.save_screenshot(f"{name}.svg", way)

        # the keyring, the key
        check("a locked keyring asks for its password", await until(lambda: front() == "Fill") and "locked" in seen(), seen())
        await write("wrong")
        check("the password is not readable", "wrong" not in seen(), seen())
        await pilot.press("enter")
        check("a wrong password asks again", await until(lambda: "not right" in seen()), seen())
        await write("test")
        await pilot.press("enter")
        check("without a key it opens the settings", await until(lambda: front() == "Choose") and "you need a key" in seen(), seen())
        picture("setup")
        await pilot.press("enter")
        check("and asks for a key, with the page to make one", await until(lambda: front() == "Fill") and "openrouter.ai" in seen(), seen())
        app.screen.query_one("#field").value = "wrong-key"
        await pilot.press("enter")
        await idle()
        check("a wrong key is refused", not Ring.kept and not crew._engine, Ring.kept)
        await pilot.press("f3")
        await pilot.press("enter")
        app.screen.query_one("#field").value = KEY
        await pilot.press("enter")
        await until(lambda: crew._engine is not None)
        await idle()
        check("a good one is kept, and it starts", Ring.kept == {"openrouter": KEY} and crew._engine, (Ring.kept, crew._problem))

        # a question
        await write("Good day")
        await pilot.press("ctrl+j")
        await write("again")
        check("Ctrl+J begins a new line", app.box.text == "Good day\nagain", app.box.text)
        await pilot.press("enter")
        await idle()
        check("the answer comes", rows()[-1]["text"] == "Hello from the pretend model." and "Hello from the pretend" in seen(), rows())
        check("the field is empty again", app.box.text == "" and app.focused is app.box)
        await send("SHOW[]END")
        await idle()
        check("a picture is not shown as one, a link shows its address", "https://example.com/page" in seen() or "https://example.com/page" in str(rows()), seen())

        # permission
        await send("RUN[touch one.txt; echo READY]END")
        await until(lambda: bool(crew._asks))
        await pilot.press("1")
        check("a key in the first moment allows nothing", len(crew._asks) == 1 and not app.may.settled)
        await asked()
        check("the question shows the command", "touch one.txt; echo READY" in seen() and "1  Allow" in seen(), seen())
        check("the conversation stays at its end", app.view.scroll_y >= app.view.max_scroll_y - 1 > 0, (app.view.scroll_y, app.view.max_scroll_y, app.view.follow))
        picture("ask")
        folder = Path(crew._folder)
        await pilot.press("enter", "space", "y")
        check("other keys do nothing", len(crew._asks) == 1)
        await pilot.press("3")
        await idle()
        check("3 refuses", not (folder / "one.txt").exists() and rows("tool"), rows())
        await pilot.press("pageup")
        await pilot.pause(0.3)
        back = app.view.scroll_y
        crew.talk.add("bad", "more below")
        await pilot.pause(0.3)
        check("after scrolling back it stays where you read", app.view.scroll_y == back < app.view.max_scroll_y, (back, app.view.scroll_y, app.view.max_scroll_y))
        await pilot.press("pagedown", "pagedown", "pagedown")
        await send("RUN[touch one.txt; echo READY]END")
        await asked()
        await pilot.press("1")
        await idle()
        check("1 allows it, once", (folder / "one.txt").exists() and not crew._always, rows()[-2:])
        await send("RUN[touch two.txt]END")
        await asked()
        await pilot.press("2")
        await idle()
        await send("RUN[touch three.txt]END")
        await idle()
        check("2 allows it for the whole conversation", (folder / "two.txt").exists() and (folder / "three.txt").exists(), rows()[-2:])
        evil = "\x1b]0;EVIL\x07\x1b[2J\u202eabc"
        await send("RUN[printf '\\033]0;EVIL\\007\\033[2J']END")
        await idle()
        crew.talk.add("code", evil)
        crew.talk.add("tool", evil, id="x", title=terminal.shown(evil), detail="", state="completed")
        crew.talk.write("before " + evil + " after")
        app.say(evil + "[red]")
        await pilot.pause(0.5)
        drawn = "".join(s.text for strip in app.screen._compositor.render_strips() for s in strip)
        check("nothing a model writes can steer the terminal", not any(c in drawn for c in "\x1b\x07\u202e") and "before" in drawn, repr(drawn[-900:]))

        # stopping
        await pilot.press("ctrl+n")
        check("Ctrl+N begins a new conversation", not rows() and not crew._current)
        await send("RUN[sleep 20]END")
        await asked()
        await pilot.press("1")
        await pilot.pause(1)
        await pilot.press("escape")
        begin = time.time()
        check("Esc stops it", await idle() and time.time() - begin < 5 and rows()[-1]["text"] == "Stopped.", rows()[-2:])

        # The window at the same time (its engine): both go on with one conversation
        window = Engine(crew._folder, "openrouter", crew._model["openrouter"], lambda: KEY, lambda event: None, goose=goose, url=crew.url)
        await asyncio.to_thread(window.start)
        chat = await asyncio.to_thread(window.new)
        await asyncio.to_thread(window.ask, chat, "I am BANANA")
        crew._refresh()
        await until(lambda: any(c["id"] == chat for c in crew._chats))
        await pilot.press("f2")
        await until(lambda: front() == "Choose")
        check("F2 shows the conversations, also of the window", any(value == chat for value, _text in app.screen.there), app.screen.there)
        picture("chats")
        app.screen.query_one("#list").highlighted = [v for v, _text in app.screen.there].index(chat)
        await pilot.press("enter")
        await idle()
        check("a conversation of the window goes on here", "BANANA" in rows("me")[0]["text"], rows())
        await send("And I am CHERRY")
        await idle()
        said = json.dumps(model.seen[-1][2]["messages"])
        check("the model knows what was said there", "BANANA" in said and "CHERRY" in said, said)
        await asyncio.to_thread(window.load, chat)
        await asyncio.to_thread(window.ask, chat, "Go on")
        said = json.dumps(model.seen[-1][2]["messages"])
        check("and the other way round", all(w in said for w in ("BANANA", "CHERRY", "Go on")), said)
        await asyncio.to_thread(window.stop)

        # deleting
        await pilot.press("f2")
        await until(lambda: front() == "Choose")
        count = len(crew._chats)
        await pilot.press("delete")
        await until(lambda: "Delete this" in seen())
        await pilot.press("enter")
        await idle()
        check("deleting asks first, and Enter does not do it", len(crew._chats) == count)
        await pilot.press("f2", "delete")
        await until(lambda: "Delete this" in seen())
        await pilot.press("down", "enter")
        await idle()
        await until(lambda: len(crew._chats) == count - 1)
        check("then it is gone", len(crew._chats) == count - 1, crew._chats)

        # extensions, model, folder
        server = Path(home) / "tools" / "server.py"
        server.parent.mkdir()
        server.write_text((Path(ours).resolve().parent / "server.py").read_text())
        store = crew._addons.store
        store.write([{"id": "pretend", "name": "Pretend", "on": False, "command": ["python3", str(server)], "keys": [], "network": False, "work": False,
                      "folders": [{"path": str(server.parent), "write": False}], "tools": []}])
        await pilot.press("f4")
        await until(lambda: front() == "Choose")
        check("F4 shows the extensions", "[ ] Pretend" in seen(), seen())
        await pilot.press("enter")
        await idle()
        await pilot.press("ctrl+n")
        await send("Good day")
        await idle()
        check("one that is turned on is used", store.read()[0]["on"] and "pretend__" in json.dumps(model.seen[-1][2].get("tools")), (store.read(), crew._addons.lame))
        await pilot.press("f3")
        await until(lambda: front() == "Choose")
        await pilot.press("down", "down", "enter")
        await until(lambda: "smaller model" in seen())
        other = next(v for v, _text in app.screen.there if v != crew._model["openrouter"])
        app.screen.query_one("#list").highlighted = [v for v, _text in app.screen.there].index(other)
        await pilot.press("enter")
        await idle()
        await send("Good day")
        await idle()
        kept = json.loads((Path(home) / ".config/lychee/assistant.json").read_text())
        check("another model, kept for the window too", kept["models"]["openrouter"] == other == model.seen[-1][2]["model"], (kept, model.seen[-1][2]["model"]))
        # files with a question, and what counts for this conversation only
        letter = Path(home) / "my letter.txt"
        letter.write_text("DEAR-LANDLORD")
        (Path(home) / "red.png").write_bytes(base64.b64decode(PNG))
        here = Path(home) / "Documents"
        t = terminal.typed_path
        check("a file typed or dragged in", {t(f"{letter}"), t(f"'{letter}' "), t(str(letter).replace(" ", "\\ ")), t("~/my letter.txt"), t("file://" + str(letter).replace(" ", "%20"))} == {str(letter)}, here)
        await pilot.press("ctrl+n")
        await pilot.press("ctrl+o")
        await until(lambda: front() == "Fill")
        app.screen.query_one("#field").value = "~/my letter.txt"
        await pilot.press("enter")
        await until(lambda: front() != "Fill")
        check("Ctrl+O adds a file, and shows it", [f["name"] for f in crew._files] == ["my letter.txt"] and "With your question: my letter.txt" in seen(), seen())
        crew.addFile(home + "/red.png")

        async def option(what):
            """Open F6 and choose a row."""
            await pilot.press("f6")
            await until(lambda: front() == "Choose")
            app.screen.query_one("#list").highlighted = [v for v, _text in app.screen.there].index(what)
            await pilot.press("enter")
            await pilot.pause(0.2)
        await pilot.press("f6")
        check("F6 shows the options of this conversation", await until(lambda: "Internet: Only extensions" in seen() and "Do not add red.png" in seen()), seen())
        picture("options")
        await pilot.press("escape")
        await option(1)
        check("a file can be taken away again", [f["name"] for f in crew._files] == ["my letter.txt"], crew._files)
        await send("What is this?")
        await idle()
        said = json.dumps(model.seen[-1][2]["messages"])
        check("it goes along with the question", "DEAR-LANDLORD" in said and "+ my letter.txt" in seen() and not crew._files and "With your" not in seen(), seen())
        chat = crew._current
        await option("internet")
        check("what it means is there", await until(lambda: "Nothing in this conversation" in seen() and "│   On  " in seen().replace("│  On", "│   On")), seen())
        picture("internet")
        await pilot.press("up", "enter")
        await idle()
        check("the internet off, for this conversation", crew._mine.get("internet") == "off" == crew._engine.internet and crew._current == chat and "Internet off" in seen(), (crew._mine, seen()))
        await option("addons")
        await pilot.press("enter")
        await idle()
        await option("model")
        app.screen.query_one("#list").highlighted = [v for v, _text in app.screen.there].index("google/gemma-4-31b-it:free")
        await pilot.press("enter")
        await idle()
        await send("Good day")
        await idle()
        check("its own model, and without the extension", model.seen[-1][2]["model"] == "google/gemma-4-31b-it:free" and "pretend__" not in json.dumps(model.seen[-1][2].get("tools")), model.seen[-1][2]["model"])
        await pilot.press("ctrl+n")
        await idle()
        await send("Good day")
        await idle()
        check("a new conversation has the standard ones", model.seen[-1][2]["model"] == other and "pretend__" in json.dumps(model.seen[-1][2].get("tools")) and crew._engine.internet == "extensions", model.seen[-1][2]["model"])
        crew.useFolder(home)
        check("not the whole home folder", crew._folder != home)
        await pilot.press("f1")
        check("F1 shows the help, the terminal first", await until(lambda: front() == "Read") and "pitcrew" in seen(), seen())
        picture("help")
        await pilot.press("escape")
        await pilot.resize_terminal(40, 12)
        await pilot.pause(0.3)
        check("it fits in a small terminal", app.box.region.bottom <= 12 and app.box.region.height >= 3, app.box.region)
        app.exit()
    crew.close()


def alone():
    """The program itself in a terminal: a question on the command line, and a connection that breaks."""
    pid, screen = pty.fork()
    if pid == 0:
        os.environ["TERM"] = "xterm-256color"
        os.execvp("python3", ["python3", ours, app_folder, goose, "run"])
    said, end = b"", time.time() + 30
    os.set_blocking(screen, False)
    while time.time() < end and b"pretend" not in said.replace(b"Good day", b""):
        try:
            said += os.read(screen, 65536)
        except BlockingIOError:
            time.sleep(0.05)
        except OSError:
            break
    check("pitcrew \"a question\" asks it at once", b"pretend" in said, said[-600:])
    os.close(screen)                                        # as when SSH breaks: SIGHUP
    end = time.time() + 10
    while time.time() < end and os.waitpid(pid, os.WNOHANG)[0] == 0:
        time.sleep(0.1)
    time.sleep(0.5)
    left = subprocess.run(["pgrep", "-fa", home], capture_output=True, text=True).stdout
    left = "\n".join(x for x in left.split("\n") if x and "pgrep" not in x)
    if time.time() >= end:
        os.kill(pid, signal.SIGKILL)
    check("when the connection breaks nothing is left running", not left and not list(Path(home, "run").glob("lychee-assistant-*")), (left, os.listdir(home + "/run")))


try:
    asyncio.run(walk())
    if not way:
        alone()
except Exception:      # noqa: BLE001
    check("the test itself", False, traceback.format_exc()[-2500:])
subprocess.run(["rm", "-rf", home])
sys.exit(bool(bad))

"""Uses the window of Pit Crew with a pretend mouse and keyboard; run by tools/assistant-window-test.sh.

    python3 window.py <lychee folder> <folder for the pictures> <goose> talk|faults|flow|look-<name>

talk, faults and flow: the real goose with a pretend model; look-…: pretend data, only pictures."""
import json
import os
import sys
import time
import traceback
from pathlib import Path

code, out, goose, part = sys.argv[1:5]
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.argv = ["pretend.py", code, "key"]
import model   # noqa: E402
import pretend   # noqa: E402
from pretend import assistant   # noqa: E402
from PySide6.QtCore import QCoreApplication, QEvent, QPointF, Qt   # noqa: E402
from PySide6.QtGui import QKeyEvent, QMouseEvent   # noqa: E402

K, failed = Qt.Key, 0
opened = []


def check(what, good, more=""):
    global failed
    failed += not good
    print(("ok   " if good else "FAIL ") + what + ("" if good else f"   {str(more)[:500]}"), flush=True)


def walk(app, engine):
    win, crew = engine.rootObjects()[0], engine._context["crew"]
    said = []
    crew.failed.connect(said.append)
    crew.done.connect(said.append)

    def pump(seconds=0.2, until=lambda: False):
        end = time.time() + seconds
        while time.time() < end and not until():
            app.processEvents()
            time.sleep(0.005)
        return until()

    def idle():
        pump(0.1)
        ok = pump(15, lambda: crew.property("busy") == "")
        pump(0.3)
        return ok

    def key(k, text="", held=Qt.KeyboardModifier.NoModifier):
        for kind in (QEvent.Type.KeyPress, QEvent.Type.KeyRelease):
            QCoreApplication.sendEvent(win, QKeyEvent(kind, k, held, text))
        pump(0.05)

    def write(text):
        for c in text:
            key(K.Key_A, c)

    def items(name):
        found, todo = [], [win.contentItem()]
        while todo:
            item = todo.pop()
            if item.isVisible():
                if item.objectName() == name:
                    found.append(item)
                todo += item.childItems()
        return sorted(found, key=lambda i: i.mapToScene(QPointF(0, 0)).y())

    def click(name, n=0):
        item = items(name)[n]
        at = item.mapToScene(QPointF(item.width() / 2, item.height() / 2))
        for kind, held in ((QEvent.Type.MouseButtonPress, Qt.MouseButton.LeftButton), (QEvent.Type.MouseButtonRelease, Qt.MouseButton.NoButton)):
            QCoreApplication.sendEvent(win, QMouseEvent(kind, at, win.mapToGlobal(at), Qt.MouseButton.LeftButton, held, Qt.KeyboardModifier.NoModifier))
        pump()

    def rows(kind=None):
        return [r for r in crew.talk.rows if kind in (None, r["kind"])]

    def send(text):
        items("field")[0].forceActiveFocus()
        write(text)
        key(K.Key_Return, "\r")

    def asked():
        return pump(10, lambda: bool(crew.property("asks"))) and pump(0.8) is False

    def picture(name):
        pump(0.4)
        win.grabWindow().save(f"{out}/assistant-{name}.png")

    folder = Path.home() / "Documents" / "Pit Crew"
    idle()
    if part.startswith("look"):
        name = part[5:]
        for show in ("chat", "ask", "setup", "key"):
            pretend.show = show
            if show in ("chat", "ask"):
                crew.newChat()
                crew.open("0")
                idle()
            else:
                win.setProperty("choosing", True)
                crew._has = {} if show == "key" else {"openrouter": True}
                crew.changed.emit()
            picture(f"{name}-{show}")
        return

    check("without a key it opens the page for one", win.property("page") == "setup" and items("key"))
    check("it begins with the free provider", crew.property("provider") == "openrouter")
    items("key")[0].forceActiveFocus()
    write("wrong-key")
    key(K.Key_Return, "\r")
    idle()
    check("a wrong key is refused and not kept", len(said) == 1 and "accept" in said[0] and not pretend.Keys.kept, (said, pretend.Keys.kept))
    items("key")[0].setProperty("text", "")
    items("key")[0].forceActiveFocus()
    write(" good-key ")
    click("save")
    idle()
    check("a good key is kept, without spaces", pretend.Keys.kept == {"openrouter": "good-key"}, (pretend.Keys.kept, said))
    check("and the conversation opens", win.property("page") == "chat" and crew.property("ready"), crew.property("problem"))
    check("only free models can be chosen", [m["value"] for m in crew.property("models")] == ["test/free:free", "test/other:free"], crew.property("models"))

    if part == "flow":           # a long answer: does the window keep up?
        send("LONG[]END")
        gaps, last, cpu, begin = [], time.time(), time.process_time(), time.time()
        while crew.property("busy") and time.time() - begin < 40:
            app.processEvents()
            time.sleep(0.002)
            now = time.time()
            gaps.append(now - last)
            last = now
        took, gaps = time.time() - begin, sorted(gaps)
        print(f"     {took:.1f} s, {len(rows())} pieces, {100 * (time.process_time() - cpu) / took:.0f}% of one core, "
              f"longest wait {gaps[-1] * 1000:.0f} ms, 99 of 100 under {gaps[len(gaps) * 99 // 100] * 1000:.0f} ms")
        check("a long answer comes in fluidly", len(rows()) > 12 and gaps[-1] < 0.15, gaps[-5:])
        check("and its end is in sight", items("rows")[0].property("atYEnd"))
        return

    if part == "faults":
        for status, words, sign in ((401, "bad key", "accept this key"), (402, "Insufficient credits", "credit"),
                                    (404, "No endpoints found matching your data policy", "privacy settings"),
                                    (429, "Rate limit exceeded: free-models-per-day", "today are used up")):
            model.fails[:] = [(status, words)]
            send("Good day")
            idle()
            last = rows()[-1]
            check(f"fault {status} in plain words", last["kind"] == "bad" and sign in last["text"], last)
        model.fails.clear()
        send("Good day")
        idle()
        check("after that it works again", rows()[-1]["text"].startswith("Hello from"), rows()[-1])
        crew._engine.process.kill()
        pump(1)
        idle()
        check("goose that dies is started again", crew.property("ready"), crew.property("problem"))
        crew._engine.model = "test/paid"
        free = crew._engine
        chat = free.new()
        free._call("session/set_config_option", {"sessionId": chat, "configId": "model", "value": "test/paid"})
        before = len(model.seen)
        try:
            free.ask(chat, "Good day")
            got = "answered"
        except assistant.EngineError:
            got = "refused"
        check("a model that costs money is not let through", got == "refused" and not any(b for _, _, b in model.seen[before:]), got)
        crew._folder_chosen(str(Path.home()))
        check("not the whole home folder", "home folder" in said[-1], said[-1])
        crew.openLink("file:///etc/passwd")
        crew.openLink("https://example.com/")
        check("a link opens only a website", opened == ["https://example.com/"], opened)
        return

    begin = time.time()
    send("Good day")
    pump(10, lambda: bool(rows("text")))
    first = time.time() - begin
    idle()
    check(f"a question gets an answer (first words after {first:.1f} s)", [r["text"] for r in rows()] == ["Good day", "Hello from the pretend model."], rows())
    check("the conversation is in the list", [c["title"] for c in crew.property("chats")] != [] and crew.property("chats")[0]["id"] == crew.property("current"), crew.property("chats"))
    check("its title says what it is about", crew.property("chats")[0]["title"] == "Good day", crew.property("chats"))

    send("SHOW[]END")
    idle()
    kinds = [r["kind"] for r in rows()][3:]
    check("an answer with a list and code", kinds == ["text", "text", "code", "text"], rows())
    picture("talk")
    pump(1)
    check("a picture in an answer is never fetched", not any("picture" in p for p, _, _ in model.seen), [p for p, _, _ in model.seen])

    send("WRITE[one.txt]END")
    asked()
    check("it asks before it writes a file", len(items("permission")) == 1 and "one.txt" in crew.property("asks")[0]["what"], crew.property("asks"))
    check("and shows what will be in it", crew.property("asks")[0]["detail"] == "written")
    picture("asks")
    click("refuse")
    idle()
    check("refused: no file", not (folder / "one.txt").exists() and not items("permission"))
    send("WRITE[one.txt]END")
    pump(10, lambda: bool(crew.property("asks")))
    click("allow")
    check("an answer in the first moment does not count", bool(crew.property("asks")) and not (folder / "one.txt").exists())
    pump(0.8)
    click("allow")
    idle()
    check("allowed: the file is there", (folder / "one.txt").exists(), rows()[-3:])
    send("WRITE[two.txt]END")
    asked()
    click("always")
    idle()
    send("WRITE[three.txt]END")
    idle()
    check("always: the next file without a question", (folder / "two.txt").exists() and (folder / "three.txt").exists(), rows()[-3:])
    send("RUN[touch four.txt]END")
    asked()
    check("but a command is asked", crew.property("asks") and crew.property("asks")[0]["tool"] == "shell")
    items("go")[0].forceActiveFocus()
    key(K.Key_Return, "\r")
    idle()
    check("Stop: nothing happens any more", rows()[-1]["text"] == "Stopped." and not (folder / "four.txt").exists(), rows()[-2:])
    click("askAgain")
    send("WRITE[five.txt]END")
    asked()
    check("Ask again: it asks again", bool(crew.property("asks")))
    click("refuse")
    idle()

    talk = crew.property("current")
    before = [(r["kind"], r["text"]) for r in rows() if r["kind"] in ("me", "text", "code")]
    key(K.Key_N, "\x0e", Qt.KeyboardModifier.ControlModifier)
    pump()
    check("Ctrl+N: an empty conversation", not rows() and crew.property("current") == "")
    crew.open(talk)
    idle()
    after = [(r["kind"], r["text"]) for r in rows() if r["kind"] in ("me", "text", "code")]
    check("an old conversation comes back as it was", after == before, [x for x in zip(before, after) if x[0] != x[1]][:2] or (len(before), len(after)))
    crew.chooseModel("test/other:free")
    idle()
    send("Good day")
    idle()
    used = [b["model"] for _, _, b in model.seen if b][-1]
    check("with another model it goes on in the same conversation", used == "test/other:free" and crew.property("current") == talk, (used, rows()[-1]))
    pretend.Keys.kept["anthropic"] = "good"
    crew._has["anthropic"] = True
    crew.chooseProvider("anthropic")
    idle()
    send("Good day")
    idle()
    check("and with another provider", model.seen[-1][0].startswith("/v1/messages") and rows()[-1]["text"].startswith("Hello from"), (model.seen[-1][0], rows()[-1]))
    saved = (Path.home() / ".config/lychee/assistant.json").read_text()
    check("the choices are kept, without a key", json.loads(saved)["provider"] == "anthropic" and "good" not in saved, saved)
    items("chats")[0].forceActiveFocus()
    key(K.Key_Delete)
    pump(0.5)
    check("Delete asks first", len(items("yes")) == 1)
    count = len(crew.property("chats"))
    items("yes")[0].forceActiveFocus()
    key(K.Key_Return, "\r")
    idle()
    check("and then it is gone", len(crew.property("chats")) == count - 1 and not rows(), crew.property("chats"))


load = assistant.load_window


def load_and_walk(app, qml, context):
    engine = load(app, qml, context)
    from PySide6.QtCore import QTimer

    def go():
        try:
            walk(app, engine)
        except Exception:      # noqa: BLE001
            check("the test itself", False, traceback.format_exc()[-1500:])
        engine.rootObjects()[0].close()
    QTimer.singleShot(300, go)
    return engine


assistant.load_window = load_and_walk
if part.startswith("look"):
    pretend.Keys.kept["openrouter"] = "pretend"
    crew = pretend.make()
else:
    assistant.Keys = pretend.Keys

    class Real(assistant.Engine):
        def __init__(self, *args, url=None):
            super().__init__(*args, goose=goose, url=url)
    assistant.Crew.engine_class, assistant.Crew.url = Real, model.start()
    assistant.Crew._open = lambda self, what: opened.append(what)
    crew = assistant.Crew()
assistant.main(crew)
os._exit(bool(failed))

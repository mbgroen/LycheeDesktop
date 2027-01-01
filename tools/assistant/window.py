"""Uses the window of Pit Crew with a pretend mouse and keyboard; run by tools/assistant-window-test.sh.

    python3 window.py <lychee folder> <folder for the pictures> <goose> talk|faults|flow|extensions|file|look-<name>

talk, faults, flow, extensions and file: the real goose with a pretend model; look-…: pretend data, only pictures."""
import json
import os
import sys
import threading
import time
import traceback
from pathlib import Path

code, out, goose, part = sys.argv[1:5]
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.argv = ["pretend.py", code, "key"]
import model   # noqa: E402
import bundles   # noqa: E402
import pretend   # noqa: E402
from pretend import assistant   # noqa: E402
from engine import Engine, EngineError   # noqa: E402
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
        # The card takes no answer in its first moments (Chat.qml)
        return pump(10, lambda: bool(crew.property("asks"))) and pump(5, lambda: items("permission")[0].property("settled")) and pump(0.1) is False

    def picture(name):
        pump(0.4)
        win.grabWindow().save(f"{out}/assistant-{name}.png")

    folder = Path.home() / "Documents" / "Pit Crew"
    idle()
    if part.startswith("look"):
        name = part[5:]
        for show in ("chat", "ask", "setup", "key", "options", "files", "extensions", "added", "adding", "extension", "extension-end", "file"):
            pretend.show = show
            if show in ("extensions", "added", "adding", "extension", "extension-end", "file"):
                win.setProperty("chosen", "extensions")
                crew.addons.fresh = "recipes" if show == "added" else ""
                crew.addons.changed.emit()
                if show == "adding":
                    click("add")
                elif show == "extension":
                    crew.addons.edit("recipes")
                elif show == "file":
                    pretend.open_file(crew)
                    pump()
                elif show == "extension-end":
                    items("extensions")[0].setProperty("contentY", items("extensions")[0].property("contentHeight") - items("extensions")[0].height())
            elif show in ("chat", "ask", "options", "files"):
                win.setProperty("chosen", "")
                crew._has = {"openrouter": True}
                crew.newChat()
                idle()
                crew.open("0")
                idle()
                if show == "options":
                    crew.chatInternet("off")
                    idle()
                    win.setProperty("chosen", "options")
                elif show == "files":
                    crew._files = [{"name": n, "path": n, "picture": n.endswith("g")} for n in ("Letter to the landlord.odt", "Garden.jpg", "A very long name of a file that does not fit in here at all.txt")]
                    crew.talk.added("Beach-01.jpg")
                    crew.talk.added("Notes.txt")
                    crew.changed.emit()
                    pump(0.5)
                    picture(f"{name}-{show}")
                    crew._files = []
                    continue
            else:
                win.setProperty("chosen", "setup")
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
    check("only free models can be chosen", [m["value"] for m in crew.property("models")] == ["test/free:free", "test/other:free", "google/gemma-4-31b-it:free", "small/blind:free"], crew.property("models"))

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

    if part == "file":           # an extension file (.mcpb)
        page, addons, where = lambda: items("extensions")[0], crew.addons, Path.home() / "Downloads"   # noqa: E731
        where.mkdir()
        path, store = where / "pretend.mcpb", Path.home() / ".config/lychee/assistant-extensions.json"
        there = lambda: sorted(p.name for p in (Path(assistant.state_folder()) / "bundles").glob("*"))   # noqa: E731
        entry = lambda title: next(i for i in items("entry") if i.parentItem().property("label").startswith(title))   # noqa: E731

        def reach(name, n=0):
            items(name)[n].forceActiveFocus()
            pump(0.1)
            click(name, n)

        def fill(title, text):
            entry(title).forceActiveFocus()
            key(K.Key_A, "\x01", Qt.KeyboardModifier.ControlModifier)
            write(text)

        # One Pit Crew at a time: a second one hands its file over
        first, given = assistant.Only(), []
        check("the first Pit Crew goes on", first.given("") is False and first.server)
        first.listen(lambda *said: given.append(said))
        second = threading.Thread(target=lambda: given.append(assistant.Only().given(str(path))))
        second.start()
        pump(5, lambda: len(given) == 2)
        check("a second gives its file to the first", True in given and (str(path), "") in given, given)

        click("extensionsRow")
        path.write_text("no zip")
        addons.openFile(str(path))
        check("a broken file is refused", "cannot be read" in said[-1] and not addons.draft, said)
        bundles.make(path, {"compatibility": {"platforms": ["darwin"]}})
        addons.openFile(str(path))
        check("one for a Mac says so", "only for macOS" in said[-1], said)
        bundles.make(folder / "own.mcpb")
        addons.openFile(str(folder / "own.mcpb"))
        check("not one in the folder of Pit Crew", "could change it" in said[-1] and not addons.draft, said)
        bundles.make(path)
        win.setProperty("chosen", "")
        addons.openFile(str(path))
        pump()
        check("a file opens on the page Extensions, with who made it", win.property("page") == "extensions" and "made by Somebody" in items("from")[0].property("text") and not there(), said)
        check("its settings are filled in, but not the whole home folder", [entry(t).property("text") for t in ("Key", "Place", "Count")] == ["", "Garden", "5"] and not addons.draft["fields"][4]["paths"] and not items("folderRow"), addons.draft)
        check("it says that it becomes an extension of its own", bool(items("isNew")))
        picture("file-new")
        missing, done = assistant.addons.bundle.missing, Path.home() / "installed"
        assistant.addons.bundle.missing = lambda about: "" if done.exists() else "nodejs"
        bin = Path.home() / "bin"
        bin.mkdir()
        (bin / "sudo").write_text(f"#!/bin/sh\necho \"$@\" > {done}.new\nsleep 1\nmv {done}.new {done}\n")
        (bin / "sudo").chmod(0o755)
        os.environ["PATH"] = f"{bin}:{os.environ['PATH']}"
        addons.changed.emit()
        pump()
        check("it tells that Node is needed", items("install") and "Node" in items("needs")[0].property("text"))
        reach("install")
        win.close()
        pump(0.2)
        check("the window stays while it installs", win.isVisible(), said)
        idle()
        check("Node is installed through the helper", "lychee-packages install nodejs" in done.read_text() and said[-1] == "Node is installed." and not items("install"), said)
        assistant.addons.bundle.missing = missing
        reach("check")
        check("a setting that must be there is asked for", said[-1] == "Fill in Key first.", said)
        fill("Key", "s3cret")
        fill("Count", "50")
        reach("check")
        check("a number outside its range is refused", "Count" in said[-1] and "number" in said[-1], said)
        fill("Count", "7")
        reach("option")
        (Path.home() / ".ssh").mkdir()
        (Path.home() / ".ssh/key").write_text("k")
        fill("Empty", "~/.ssh/key")
        addons._for = ("setting", "where")
        addons._chosen(str(where))
        pump()
        check("a folder chosen for a setting is one it may read", [i.property("title") for i in items("folderRow")] == ["~/Downloads"], addons.draft)
        check("what was typed is still there", [entry(t).property("text") for t in ("Key", "Count", "Empty")] == ["s3cret", "7", "~/.ssh/key"], addons.draft)
        addons.allow("network", False)          # passt is not on the test Pi
        reach("check")
        idle()
        check("it is added", said[-1].endswith("Pretend file works.") and len(items("addon")) == 1, said)
        picture("file-added")
        check("the list says that it is there now, and where to change it", items("fresh") and "Pretend file" in items("fresh")[0].property("addon").toVariant()["name"] and len(items("change")) == 1)
        reach("change")
        check("Settings shows its settings", entry("Count").property("text") == "7" and not items("isNew"), addons.draft)
        reach("leave")
        check("once its settings were seen, the note is gone", not items("fresh") and len(items("addon")) == 1)
        one = json.loads(store.read_text())[0]
        check("the key only in the keyring", pretend.Keys.kept.get("extension:pretendfile:token") == "s3cret" and "s3cret" not in store.read_text(), pretend.Keys.kept)
        check("the typed file and the folder may be read, not more", one["folders"] == [{"path": str(where), "write": False}, {"path": str(Path.home() / ".ssh/key"), "write": False}], one)
        check("its files are kept, once", there() == [one["bundle"]], there())
        path.unlink()
        click("extensionsRow")
        send('CALL[pretendfile__variable {"name": "PLACE"}]END')
        asked()
        click("allow")
        idle()
        check("Pit Crew uses it, also without the file", any("VALUE Garden" in r["text"] for r in rows()), rows()[-3:])

        bundles.make(path, {"version": "2.0.0", "author": {"name": "Other"}})
        addons.openFile(str(path))
        pump()
        check("a newer one takes its place, and says whose", items("replaces") and "Somebody" in items("replaces")[0].property("text") and entry("Count").property("text") == "7", addons.draft)
        picture("file-newer")
        reach("separate")
        check("or is another extension, without the settings and key", not items("replaces") and addons.draft["id"] == "" and entry("Count").property("text") == "5" and not addons.draft["fields"][0]["kept"], addons.draft)
        addons.openFile(str(path))
        pump()
        reach("check")
        idle()
        pump(3, lambda: len(there()) == 1)
        new = json.loads(store.read_text())
        check("then there is still one, with its key and new files", len(new) == 1 and new[0]["bundle"] != one["bundle"] and there() == [new[0]["bundle"]] and said[-1].endswith("works."), (new, there(), said[-2:]))
        bundles.make(path, {"version": "3"}, {"server/main.py": "import sys; sys.exit('It is broken')"})
        addons.openFile(str(path))
        idle()
        items("check")[0].forceActiveFocus()
        key(K.Key_Space, " ")              # the toast of the last one is over the button
        idle()
        check("a newer one that does not work leaves the old one alone", items("said") and "It is broken" in items("said")[0].property("text") and json.loads(store.read_text()) == new and there() == [new[0]["bundle"]], (there(), said[-1], crew.property("busy"), [i.property("text") for i in items("said")]))
        reach("leave")
        reach("addon")
        check("changing it shows its settings, and the key only as kept", entry("Count").property("text") == "7" and entry("Key").property("text") == "" and addons.draft["fields"][0]["kept"], addons.draft)
        reach("removeAddon")
        click("yes")
        idle()
        pump(3, lambda: not there())
        check("removing takes its key and files along", not there() and not items("addon") and list(pretend.Keys.kept) == ["openrouter"], (there(), pretend.Keys.kept))
        return

    if part == "options":        # files with a question, and what counts for one conversation
        mine, letter = Path.home() / "Documents", Path.home() / "Documents" / "letter.txt"
        letter.write_text("DEAR-LANDLORD")
        (mine / "beside.txt").write_text("NOT-THIS")
        from PySide6.QtCore import QMimeData, QPoint, QUrl
        from PySide6.QtGui import QDragEnterEvent, QDropEvent, QGuiApplication, QImage
        names = lambda: [f["name"] for f in crew.property("files")]   # noqa: E731
        sent = lambda: json.dumps([m for m in model.seen[-1][2]["messages"] if m["role"] == "user"][-1])   # noqa: E731
        chosen = []
        crew._adding.open = lambda *a, **more: chosen.append(more)
        click("addFiles")
        check("the button chooses files, more than one", chosen == [{"several": True}], chosen)
        crew._adding._chosen(str(letter))
        pump()
        check("a file is there to see before it is sent", names() == ["letter.txt"] and len(items("file")) == 1)
        click("dropFile")
        check("and can be taken away", names() == [] and not items("file"))

        def drop(*paths):
            data = QMimeData()
            data.setUrls([QUrl.fromLocalFile(str(p)) for p in paths])
            for event in (QDragEnterEvent(QPoint(600, 300), Qt.DropAction.CopyAction, data, Qt.MouseButton.LeftButton, Qt.KeyboardModifier.NoModifier),
                          QDropEvent(QPointF(600, 300), Qt.DropAction.CopyAction, data, Qt.MouseButton.LeftButton, Qt.KeyboardModifier.NoModifier)):
                QCoreApplication.sendEvent(win, event)
            pump()
        drop(letter, mine)
        check("a dropped file is added, a folder is not and it says so", names() == ["letter.txt"] and "folder" in said[-1].lower(), (names(), said))
        drop(letter)
        check("the same file once", names() == ["letter.txt"], names())
        data, image = QMimeData(), QImage(20, 20, QImage.Format.Format_RGB32)
        image.fill(Qt.GlobalColor.red)
        data.setImageData(image)
        QGuiApplication.clipboard().setMimeData(data)
        pump(0.5)
        items("field")[0].forceActiveFocus()
        key(K.Key_V, "\x16", Qt.KeyboardModifier.ControlModifier)
        pump()
        check("a copied picture can be pasted", names() == ["letter.txt", "Picture.png"], names())
        QGuiApplication.clipboard().setText("just words")
        pump(0.5)
        key(K.Key_V, "\x16", Qt.KeyboardModifier.ControlModifier)
        pump()
        check("and text is still text", items("field")[0].property("text") == "just words" and len(names()) == 2, items("field")[0].property("text"))
        check("with an unknown model it says nothing about pictures", not items("blindHint"))
        click("options")
        check("the page with the options of this conversation", win.property("page") == "options" and items("internet"), win.property("page"))
        picture("options")
        crew.chatModel("small/blind:free")
        idle()
        check("the files wait while something is chosen", len(names()) == 2 and items("blind"), names())
        click("options")
        check("a model that cannot see: it says so", bool(items("blindHint")), names())
        click("options")
        crew.chatModel("google/gemma-4-31b-it:free")
        idle()
        click("options")
        picture("files")
        items("field")[0].setProperty("text", "")
        send("What is this?")
        idle()
        check("they go along with the question", "DEAR-LANDLORD" in sent() and "image_url" in sent() and "NOT-THIS" not in sent() and not names(), sent()[:400])
        check("with the model of this conversation", model.seen[-1][2]["model"] == "google/gemma-4-31b-it:free", model.seen[-1][2]["model"])
        check("their names are under the question", [r.get("detail") for r in rows("me")] == ["letter.txt\nPicture.png"] and len(items("came")) == 2, rows("me"))
        talk, pid = crew.property("current"), crew._engine.process.pid
        send("RUN[ls /lychee/files; cat /lychee/files/letter.txt " + str(letter) + "]END")
        asked()
        click("allow")
        idle()
        last = "".join(r["text"] for r in rows()[-3:] if r["kind"] != "tool")
        check("Pit Crew can read the copy and not the folder", "Picture.png" in last and last.count("DEAR-LANDLORD") == 1, last)

        (Path.home() / "Extensions").mkdir()
        server = Path.home() / "Extensions" / "server.py"
        server.write_text((Path(__file__).resolve().parent / "server.py").read_text())
        crew.addons.all = [{"id": "pretend", "name": "Pretend", "on": True, "command": ["python3", str(server)], "network": False, "work": False, "keys": [], "folders": [{"path": str(server.parent), "write": False}], "tools": []}]
        crew.addons.changed.emit()
        click("options")

        def segment(name, n, of):                # a click on that piece of a Seg
            item = items(name)[0]
            item.forceActiveFocus()
            pump(0.1)
            at = item.mapToScene(QPointF(item.width() * (n + 0.5) / of, item.height() / 2))
            for kind, held in ((QEvent.Type.MouseButtonPress, Qt.MouseButton.LeftButton), (QEvent.Type.MouseButtonRelease, Qt.MouseButton.NoButton)):
                QCoreApplication.sendEvent(win, QMouseEvent(kind, at, win.mapToGlobal(at), Qt.MouseButton.LeftButton, held, Qt.KeyboardModifier.NoModifier))
            pump()
        segment("internet", 0, 3)
        idle()
        check("internet off, in the same conversation", crew.property("internet") == "off" and crew.property("current") == talk and crew._engine.process.pid != pid and crew._engine.internet == "off", said)
        click("options")
        check("and the top of the window says so", "Internet off" in items("under")[0].property("text"), items("under")[0].property("text"))
        send("RUN[timeout 3 bash -c '</dev/tcp/1.1.1.1/53' && echo REA''CHED; echo code=$?]END")
        asked()
        click("allow")
        idle()
        check("it is really off", "code=" in rows()[-1]["text"] and "REACHED" not in rows()[-1]["text"], rows()[-1])
        check("the extension takes part", "pretend__" in json.dumps(model.seen[-1][2]["tools"]))
        click("options")
        items("addonHere")[0].forceActiveFocus()
        pump(0.1)
        click("addonHere")
        idle()
        click("options")
        send("Good day")
        idle()
        check("and not when it is off here", "pretend__" not in json.dumps(model.seen[-1][2]["tools"]) and crew.addons.all[0]["on"])
        click("options")
        segment("internet", 2, 3)
        idle()
        if assistant.fence.has_network() if hasattr(assistant, "fence") else __import__("fence").has_network():
            check("internet on", crew.property("internet") == "on" and crew._engine.internet == "on", said[-1:])
            picture("options-on")
        else:
            check("internet on needs a part that is missing, and it says so", crew.property("internet") == "off" and "passt" in said[-1], said[-1:])
        click("options")
        key(K.Key_N, "\x0e", Qt.KeyboardModifier.ControlModifier)
        idle()
        check("a new conversation has the standard options", crew.property("internet") == "extensions" and crew.property("modelHere") == "test/free:free" and crew._engine.internet == "extensions" and crew.property("addonsHere")[0]["on"], crew._mine)
        send("RUN[ls /lychee/files; echo code=$?]END")
        asked()
        click("allow")
        idle()
        check("and not the files of the other", "letter" not in rows()[-1]["text"] and "code=" in rows()[-1]["text"], rows()[-1])
        other = crew.property("current")
        crew.open(talk)
        idle()
        check("the old one has its own again", crew.property("internet") != "extensions" and crew.property("modelHere") == "google/gemma-4-31b-it:free" and not crew.property("addonsHere")[0]["on"], crew._mine)
        check("with the names of its files", rows("me")[0].get("detail") == "letter.txt\nPicture.png" and rows("me")[0]["text"] == "What is this?", rows("me")[0])
        kept = Path(assistant.state_folder())
        check("options and files are kept beside the conversations", list(json.loads((kept / "chats.json").read_text())) == [talk] and len(list((kept / "files").glob("*/letter.txt"))) == 1, (kept / "chats.json").read_text())
        send("LONG[]END")
        click("options")
        before = crew._engine
        segment("internet", 1, 3)
        check("nothing changes while it answers", crew._engine is before and crew.property("busy") == "answering", crew.property("busy"))
        idle()
        pump(30, lambda: crew.property("busy") == "")
        # Another Pit Crew (the terminal) turns the internet off
        crew._kept.set(talk, {**crew._kept.get(talk), "internet": "off"})
        crew._mine["internet"] = "on"
        click("options")
        count = len(model.seen)
        send("Good day")
        idle()
        check("changed in another Pit Crew: first that, then the question", not [b for _, _, b in model.seen[count:] if b] and crew._engine.internet == "off" and "another Pit Crew" in said[-1], said[-1:])
        crew.remove(talk)
        idle()
        check("deleting takes the files and options along", not list((kept / "files").glob("*/letter.txt")) and json.loads((kept / "chats.json").read_text()) == {}, (kept / "chats.json").read_text())
        crew.open(other)
        idle()
        check("another conversation goes on", len(rows()) > 1 and crew.property("internet") == "extensions", rows())
        return

    if part == "extensions":
        away = Path.home() / "Extensions" / "pretend"
        away.mkdir(parents=True)
        server = away / "server.py"
        server.write_text((Path(__file__).resolve().parent / "server.py").read_text())
        page = lambda: items("extensions")[0]   # noqa: E731
        store = Path.home() / ".config/lychee/assistant-extensions.json"
        folders = lambda: [i.property("title") for i in items("folderRow")]   # noqa: E731

        def reach(name, n=0):                    # a click only counts where it can be seen
            item = items(name)[n]
            item.forceActiveFocus()
            pump(0.1)
            click(name, n)

        click("extensionsRow")
        check("the page Extensions opens", win.property("page") == "extensions" and items("add") and not items("addon"))
        reach("add")
        write("https://user:pass@example.com")
        key(K.Key_Return, "\r")
        check("an address that cannot be used is refused", "cannot be used" in said[-1] and items("what"), said)
        items("what")[0].setProperty("text", "")
        write(json.dumps({"mcpServers": {"Pretend": {"command": "python3", "args": [str(server)], "env": {"PRETEND": "broken"}}}}))
        reach("next")
        check("settings of a website: its name, folder and key are filled in",
              items("called")[0].property("text") == "Pretend" and folders() == ["~/Extensions/pretend"] and items("value")[0].property("text") == "broken", (folders(), said))
        check("without the network and without the folder of Pit Crew", not items("network")[0].property("on") and not items("work")[0].property("on"))
        picture("extension-new")
        reach("check")
        idle()
        check("one that does not start is not kept, and shows what it said", "stopped" in said[-1] and items("said") and "needs a setting" in items("said")[0].property("text") and not store.exists(), said)
        value = items("value")[0]
        value.forceActiveFocus()
        key(K.Key_A, "\x01", Qt.KeyboardModifier.ControlModifier)
        write("greets")
        items("newKey")[0].forceActiveFocus()
        write("TOKEN")
        key(K.Key_Return, "\r")
        items("value")[1].forceActiveFocus()
        write("s3cret")
        reach("work")
        check("what was typed stays when something else changes", [i.property("text") for i in items("value")] == ["greets", "s3cret"] and items("work")[0].property("on"), [i.property("text") for i in items("value")])
        reach("check")
        idle()
        check("one that works is in the list", said[-1].endswith("Pretend works.") and len(items("addon")) == 1, said)
        check("its key is in the keyring and not in the file", pretend.Keys.kept.get("extension:pretend:TOKEN") == "s3cret" and "s3cret" not in store.read_text(), pretend.Keys.kept)
        click("extensionsRow")
        send("CALL[pretend__lan]END")
        asked()
        check("it asks, with the name of the extension", crew.property("asks") and crew.property("asks")[0]["what"] == "Use lan of the extension Pretend", crew.property("asks"))
        picture("extension-asks")
        click("always")
        idle()
        check("Pit Crew uses it", any("HELLO" in r["text"] for r in rows()), rows()[-3:])
        send('CALL[pretend__keep {"path": "' + str(folder) + '/by-extension.txt"}]END')
        asked()
        check("always is only for that one thing it can do", bool(crew.property("asks")), rows()[-3:])
        click("allow")
        idle()
        check("it may change the folder of Pit Crew, as chosen", (folder / "by-extension.txt").exists(), rows()[-3:])
        talk = crew.property("current")
        click("extensionsRow")
        reach("turn")
        idle()
        check("switched off, in the same conversation", not items("turn")[0].property("on") and crew.property("current") == talk, said)
        send_to = lambda text: (click("extensionsRow"), send(text), idle(), click("extensionsRow"))   # noqa: E731
        send_to("Good day")
        check("then the model does not know it", "pretend__" not in json.dumps(model.seen[-1][2].get("tools")), rows()[-2:])
        reach("turn")
        idle()
        send_to("Good day")
        check("and switched on it does", "pretend__" in json.dumps(model.seen[-1][2].get("tools")), rows()[-2:])
        reach("addon")
        check("its page shows what it can do", len(items("tool")) == 7 and [i.property("text") for i in items("value")] == ["", ""], len(items("tool")))
        reach("write")
        reach("work")
        reach("check")
        idle()
        kept = json.loads(store.read_text())[0]
        check("a change is kept, the keys too", kept["folders"][0]["write"] and not kept["work"] and pretend.Keys.kept.get("extension:pretend:TOKEN") == "s3cret", (kept, said))
        own = Path(assistant.state_folder()) / "extensions" / "pretend"
        check("it has a folder of its own", own.is_dir())
        server.rename(away / "gone.py")
        click("extensionsRow")
        key(K.Key_N, "\x0e", Qt.KeyboardModifier.ControlModifier)
        send("Good day")
        idle()
        check("one that stops working is told, and the conversation goes on", any("Pretend does not work" in s for s in said) and rows()[-1]["text"].startswith("Hello from"), (said[-2:], rows()[-1]))
        click("extensionsRow")
        check("and it shows in the list", crew.addons.property("list")[0]["wrong"], crew.addons.property("list"))
        picture("extension-wrong")
        reach("addon")
        reach("removeAddon")
        pump(0.5)
        check("removing asks first", len(items("yes")) == 1)
        items("yes")[0].forceActiveFocus()
        key(K.Key_Return, "\r")
        idle()
        pump(1)
        check("then it is gone, with its keys and folder", not items("addon") and list(pretend.Keys.kept) == ["openrouter"] and not own.exists() and json.loads(store.read_text()) == [], (pretend.Keys.kept, own.exists()))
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
        except EngineError:
            got = "refused"
        check("a model that costs money is not let through", got == "refused" and not any(b for _, _, b in model.seen[before:]), got)
        crew.useFolder(str(Path.home()))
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

    class Real(Engine):
        def __init__(self, *args, **more):
            super().__init__(*args, goose=goose, **more)
    assistant.Crew.engine_class, assistant.Crew.url = Real, model.start()
    assistant.Crew._open = lambda self, what: opened.append(what)
    crew = assistant.Crew()
assistant.main(crew)
os._exit(bool(failed))

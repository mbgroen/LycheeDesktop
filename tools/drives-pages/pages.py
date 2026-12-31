"""Uses the app Drives with a pretend mouse and keyboard and pretend disks; run by
tools/drives-pages-test.sh.

    python3 pages.py <lychee folder> <folder for the pictures> mouse|keys|check|crypt|image|parts|dark|largest|<language>
"""
import os
import subprocess
import sys
import time
import traceback
from pathlib import Path

out, part = sys.argv[2], sys.argv[3]
sys.path.insert(0, str(Path(__file__).resolve().parent))
from pretend import DISKS, Pretend, PretendImage, drives   # noqa: E402
from PySide6.QtCore import QCoreApplication, QEvent, QObject, QPointF, Qt   # noqa: E402
from PySide6.QtGui import QFocusEvent, QKeyEvent, QMouseEvent   # noqa: E402

started = []
drives.subprocess = type("Pretend", (), {"Popen": lambda *a, **k: started.append(a[0]), "DEVNULL": None})
K = Qt.Key
failed = 0


def check(what, got, wanted=True):
    global failed
    ok = got == wanted
    failed += not ok
    print(("ok   " if ok else "FAIL ") + what + ("" if ok else f": {got!r}, not {wanted!r}"))


def walk(app, engine):
    win, model = engine.rootObjects()[0], engine._context["drives"]
    said = []
    model.failed.connect(said.append)
    model.done.connect(lambda _what, text: said.append(text))

    def pump(seconds=0.2, until=lambda: False):
        end = time.time() + seconds
        while time.time() < end and not until():
            app.processEvents()
            time.sleep(0.005)

    def idle():
        pump(5, lambda: not model.property("busy"))
        pump(0.4)

    def key(k, text=""):
        for kind in (QEvent.Type.KeyPress, QEvent.Type.KeyRelease):
            QCoreApplication.sendEvent(win, QKeyEvent(kind, k, Qt.KeyboardModifier.NoModifier, text))
        pump(0.08)

    def write(text):
        for c in text:
            key(K(ord(c.upper())), c)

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
        low = item.mapToScene(QPointF(0, 0)).y() + item.height() - (win.height() - 100)      # a message can lie over the bottom
        scroll = win.findChild(QObject, "page")
        high = item.mapToScene(QPointF(0, 0)).y() - 110      # under the title
        inside = item.mapToScene(QPointF(0, 0)).x() > 330 and scroll and scroll.property("contentY") > 0
        low = low if low > 0 else high if inside and high < 0 else 0
        if low and scroll:                   # scrolled into sight, as a person would
            scroll.setProperty("contentY", scroll.property("contentY") + low)
            pump(0.2)
        at = item.mapToScene(QPointF(item.width() / 2, item.height() / 2))
        for kind, held in ((QEvent.Type.MouseButtonPress, Qt.MouseButton.LeftButton), (QEvent.Type.MouseButtonRelease, Qt.MouseButton.NoButton)):
            QCoreApplication.sendEvent(win, QMouseEvent(kind, at, win.mapToGlobal(at), Qt.MouseButton.LeftButton, held, Qt.KeyboardModifier.NoModifier))
        pump()

    def focus():
        item = win.activeFocusItem()
        return item.objectName() if item else ""

    def texts():
        found, todo = [], [win.contentItem()]
        while todo:
            item = todo.pop()
            if item.isVisible():
                found.append(str(item.property("text")))
                todo += item.childItems()
        return found

    words = texts                            # mouse() has one of its own

    def picture(name):
        pump(0.6)
        subprocess.run(["grim", f"{out}/drives-{name}.png"])

    def mouse():
        check("the drives you can take out come first, then the system",
              [d["device"] for d in model.property("disks")], ["/dev/sda", "/dev/sdb", "/dev/mmcblk0", "/dev/sdc", "/dev/nvme0n1"])
        for device, buttons in (("/dev/mmcblk0", 0), ("/dev/nvme0n1", 0), ("/dev/sdb", 1)):
            click("disk-" + device)
            check(f"{device}: buttons only on a drive the system does not use",
                  [len(items(n)) for n in ("eject", "format", "check")] + [len(items("open")) > 0, len(items("rename")) > 0], [buttons] * 3 + [bool(buttons)] * 2)
            picture(device[5:])
        click("disk-/dev/sdc")
        check("/dev/sdc: a built-in disk can be checked, formatted and renamed, not ejected",
              [len(items(n)) for n in ("eject", "check", "format", "rename", "open")], [0, 1, 1, 1, 1])
        picture("sdc")
        # the technical things are tucked away
        def texts():
            found, todo = [], [win.contentItem()]
            while todo:
                item = todo.pop()
                if item.isVisible():
                    found.append(str(item.property("text")))
                    todo += item.childItems()
            return " | ".join(found)
        click("disk-/dev/sdb")
        check("no device, file system or folder until you ask", [t in texts() for t in ("/dev/sdb", "·  ext4", "/media/")], [False] * 3)     # (why a size cannot be changed does name it)
        check("the name and the room come first", ("Backup, Photos" in texts(), "283.0 GB free of 500.0 GB" in texts()), (True, True))
        click("details")
        check("Details shows them", [t in texts() for t in ("/dev/sdb", "ext4", "/media/", "Example Portable SSD", "Temperature: 34")], [True] * 5)
        picture("details")
        click("disk-/dev/nvme0n1")
        check("a disk that may fail says so without Details", ("may fail soon" in texts(), "Temperature" in texts()), (True, False))
        click("disk-/dev/sda")
        check("one thing on it: every button once", [len(items(n)) for n in ("open", "rename", "eject", "format")], [1] * 4)
        click("rename")
        check("renaming it opens the field", (focus(), items("nameField")[0].property("text")), ("nameField", "HOLIDAY"))
        key(K.Key_Escape)
        check("and Escape goes back to the button", (focus(), len(items("nameField"))), ("rename", 0))
        click("disk-/dev/sdb")
        click("open", 1)
        idle()
        check("Open is for the second partition", started[-1][0], "nemo")
        # a new name
        click("rename")
        check("the name is in the field, ready to be replaced", (focus(), items("nameField")[0].property("text")), ("nameField", "Backup"))
        write("Films")
        picture("rename")
        click("saveName")
        idle()
        check("renamed", (Pretend.log[-1], DISKS[2]["children"][0]["label"], len(items("nameField"))), (("rename", "/dev/sdb|1", "/sdb1", "Films"), "Films", 0))
        check("and it says so", said[-1], "The name is changed.")
        click("rename")
        Pretend.problem = "busy"
        write("Other")
        click("saveName")
        idle()
        check("a file is open on it: it says so, and the field stays", (said[-1].startswith("A file or folder"), len(items("nameField"))), (True, 1))
        # another disk closes what was open
        click("disk-/dev/sda")
        click("disk-/dev/sdb")
        check("choosing another disk closes the field", len(items("nameField")), 0)
        # formatting
        before = len(Pretend.log)
        click("disk-/dev/sda")
        click("format")
        check("Format opens a form and does nothing yet", (len(items("erase")), len(Pretend.log)), (1, before))
        texts, todo = [], [win.contentItem()]
        while todo:
            item = todo.pop()
            if item.isVisible():
                texts.append(str(item.property("text")))
                todo += item.childItems()
        check("it names the maker, the size and what is on it",
              ("Erase HOLIDAY, Example USB stick (32.0 GB)?" in texts, any(t.startswith("On it now: HOLIDAY (32.0 GB).") for t in texts)), (True, True))
        picture("format")
        click("newName")
        write("NEW")
        Pretend.slow = 1
        click("erase")
        win.close()
        pump()
        check("the window stays open while it formats", win.isVisible())
        click("eject")
        idle()
        check("formatted once, and nothing else meanwhile", Pretend.log[before:], [("format", "/dev/sda|1", "exfat", "NEW")])
        check("the form is closed", len(items("erase")), 0)
        # taken out
        Pretend.slow = 0
        click("eject")
        idle()
        check("ejected: it stays in the list, with only one button",
              (said[-1], [len(items(n)) for n in ("disk-/dev/sda", "again", "eject", "format", "open", "details")]), ("You can take the drive out.", [1, 1, 0, 0, 0, 0]))
        check("and says so", ("Ejected" in words(), any("switched off" in t for t in words()), any("Nothing on it" in t for t in words())), (True, True, False))
        picture("ejected")
        Pretend.slow = 1
        click("again")
        check("it says that it is busy", any(t.startswith("Connecting") for t in words()))
        click("again")
        idle()
        Pretend.slow = 0
        check("connected again, once, and still the chosen one",
              (said[-1], Pretend.log.count(("again", "usb3-port1")), [len(items(n)) for n in ("disk-/dev/sda", "again", "eject", "format")]),
              ("The drive is connected again.", 1, [1, 0, 1, 1]))
        click("eject")
        idle()
        Pretend.out = None
        click("again")
        idle()
        check("taken out meanwhile: it says so and leaves the list", (said[-1][:32], len(items("disk-/dev/sda"))), ("The Pi does not find the drive. ", 0))
        click("format")
        DISKS[:] = [d for d in DISKS if d["path"] != "/dev/sdb"]
        Pretend.changed()
        pump(1.5)
        check("pulled out with the form open: the form is gone", (len(items("erase")), len(items("disk-/dev/sdb"))), (0, 0))
        picture("none")
        click("plugged")
        check("the button goes to Settings", started[-1][-2:], ["--defaults", "--plugged"])

    def checking():
        def results():
            return [i.property("text") for i in items("result")]
        click("disk-/dev/sda")
        click("check")
        idle()
        check("nothing wrong: it says so, and offers nothing", (said[-1], results(), len(items("repair"))), ("No errors found.", ["No errors found."], 0))
        click("disk-/dev/sdb")
        check("another disk shows nothing of it", results(), [])
        Pretend.states = {"/sdb1": "errors", "/sdb2": "unsure"}
        Pretend.slow = 1
        click("check")
        win.close()
        pump()
        check("the window stays open while it checks", win.isVisible())
        click("eject")
        idle()
        Pretend.slow = 0
        check("checked once, and nothing else meanwhile", Pretend.log[1:], [("check", "/dev/sdb|1")])
        check("each part has its result", results(), ["Backup: Errors found.", "Photos: The check could not be finished."])
        check("and can be repaired", len(items("repair")), 2)
        picture("check")
        click("repair")
        check("Repair asks first, with the keyboard on Cancel", (len(items("yesRepair")), focus(), len(Pretend.log)), (1, "noRepair", 2))
        check("it names the part, the maker and the size", [i for i in texts() if i.startswith("Repair ")], ["Repair Backup, Example Portable SSD (500.0 GB)?"])
        picture("repair")
        key(K.Key_Escape)
        check("Escape goes back", (len(items("yesRepair")), focus(), len(Pretend.log)), (0, "repair", 2))
        click("repair")
        click("yesRepair")
        idle()
        check("repaired: only that part", (Pretend.log[-1], results()), (("repair", "/dev/sdb|1", "/sdb1"), ["Backup: Repaired. There are no errors any more.", "Photos: The check could not be finished."]))
        check("the keyboard is on Check", focus(), "check")
        Pretend.problem = "busy"
        click("repair")
        click("yesRepair")
        idle()
        check("a file is open on it: it says so, and nothing is lost", (said[-1].startswith("A file or folder"), len(results())), (True, 2))
        Pretend.mends = False
        click("yesRepair")
        idle()
        check("not everything repaired: it says so, and does not offer it again", (results()[1], len(items("repair"))), ("Photos: Not everything could be repaired.", 0))
        picture("repaired")
        click("rename")
        write("Films")
        click("saveName")
        idle()
        check("after another change the old result is gone", results(), [])
        Pretend.states = {"/sdb1": "locked", "/sdb2": "unknown"}
        click("check")
        idle()
        check("what cannot be checked is said plainly", (said[-1], results(), any("(exfat)" in t for t in texts()), len(items("repair"))),
              ("The Pi cannot check this drive.", ["Films: Not checked.", "Photos: Not checked."], True, 0))
        picture("unchecked")
        DISKS[:] = [d for d in DISKS if d["path"] != "/dev/sdb"]
        Pretend.changed()
        pump(1.5)
        check("pulled out: the result is gone", (results(), dict(model.property("checked"))), ([], {}))

    def crypt():
        click("disk-/dev/sda")
        check("a normal drive has nothing to lock", (len(items("lock")), len(items("unlock"))), (0, 0))
        click("format")
        check("no password asked at first", len(items("secret")), 0)
        click("encrypt")
        check("with encryption the kind is no choice any more", (len(items("kinds")), len(items("secret")), len(items("secretAgain"))), (0, 1, 1))
        before = len(Pretend.log)
        click("secret")
        write("lychee")
        click("erase")
        check("a short password: it says so, and nothing is erased", (items("problem")[0].property("text"), len(Pretend.log), focus()), ("Use a password of at least 8 characters.", before, "secret"))
        write("lychee123")
        key(K.Key_Return)
        check("Enter goes to the second field", focus(), "secretAgain")
        write("lychee124")
        click("erase")
        check("two different ones: nothing is erased", (items("problem")[0].property("text"), len(Pretend.log)), ("The two passwords are not the same.", before))
        picture("encrypt")
        check("a password is never readable", ["ych" in i.property("displayText") for i in items("secret") + items("secretAgain")], [False, False])
        check("and the second is ready to type again", focus(), "secretAgain")
        write("lychee123")
        click("newName")
        write("DIARY")
        click("erase")
        idle()
        check("then it is made, always as ext4", Pretend.log[-1], ("format", "/dev/sda|1", "ext4", "DIARY", "lychee123"))
        click("format")
        click("encrypt")
        check("the passwords are gone from the form", [i.property("text") for i in items("secret") + items("secretAgain")], ["", ""])
        key(K.Key_Escape)
        click("lock")
        idle()
        check("Lock closes it", (Pretend.log[-1][0], len(items("lock")), len(items("open")), len(items("unlock")), said[-1]),
              ("lock", 0, 0, 1, "The drive is locked. It opens only with its password."))
        picture("locked")
        click("unlock")
        check("Open asks for the password", focus(), "password")
        key(K.Key_Return)
        check("an empty one does nothing", Pretend.log[-1][0], "lock")
        write("wrong")
        picture("unlock")
        key(K.Key_Return)
        idle()
        check("a wrong one: it says so, ready to type again", (said[-1], focus(), len(started)), ("That password is not right.", "password", 0))
        write("lychee123")
        key(K.Key_Return)
        idle()
        check("the right one: the files open", (started[-1], len(items("password")), len(items("lock"))), (["nemo", "/media/pi/Diary"], 0, 1))
        click("lock")
        idle()
        click("unlock")
        check("and the password is not kept", items("password")[0].property("text"), "")
        write("lychee")
        key(K.Key_Escape)
        check("Escape closes the field, back to the button", (focus(), len(items("password"))), ("unlock", 0))

    def image():
        asked = []
        model._window.open = lambda *what: asked.append(what)
        def choose(name):
            click("image")
            model._chosen("/home/pi/" + name)
            idle()
        click("disk-/dev/sdc")
        check("not for a built-in disk", len(items("image")), 0)
        click("disk-/dev/sda")
        for name, says in (("notimage", "This file is not an image"), ("toobig", "The image is bigger"), ("damaged", "The file is damaged"), ("ondrive", "The image is on this drive")):
            choose(name)
            check(f"{name}: it says so, and asks nothing", (said[-1].startswith(says), len(items("yesImage")), Pretend.log), (True, 0, []))
        check("the file window was asked", len(asked), 4)
        PretendImage.pace = 0.2
        click("image")
        model._chosen("/home/pi/lychee.img.xz")
        pump(1)
        check("it looks at the file, with a way to stop", (items("step")[0].property("text")[:21], len(items("stop")), len(items("yesImage"))), ("Looking at the file… 5"[:21], 1, 0))
        click("stop")
        idle()
        check("stopped: nothing is said, nothing happened", (len(said), len(items("stop")), Pretend.log), (4, 0, []))
        PretendImage.pace = 0
        choose("lychee.img.xz")
        check("a good one: the question, and still nothing written", (items("imageName")[0].property("text"), len(items("yesImage")), Pretend.log), ("lychee.img.xz (3.0 GB)", 1, []))
        check("it names the maker, the size and what is on it", ("Erase HOLIDAY, Example USB stick (32.0 GB)?" in texts(), any(t.startswith("On it now: HOLIDAY (32.0 GB).") for t in texts())), (True, True))
        picture("image")
        click("disk-/dev/sdb")
        check("another drive does not get the question", len(items("yesImage")), 0)
        click("disk-/dev/sda")
        click("noImage")
        check("Cancel: gone, and nothing written", (len(items("yesImage")), focus(), Pretend.log), (0, "image", []))
        choose("lychee.img.xz")
        Pretend.problem = "cancelled"
        click("yesImage")
        idle()
        check("no password given: nothing is said, and you can try again", (len(said), len(items("yesImage")), Pretend.log), (4, 1, []))
        Pretend.pace = 0.2
        click("yesImage")
        win.close()
        pump(1)
        check("the window stays open while it writes", win.isVisible())
        check("and it tells how far it is", items("step")[0].property("text").startswith("Writing… "), True)
        picture("writing")
        click("stop")
        idle()
        check("stopped halfway: it says what that means", (said[-1].startswith("Stopped. The drive cannot be used now"), len(items("yesImage"))), (True, 0))
        Pretend.pace = 0
        choose("lychee.img.xz")
        click("yesImage")
        idle()
        check("written, once", (Pretend.log[-1], said[-1]), (("write", "/dev/sda|1", "lychee.img.xz"), "The image is written and compared. You can eject the drive."))
        pump(1)
        check("and you see what is on it now", "bootfs" in texts(), True)
        choose("lychee.img.xz")
        DISKS[:] = [d for d in DISKS if d["path"] != "/dev/sda"]
        Pretend.changed()
        pump(1.5)
        check("pulled out: the question is gone", (len(items("yesImage")), dict(model.property("image"))), (0, {}))

    def parts():
        gb = 1024 ** 3
        sdb = next(d for d in DISKS if d["path"] == "/dev/sdb")
        pieces = lambda: [i.property("text") for i in items("piece")]
        did = lambda: [e for e in Pretend.log if e[0] != "look"]
        def size(text):
            items("size")[0].forceActiveFocus()
            items("size")[0].setProperty("text", text)
            key(K.Key_Return)
        click("disk-/dev/mmcblk0")
        check("not for the disk of the system", len(items("remove")), 0)
        click("disk-/dev/nvme0n1")
        check("not for a disk the system uses", len(items("remove")), 0)
        # straight from the list of the drive
        click("disk-/dev/sda")
        check("one exFAT partition: it is in the list too, and can only be removed", (pieces(), [len(items(n)) for n in ("resize", "remove", "add", "open")]), (["HOLIDAY"], [0, 1, 0, 1]))
        click("disk-/dev/sdb")
        check("in the list: the size only of ext4, removing for each", [len(items(n)) for n in ("resize", "remove", "add", "open")], [1, 2, 0, 2])
        picture("list")
        click("remove", 1)
        check("Remove asks at once, and the list stays", (len(items("yesRemove")), pieces(), focus(), len(items("open"))), (1, ["Backup", "Photos"], "noPart", 0))
        below = lambda name, i: items(name)[0].mapToScene(QPointF(0, 0)).y() > items("piece")[i].mapToScene(QPointF(0, 0)).y()
        check("no gap between the lines while it is open", items("piece")[1].mapToScene(QPointF(0, 0)).y() - items("piece")[0].mapToScene(QPointF(0, 0)).y() < 100, True)
        check("the question is under its own line", below("yesRemove", 1), True)
        picture("direct")
        key(K.Key_Escape)
        check("Escape goes back to the list", ([len(items(n)) for n in ("yesRemove", "open")], focus()), ([0, 2], "remove"))
        Pretend.problem = "busy"
        click("resize")
        idle()
        check("looking fails: it says so, and the list is back", (said[-1][:18], [len(items(n)) for n in ("yesResize", "open")]), ("A file or folder o", [0, 2]))
        click("resize")
        idle()
        check("Change size opens when the limits are known, between the two lines", (len(items("yesResize")), pieces(), below("yesResize", 0), below("yesResize", 1)), (1, ["Backup", "Photos"], True, False))
        size("300")
        click("yesResize")
        idle()
        check("changed, once, and back to the list with the empty space in it",
              (did(), [len(items(n)) for n in ("yesResize", "open", "add")]), ([("resize", "/dev/sdb|1", f"/sdb1|0|{380 * gb}", 300 * gb)], [0, 2, 1]))
        picture("room")
        click("add")
        check("New partition: all of the empty space is proposed", (items("size")[0].property("text"), pieces()), ("80.0", ["Backup", "Empty space", "Photos"]))
        click("noPart")
        check("Cancel: the list again", [len(items(n)) for n in ("yesAdd", "add", "open")], [0, 1, 2])
        sdb["children"][0].update(size=380 * gb, fsavail=380 * gb - sdb["children"][0]["fsused"])
        Pretend.log.clear()
        Pretend.changed()
        pump(1.5)
        # all of it together
        check("the list shows both", (pieces(), len(items("format"))), (["Backup", "Photos"], 1))
        check("the size only of ext4", (len(items("resize")), len(items("remove")), len(items("add"))), (1, 2, 0))
        # smaller
        click("resize")
        idle()
        check("it looks first, and tells the limits", (items("limits")[0].property("text")[:27], did()), ("From 137.0 GB to 380.0 GB. "[:27], []))
        check("the question names the partition, the drive and the size",
              "Change the size of Backup (380.0 GB) on Backup, Photos, Example Portable SSD (500.0 GB)?" in texts(), True)
        check("the keyboard is on Cancel", focus(), "noPart")
        click("yesResize")
        idle()
        check("the same size: nothing happens", did(), [])
        size("5")
        check("too small becomes the smallest", items("size")[0].property("text"), "137.0")
        size("nonsense")
        check("nonsense changes nothing", items("size")[0].property("text"), "137.0")
        size("300")
        picture("resize")
        click("yesResize")
        idle()
        check("smaller, once", did(), [("resize", "/dev/sdb|1", f"/sdb1|0|{380 * gb}", 300 * gb)])
        check("the empty space is where it was", (pieces(), said[-1]), (["Backup", "Empty space", "Photos"], "The size is changed."))
        # a new one
        click("add")
        check("all of it is proposed", items("size")[0].property("text"), "80.0")
        items("sizeSlider")[0].forceActiveFocus()
        for _ in range(3):
            key(K.Key_Left)
        check("the slider with the keyboard", items("size")[0].property("text"), "68.0")
        size("50")
        items("partName")[0].forceActiveFocus()
        write("music")
        picture("add")
        click("yesAdd")
        idle()
        check("made, once, in that place", (did()[1:], pieces()), ([("add", "/dev/sdb|1", 300 * gb, 50 * gb, "exfat", "music")], ["Backup", "music", "Empty space", "Photos"]))
        click("add")
        items("partName")[0].forceActiveFocus()
        items("partName")[0].setProperty("text", "a/b")
        click("yesAdd")
        idle()
        check("a wrong name: it says so, the form stays", (said[-1][:27], len(items("yesAdd")), len(did())), ("This name cannot be used on", 1, 2))
        key(K.Key_Escape)
        check("Escape closes only the form", (len(items("yesAdd")), len(pieces()), focus()), (0, 4, "add"))
        # removing
        click("remove", 1)
        check("the question names it", "Remove music (50.0 GB) from Backup, Photos, music, Example Portable SSD (500.0 GB)?" in texts(), True)
        check("the keyboard is on Cancel", focus(), "noPart")
        picture("remove")
        click("noPart")
        check("Cancel: nothing", (len(did()), len(items("yesRemove"))), (2, 0))
        click("remove", 1)
        Pretend.problem = "busy"
        click("yesRemove")
        idle()
        check("something open: it says so, nothing removed", (said[-1][:18], len(did()), len(pieces())), ("A file or folder o", 2, 4))
        Pretend.slow = 0.6
        click("yesRemove")
        win.close()
        check("the window stays open while it works", win.isVisible())
        idle()
        Pretend.slow = 0
        check("removed, only that one", (did()[2:], pieces()), ([("remove", "/dev/sdb|1", f"/sdb7|{300 * gb}|{50 * gb}")], ["Backup", "Empty space", "Photos"]))
        # a partition becomes smaller elsewhere while its form is open
        click("resize")
        idle()
        sdb["children"][0]["size"] -= gb
        Pretend.changed()
        pump(1.5)
        check("divided in another way: the form closes", len(items("yesResize")), 0)
        # another partition while the question is open
        click("remove", 1)
        DISKS[DISKS.index(sdb)] = {**sdb, "children": sdb["children"][:1]}
        Pretend.changed()
        pump(1.5)
        check("the partition is gone: so is its question", len(items("yesRemove")), 0)
        Pretend.old = "old"
        Pretend.changed()
        pump(1.5)
        check("divided in an old way: nothing to change", (len(items("remove")), len(items("add")), any("The Pi leaves those alone" in t for t in texts())), (0, 0, True))
        click("disk-/dev/sda")
        check("another drive: nothing is open", (len(items("noPart")), pieces()), (0, ["HOLIDAY"]))

    def keys():
        for _ in range(12):
            key(K.Key_Tab)
            if focus().startswith("disk-"):
                break
        check("Tab goes to the disks", focus(), "disk-/dev/sda")
        key(K.Key_Down)
        check("Down chooses the next one", (focus(), win.property("device")), ("disk-/dev/sdb", "/dev/sdb"))
        seen = []
        for _ in range(14):
            key(K.Key_Tab)
            seen.append(focus())
        check("Tab goes along the buttons", [s for s in seen if s], ["plugged", "helpButton", "eject", "check", "image", "format", "rename", "resize", "remove", "open", "rename", "remove", "open", "details"])
        for _ in range(20):
            if focus() == "rename":
                break
            key(K.Key_Tab)
        key(K.Key_Return)
        check("Enter opens the name", focus(), "nameField")
        key(K.Key_Escape)
        check("Escape closes it, back to the button", (focus(), len(items("nameField"))), ("rename", 0))
        key(K.Key_Return)
        write("Zee")
        key(K.Key_Return)
        idle()
        check("Enter saves", Pretend.log[-1][0], "rename")
        for _ in range(20):
            if focus() == "format":
                break
            key(K.Key_Tab)
        key(K.Key_Space)
        check("Format puts the keyboard in the form", focus(), "kinds")
        key(K.Key_Right)
        key(K.Key_Right)
        key(K.Key_Tab)
        check("then the name", focus(), "newName")
        key(K.Key_Escape)
        check("Escape closes the form", (focus(), len(items("erase"))), ("format", 0))

    # A screen without a keyboard never makes a window active: do that here
    QCoreApplication.sendEvent(win, QFocusEvent(QEvent.Type.FocusIn))
    pump(1.5)
    if part == "mouse":
        mouse()
    elif part == "keys":
        keys()
    elif part == "check":
        checking()
    elif part == "crypt":
        crypt()
    elif part == "image":
        image()
    elif part == "parts":
        parts()
    else:
        if part == "largest":
            win.setWidth(840)
            win.setHeight(540)
        click("disk-/dev/sdb")
        picture(part)
        click("format")
        picture(part + "-format")
        key(K.Key_Escape)
        Pretend.states = {"/sdb1": "errors", "/sdb2": "unsure"}
        click("check")
        idle()
        picture(part + "-check")
        click("repair")
        picture(part + "-repair")
        click("disk-/dev/sda")
        click("format")
        click("encrypt")
        click("erase")
        picture(part + "-encrypt")
        key(K.Key_Escape)
        Pretend().lock("/dev/sda|1", "/sda1")
        Pretend.changed()
        pump(1.5)
        click("unlock")
        picture(part + "-unlock")
        key(K.Key_Escape)
        model._window_of = "/dev/sda|1"
        model._chosen("/home/pi/lychee-desktop-3.17.0-arm64.img.zst")
        idle()
        picture(part + "-image")
        click("noImage")
        click("disk-/dev/sdb")
        picture(part + "-parts")
        click("resize")
        idle()
        picture(part + "-resize")


def run(app, engine):
    try:
        walk(app, engine)
        print(f"     {part}: " + (f"{failed} failed" if failed else "all good"), flush=True)
    except Exception:
        print(f"FAIL {part}: " + traceback.format_exc(), flush=True)
    os._exit(0)


drives.run_app = run
drives.main()

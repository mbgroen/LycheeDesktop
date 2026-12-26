"""Walks through Settings with mouse and keyboard events; run by tools/settings-nav-test.sh.

    python3 nav.py <lychee folder> <folder for the pictures> mouse|pieces|keys|search|largest|laptop
"""
import os
import subprocess
import sys
import time
import traceback
from pathlib import Path

code, out, part = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
sys.path[:0] = [str(code / "apps/settings"), str(code / "apps/common")]
sys.argv = ["settings.py"]
if part == "laptop":      # a pretend one, asked for a piece of a page that only a Pi has
    os.environ["LYCHEE_COMPUTER"] = "laptop"
    sys.argv.append("--performance")
import settings  # noqa: E402
from PySide6.QtCore import Q_ARG, QCoreApplication, QEvent, QMetaObject, QPointF, Qt  # noqa: E402
from PySide6.QtGui import QFocusEvent, QKeyEvent, QMouseEvent  # noqa: E402

K = Qt.Key
OLD = {"firewall": "access", "shortcuts": "input", "system": "users", "performance": "boot"}     # pages until 2.0.0-rc.13
failed = 0


def check(what, got, wanted=True):
    global failed
    ok = got == wanted
    failed += not ok
    print(("ok   " if ok else "FAIL ") + what + ("" if ok else f": {got!r}, not {wanted!r}"))


def walk(app, engine):
    win = engine.rootObjects()[0]

    def pump(seconds=0.15):
        end = time.time() + seconds
        while time.time() < end:
            app.processEvents()
            time.sleep(0.005)

    def key(k, text="", mod=Qt.KeyboardModifier.NoModifier):
        for kind in (QEvent.Type.KeyPress, QEvent.Type.KeyRelease):
            QCoreApplication.sendEvent(win, QKeyEvent(kind, k, mod, text))
        pump(0.08)

    def write(text):
        for c in text:
            key(K(ord(c.upper())), c)

    def items(name):
        found, todo = [], [win.contentItem()]
        while todo:
            item = todo.pop()
            if not item.isVisible():
                continue
            if item.objectName() == name:
                found.append(item)
            todo += item.childItems()
        return found

    def click(name):
        item = items(name)[0]
        at = item.mapToScene(QPointF(item.width() / 2, item.height() / 2))
        for kind, held in ((QEvent.Type.MouseButtonPress, Qt.MouseButton.LeftButton),
                           (QEvent.Type.MouseButtonRelease, Qt.MouseButton.NoButton)):
            QCoreApplication.sendEvent(win, QMouseEvent(kind, at, win.mapToGlobal(at), Qt.MouseButton.LeftButton,
                                                        held, Qt.KeyboardModifier.NoModifier))
        pump()

    def focus():
        item = win.activeFocusItem()
        return item.objectName() if item else ""

    def page():
        return win.property("page")

    def picture(name):
        pump(1)
        p = subprocess.Popen(["grim", f"{out}/nav-{name}.png"])
        while p.poll() is None:
            pump(0.05)

    def mouse(keys):
        check("each page opens by its name", [settings.start_page(["settings.py", "--" + k]) for k in keys], keys)
        check("a piece of a page opens by its own name, as when it was a page",
              [(settings.start_page(["x", "--" + k]), settings.start_part(["x", "--" + k])) for k in OLD], [(p, k) for k, p in OLD.items()])
        check("no name or an unknown one gives the overview", [settings.start_page(["x"]), settings.start_page(["x", "--no"])], ["", ""])
        check("starts in the overview, in the search field", (page(), focus()), ("", "search"))
        check("the overview has every page once", [len(items("page-" + k)) for k in keys], [1] * len(keys))
        picture("overview")

        bad = []
        for k in keys:
            click("page-" + k)
            loader = items("loader")[0]
            if page() != k or not loader.childItems():
                bad.append(k)
            click("back")
            if page() != "":
                bad.append("back from " + k)
        check("every page opens with a click, and so does the way back", bad, [])

        # The groups next to a page
        click("page-sound")
        check("all groups are next to a page, and only the open one shows its pages",
              (len(items("group-0")), [k for k in keys if items("page-" + k)]), (1, ["sound", "users", "power", "accessibility"]))
        click("group-3")
        check("a click on a group opens its first page", (page(), [len(items("page-" + k)) for k in ("bluetooth", "input", "printers")]), ("bluetooth", [1, 1, 1]))
        click("page-power")
        check("a group with one page is that page", (page(), items("page-input")), ("power", []))
        click("back")

    def pieces():
        # Pages of their own until 2.0.0-rc.13
        bad = []
        for k, owner in OLD.items():
            if k == "performance" and not settings.computer()["pi"]:
                continue
            QMetaObject.invokeMethod(win, "openByKey", Q_ARG("QVariant", k), Q_ARG("QVariant", False))
            pump(1.5)
            loader = items("loader")[0]
            place = items("part-" + k)
            y = place[0].mapToItem(loader, QPointF(0, 0)).y() if place else -1
            if page() != owner or not 0 <= y < loader.height() - 60:
                bad.append((k, page(), y))
            picture("part-" + k)
            click("back")
        check("each piece is in view when it is opened", bad, [])

    def arrows(keys):
        # The keyboard: Tab to the pages, then the arrow keys
        key(K.Key_Tab)
        check("Tab goes from the search field to the pages", focus(), "page-" + keys[0])
        key(K.Key_Backtab)
        check("Shift+Tab goes back", focus(), "search")
        key(K.Key_Down)
        check("Down goes from the search field to the first page", focus(), "page-" + keys[0])
        columns = [settings.PAGES.index(k) for k in ("network", "sound")]
        key(K.Key_Right)
        seen = [focus()]
        key(K.Key_Right)
        seen.append(focus())
        check("Right goes to the next group", seen, ["page-" + keys[i] for i in columns])
        key(K.Key_Left)
        key(K.Key_Left)
        reached = {focus()}
        for column in range(3):
            steps = 0
            while steps < 12:
                before = focus()
                key(K.Key_Down)
                reached.add(focus())
                steps += 1
                if focus() == before:
                    break
            for _ in range(steps - 1):
                key(K.Key_Up)
            reached.add(focus())
            key(K.Key_Right)
            reached.add(focus())
        check("the arrow keys reach every page", sorted({"page-" + k for k in keys} - reached), [])

    def search(keys):
        key(K.Key_F, "", Qt.KeyboardModifier.ControlModifier)
        check("Ctrl+F goes to the search field", focus(), "search")
        write("password")
        found = [k for k in keys if items("page-" + k)]
        check("a search for password finds these pages", found, ["users", "power"])
        check("and the piece about logging in", len(items("page-system")), 1)
        picture("search")
        key(K.Key_Down)
        key(K.Key_Down)
        check("Down goes through what was found", focus(), "page-system")
        key(K.Key_Return)
        pump(0.5)
        check("Enter opens the page with that piece, and the keyboard is in it", (page(), focus() in ("page-users", "back", "search")), ("users", False))
        key(K.Key_Left, "", Qt.KeyboardModifier.AltModifier)
        key(K.Key_F, "", Qt.KeyboardModifier.ControlModifier)
        write("printing")
        key(K.Key_Down)
        key(K.Key_Return)
        check("Enter opens the page and the keyboard goes along", (page(), focus()), ("printers", "page-printers"))
        key(K.Key_Down)
        check("Down opens the first page of the next group", (page(), focus()), ("defaults", "page-defaults"))
        picture("page")
        key(K.Key_Up)
        check("Up goes back to the group before it", (page(), focus()), ("printers", "page-printers"))
        key(K.Key_Tab)
        check("the list is one stop for the Tab key", focus() not in ["page-" + k for k in keys] + ["back"])
        key(K.Key_Backtab)
        check("Shift+Tab goes back to the open page", focus(), "page-printers")
        key(K.Key_Backtab)
        check("before it is the button to all settings", focus(), "back")
        key(K.Key_Return)
        check("which goes back to the page you came from", (page(), focus()), ("", "page-printers"))
        key(K.Key_Return)
        key(K.Key_Left, "", Qt.KeyboardModifier.AltModifier)
        check("Alt+Left goes back too", (page(), focus()), ("", "page-printers"))
        key(K.Key_F, "", Qt.KeyboardModifier.ControlModifier)
        write("xyzxyz")
        check("a search without a result finds no page", [k for k in keys if items("page-" + k)], [])
        key(K.Key_Return)
        check("and Enter opens nothing", page(), "")
        key(K.Key_Escape)
        check("Escape empties the field", len([k for k in keys if items("page-" + k)]), len(keys))
        write("usb stick")
        check("a search finds the app Drives, and the page with what happens when you plug one in",
              ([k for k in keys if items("page-" + k)], len(items("page-app-drives"))), (["defaults"], 1))
        opened = []
        import defaults
        defaults.subprocess = type("Pretend", (), {"Popen": lambda *a, **k: opened.append(a[0][-1].rsplit("/", 1)[-1]), "DEVNULL": None})
        click("page-app-drives")
        check("which opens the app, not a page", (opened, page()), (["drives.py"], ""))
        key(K.Key_F, "", Qt.KeyboardModifier.ControlModifier)
        write("wifi")
        key(K.Key_Return)
        check("Enter in the field opens the first page found", (page(), focus()), ("network", "page-network"))
        key(K.Key_Left, "", Qt.KeyboardModifier.AltModifier)

    def largest():
        # The largest text, in the smallest window
        (Path.home() / ".config/lychee/text-size").write_text("1.5")
        win.setWidth(860)
        win.setHeight(560)
        pump(0.5)
        key(K.Key_F, "", Qt.KeyboardModifier.ControlModifier)
        key(K.Key_Down)
        picture("largest")
        for _ in range(30):
            key(K.Key_Down)
        item = win.activeFocusItem()
        y = item.mapToScene(QPointF(0, 0)).y()
        check("with the largest text the overview scrolls along", 0 < y and y + item.height() < win.height())
        key(K.Key_Return)
        picture("largest-page")
        QMetaObject.invokeMethod(win, "openByKey", Q_ARG("QVariant", "boot"), Q_ARG("QVariant", False))
        pump(1)
        item = items("page-boot")[0]
        y = item.mapToScene(QPointF(0, 0)).y()
        check("and the list next to a page shows the open one", 0 < y and y + item.height() < win.height())

    def laptop(keys):
        check("a piece this computer does not need opens the page it would be on", page(), "boot")
        click("back")
        check("every page is there", [k for k in keys if not items("page-" + k)], [])
        picture("laptop")

        def texts():
            found, todo = set(), [win.contentItem()]
            while todo:
                item = todo.pop()
                if item.isVisible():
                    found.add(item.property("text"))
                    todo += item.childItems()
            return found
        for key_, here, gone in (("boot", "Picture while starting", ("Try first", "Bootloader", "Extra hardware", "Performance", "Startup and speed", "Forget changes at restart")),
                                 ("input", "Tap to click", ("Mouse and touchpad",))):
            click("page-" + key_)
            pump(1)
            seen = texts()
            check(f"{key_}: only what a laptop has", (here in seen, [g for g in gone if g in seen]), (True, []))
            picture("laptop-" + key_)
            click("back")

    # A screen without a keyboard never makes a window active: do that here
    QCoreApplication.sendEvent(win, QFocusEvent(QEvent.Type.FocusIn))
    pump(1)
    keys = list(settings.PAGES)
    if part == "mouse":
        files = [p["file"] for c in settings.PAGE_LIST["categories"] for p in c["pages"]]
        check("every page in pages.json is there", [f for f in files if not (code / "apps/settings/qml" / f).is_file()], [])
    if part == "mouse":
        mouse(keys)
    elif part == "pieces":
        pieces()
    elif part == "keys":
        arrows(keys)
    elif part == "search":
        search(keys)
    elif part == "laptop":
        laptop(keys)
    else:
        largest()


def run(app, engine):
    # Ends at once, also after an error: a half finished Settings can wait forever
    try:
        walk(app, engine)
        print(f"     {part}: " + (f"{failed} failed" if failed else "all good"), flush=True)
    except Exception:
        print(f"FAIL {part}: " + traceback.format_exc(), flush=True)
    os._exit(1 if failed else 0)


settings.run_app = run
settings.main()

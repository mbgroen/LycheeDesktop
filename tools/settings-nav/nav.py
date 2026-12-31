"""Walks through Settings with mouse and keyboard events; run by tools/settings-nav-test.sh.

    python3 nav.py <lychee folder> <folder for the pictures> mouse|pieces|keys|search|largest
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

    def pretend_apps():
        """Apps that Settings opens are only noted."""
        import defaults
        opened = []
        defaults.subprocess = type("Pretend", (), {"Popen": lambda *a, **k: opened.append(a[0][-1].rsplit("/", 1)[-1]), "DEVNULL": None})
        return opened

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
        groups = settings.PAGE_LIST["categories"]
        single = [c["pages"][0]["key"] for c in groups if len(c["pages"]) == 1]
        check("all groups are in the list, closed", (len([i for i in range(len(groups)) if items(f"group-{i}")]), [k for k in keys if items("page-" + k)]),
              (len(groups) - len(single), single))
        pump(2)
        check("the overview says what this Pi is", "Lychee Desktop" in engine._context["overview"].state["about"])
        shown = [k for k in ("network", "bluetooth", "sound", "appearance", "access") if items("now-" + k)]
        check("and how things are set now", [k for k in shown if not items("now-" + k)[0].property("value")] + [k for k in ("network", "sound", "appearance", "access") if k not in shown], [])
        picture("overview")

        bad = []
        for i, c in enumerate(groups):
            for p in c["pages"]:
                k = p["key"]
                if k not in single:
                    click(f"group-{i}")
                click("page-" + k)
                if page() != k or not items("loader")[0].childItems():
                    bad.append(k)
                click("page-overview")
                if page() != "" or not items("facts"):
                    bad.append("back from " + k)
        check("every page opens with a click, and so does the way back", bad, [])

        bad = []
        for k in shown:
            click("now-" + k)
            if page() != k:
                bad.append(k)
            click("page-overview")
        check("a click on how something is set opens its page", bad, [])

        # What needs attention, with a pretend Pi
        import overview
        check("the updates are counted", overview.read_updates("Inst lychee-desktop [1] (2)\nInst bash\nConf bash\n"), (2, True))
        check("too little power, now or earlier, and too hot", [overview.read_power("throttled=" + x) for x in ("0x0", "0x50005", "0x50000", "0x4", "")],
              [("", False), ("now", False), ("earlier", False), ("", True), ("", False)])
        GB = overview.GB
        check("a disk that is almost full", [overview.nearly_full(*x) for x in ((2 * GB, 32 * GB), (20 * GB, 256 * GB), (4 * GB, 16 * GB))], [True, False, False])
        back_end = engine._context["overview"]
        back_end.refresh = lambda: None
        back_end._set(updates=0, power="", hot=False, full=False)
        pump()
        check("nothing needs attention when all is well", [k for k in ("power", "heat", "disk", "updates") if items("need-" + k)], [])
        back_end._set(updates=3, lychee=True, power="earlier", hot=True, temp=84, full=True)
        pump()
        check("and otherwise it says what", [k for k in ("power", "heat", "disk", "updates") if items("need-" + k)], ["power", "heat", "disk", "updates"])
        opened = pretend_apps()
        click("act-disk")
        picture("attention")
        QMetaObject.invokeMethod(items("act-updates")[0], "clicked")
        pump()
        check("the buttons open Drives and Market", opened, ["drives.py", "--updates"])

        # The groups next to a page
        click("page-sound")
        check("only the open group shows its pages", [k for k in keys if items("page-" + k)], single)
        click("group-3")
        check("a click on a group opens its first page", (page(), [len(items("page-" + k)) for k in ("bluetooth", "input", "printers")]), ("bluetooth", [1, 1, 1]))
        click("page-power")
        check("a group with one page is that page", (page(), items("page-input")), ("power", []))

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
        check("each piece is in view when it is opened", bad, [])

    def arrows(keys):
        # The keyboard: Tab to the list, then the arrow keys
        key(K.Key_Tab)
        check("Tab goes from the search field to the list", focus(), "page-overview")
        key(K.Key_Backtab)
        check("Shift+Tab goes back", focus(), "search")
        key(K.Key_Down)
        check("Down goes from the search field to the list", focus(), "page-overview")
        reached = []
        for _ in keys:
            key(K.Key_Down)
            reached.append(page() if focus() == "page-" + page() else focus())
        check("Down opens every page, one after another", reached, keys)
        key(K.Key_Down)
        check("and stops at the last one", page(), keys[-1])
        for _ in keys:
            key(K.Key_Up)
        check("Up goes back to the overview", (page(), focus()), ("", "page-overview"))
        pump(1)
        seen = []
        for _ in range(12):
            key(K.Key_Tab)
            seen.append(focus())
        check("Tab reaches what is on the overview", [k for k in ("network", "sound", "appearance", "access") if "now-" + k not in seen], [])
        while focus() != "now-sound":
            key(K.Key_Tab)
        key(K.Key_Return)
        check("Enter opens that page, and the keyboard goes along", (page(), focus()), ("sound", "page-sound"))
        key(K.Key_Up)
        check("Up goes on from there", page(), "access")
        key(K.Key_Tab)
        check("the list is one stop for the Tab key", focus() not in ["page-" + k for k in keys] + ["page-overview"])
        key(K.Key_Backtab)
        check("Shift+Tab goes back to the open page", focus(), "page-access")
        key(K.Key_Backtab)
        check("before it is the search field", focus(), "search")
        key(K.Key_Left, "", Qt.KeyboardModifier.AltModifier)
        check("Alt+Left goes to the overview", (page(), focus()), ("", "page-overview"))

    def search(keys):
        found = lambda: [k for k in keys if items("page-" + k)]
        find = lambda: key(K.Key_F, "", Qt.KeyboardModifier.ControlModifier)
        click("page-sound")
        find()
        check("Ctrl+F goes to the search field, and the page stays open", (page(), focus()), ("sound", "search"))
        write("password")
        check("a search for password finds these pages", found(), ["users", "power"])
        check("and the piece about logging in", len(items("page-system")), 1)
        check("instead of the list", items("page-overview"), [])
        picture("search")
        key(K.Key_Down)
        key(K.Key_Down)
        check("Down goes through what was found", focus(), "page-system")
        key(K.Key_Return)
        pump(0.5)
        check("Enter opens the page with that piece, and the keyboard is in it", (page(), focus() in ("page-users", "page-system", "search")), ("users", False))
        check("what was found stays, with the open one marked", [items("page-" + k)[0].property("chosen") for k in ("system", "users", "power")], [True, False, False])
        click("page-power")
        check("a click opens the next one", (page(), found()), ("power", ["users", "power"]))
        click("clear")
        check("the cross empties the field and shows the list, at the open page", (page(), focus(), len(items("page-power")), len(items("page-overview"))), ("power", "search", 1, 1))
        write("printing")
        key(K.Key_Return)
        check("Enter in the field opens the first page found, and the keyboard goes along", (page(), focus()), ("printers", "page-printers"))
        picture("page")
        key(K.Key_Escape)
        check("Escape shows the list again", (page(), focus(), len(items("group-3"))), ("printers", "search", 1))
        write("xyzxyz")
        check("a search without a result finds no page", found(), [])
        key(K.Key_Return)
        check("and Enter opens nothing", page(), "printers")
        key(K.Key_Escape)
        write("usb stick")
        check("a search finds the app Drives, and the page with what happens when you plug one in", (found(), len(items("page-app-drives"))), (["defaults"], 1))
        opened = pretend_apps()
        click("page-app-drives")
        check("which opens the app, not a page", (opened, page()), (["drives.py"], "printers"))
        key(K.Key_Left, "", Qt.KeyboardModifier.AltModifier)
        check("Alt+Left goes to the overview and empties the field", (page(), focus()), ("", "page-overview"))

    def largest():
        # The largest text, in the smallest window
        (Path.home() / ".config/lychee/text-size").write_text("1.5")
        win.setWidth(860)
        win.setHeight(560)
        pump(0.5)
        pump(1.5)
        picture("largest")
        for _ in range(30):
            key(K.Key_Tab)
            if focus() == "now-access":
                break
        item = win.activeFocusItem()
        check("Tab reaches the last line of the overview", focus(), "now-access")
        y = item.mapToScene(QPointF(0, 0)).y()
        check("with the largest text the overview scrolls along", 0 < y and y + item.height() < win.height())
        key(K.Key_Return)
        picture("largest-page")
        QMetaObject.invokeMethod(win, "openByKey", Q_ARG("QVariant", "boot"), Q_ARG("QVariant", False))
        pump(1)
        item = items("page-boot")[0]
        y = item.mapToScene(QPointF(0, 0)).y()
        check("and the list next to a page shows the open one", 0 < y and y + item.height() < win.height())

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

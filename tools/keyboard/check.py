"""Uses Music or Pi Lab with the keyboard; run by tools/keyboard-test.sh.

    python3 check.py <lychee folder> <music|pilab>

The app closes itself when the checks are done.
"""
import importlib
import os
import sys
import time
import traceback
from pathlib import Path

code, name = Path(sys.argv[1]), sys.argv[2]
sys.path[:0] = [str(code / "apps" / name), str(code / "apps/common")]
sys.argv = [str(code / "apps" / name / (name + ".py"))]
import lychee_app  # noqa: E402
from PySide6.QtCore import QCoreApplication, QEvent, Qt  # noqa: E402
from PySide6.QtGui import QKeyEvent  # noqa: E402

failed = 0


def check(what, got, wanted=True):
    global failed
    ok = got == wanted
    failed += not ok
    print(f"{'ok  ' if ok else 'FAIL'} {name}: {what}" + ("" if ok else f": {got!r}, not {wanted!r}"))


def walk(app, engine):
    win = engine.rootObjects()[0]

    def pump(seconds=0.3):
        end = time.time() + seconds
        while time.time() < end:
            app.processEvents()
            time.sleep(0.005)

    def key(k, mods=Qt.KeyboardModifier.NoModifier):
        text = "\r" if k == Qt.Key.Key_Return else " " if k == Qt.Key.Key_Space else ""
        for kind in (QEvent.Type.KeyPress, QEvent.Type.KeyRelease):
            QCoreApplication.sendEvent(win, QKeyEvent(kind, k, mods, text))
        pump()

    def focused():
        return win.activeFocusItem()

    def entry():
        """The modelData of the focused row, or of the entry around it."""
        item = focused()
        while item is not None:
            data = item.property("modelData")
            if data is not None:
                return data.toVariant() if hasattr(data, "toVariant") else data
            item = item.parentItem()
        return None

    def tab_to(what, test, times=40):
        for _ in range(times):
            key(Qt.Key.Key_Tab)
            if test():
                break
        check(f"Tab reaches {what}", bool(test()))

    pump(3)
    if name == "music":
        context = engine.rootContext()
        radio, player = context.contextProperty("radio"), context.contextProperty("player")
        station = lambda: (entry() or {}).get("name") if isinstance(entry(), dict) else None
        tab_to("the first station", lambda: station() == "Alpha")
        key(Qt.Key.Key_Right)
        check("Right goes to the station beside it", station(), "Bravo")
        key(Qt.Key.Key_Left)
        key(Qt.Key.Key_Down)
        check("Down goes to the station below", station(), "Charlie")
        key(Qt.Key.Key_Up)
        check("Up goes back", station(), "Alpha")
        key(Qt.Key.Key_Return)
        now = player.property("now")
        now = now.toVariant() if hasattr(now, "toVariant") else now
        check("Enter plays the station", now.get("title"), "Alpha")
        key(Qt.Key.Key_Tab)
        check("Tab goes to its heart", focused().property("modelData") is None and station() == "Alpha")
        key(Qt.Key.Key_Space)
        favourites = radio.property("favourites")
        favourites = favourites.toVariant() if hasattr(favourites, "toVariant") else favourites
        check("Space takes it out of the favourites", [f["name"] for f in favourites], ["Bravo", "Charlie"])
        win.setProperty("page", "library")
        pump(3)
        album = lambda: (entry() or {}).get("songs") is not None if isinstance(entry(), dict) else False
        tab_to("an album", album)
        win.grabWindow().save(str(code / "library.png"))
        key(Qt.Key.Key_Return)
        song = lambda: (entry() or {}).get("uri") if isinstance(entry(), dict) else None
        tab_to("a song of the album", lambda: bool(song()))
        first = song()
        key(Qt.Key.Key_Down)
        check("Down goes to the next song", bool(song()) and song() != first)
        win.grabWindow().save(str(code / "album.png"))
    else:
        pin = lambda: win.property("selectedPin")
        start = pin()
        tab_to("the pin map", lambda: focused().metaObject().indexOfMethod("move(QVariant)") >= 0)
        key(Qt.Key.Key_Down)
        check("Down goes to the pin below", pin(), start + 2)
        key(Qt.Key.Key_Right)
        check("Right goes to the other side", pin(), start + 3)
        key(Qt.Key.Key_Left)
        key(Qt.Key.Key_Up)
        check("Left and Up go back", pin(), start)
        win.setProperty("page", "projects")
        pump()
        title = lambda: (entry() or {}).get("file") if isinstance(entry(), dict) else None
        tab_to("the first project", lambda: title() == "blink")
        key(Qt.Key.Key_Down)
        check("Down chooses the next project", title(), "button_and_led")


def run_app(app, engine):
    try:
        walk(app, engine)
    except Exception:
        traceback.print_exc()
        print(f"FAIL {name}")
    sys.stdout.flush()
    os._exit(0)


lychee_app.run_app = run_app
importlib.import_module(name).main()

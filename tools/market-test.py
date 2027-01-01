"""Uses Market with the keyboard and reads it as a screen reader does, with installing and
opening only noted, never done. Used on the Pi by tools/market-test.sh:

    python3 market-test.py <lychee folder>
"""
import json
import subprocess
import sys
import types
from pathlib import Path

import guard  # tools/market-safe

guard.only_pretend()
code = sys.argv[1]
sys.path[:0] = [code + "/apps/market", code + "/apps/common"]
sys.argv = [code + "/apps/market/market.py"]

import market  # noqa: E402
from PySide6.QtCore import QEvent, QTimer, Qt  # noqa: E402
from PySide6.QtGui import QAccessible, QGuiApplication, QKeyEvent  # noqa: E402

done, failed = [], []
market.Market._lists_old = lambda self: False
# The software catalogue of this test: our picks, so it is the same on every computer
market.FORGETS = False
PICKS = json.loads(Path(code, "apps/market/picks.json").read_text())
market.kept_catalogue = lambda langs: (None, False)
market.read_catalogue = lambda langs: [{"icon": "", "screenshot": "", "homepage": "", "description": "", "keywords": "", "categories": [],
                                       "name": p["package"].title(), "summary": "An app", **p, "pick": False} for p in PICKS]
market.apt_names = lambda: {p["package"] for p in PICKS}
market.jobs.start = lambda: None        # never the real queue: it would change the software of this Pi
change = market.Market._change
market.Market._change = lambda self, action, package: done.append((action, package))
# Only Market's "open" is noted; subprocess.run goes on working
market.subprocess = types.SimpleNamespace(run=subprocess.run, DEVNULL=subprocess.DEVNULL,
                                          Popen=lambda args, **k: done.append(("open", args[-1])))


def check(what, got, want=True):
    print("ok  " if got == want else "FAIL", what, "" if got == want else f"(got {got!r})", flush=True)
    if got != want:
        failed.append(what)


def items(root):
    """Everything that is on the screen, in the order it was made."""
    for child in root.childItems():
        if child.isVisible():
            yield child
            yield from items(child)


def spoken(item):
    face = QAccessible.queryAccessibleInterface(item)
    return face.text(QAccessible.Text.Name) if face else ""


def press(window, key):
    for kind in (QEvent.Type.KeyPress, QEvent.Type.KeyRelease):
        QGuiApplication.sendEvent(window, QKeyEvent(kind, key, Qt.KeyboardModifier.NoModifier))


def steps(shop, window):
    look = lambda: list(items(window.contentItem()))
    named = lambda text: next((i for i in look() if spoken(i) == text and i.activeFocusOnTab()), None)
    grid = next(i for i in look() if i.property("cellWidth") is not None)

    week = shop.week()
    check("there is an app of the week", bool(week))
    hero = named("App of the week: " + week["name"])
    check("its card is read and reached with Tab", hero is not None)

    name = next(a["name"] for a in shop.apps("picks", "") if not a["installed"] and a["name"] != week["name"])
    package = next(a["package"] for a in shop.apps("picks", "") if a["name"] == name)
    card, button = named(name), named("Install " + name)
    check("a card has an Install button, read with the name", button is not None)
    after = card.nextItemInFocusChain(True)
    check("Tab goes from a card to its button", spoken(after), "Install " + name)
    button.forceActiveFocus()
    press(window, Qt.Key.Key_Return)
    check("Return on the button installs", done[-1:], [("install", package)])
    check("and does not open the card", window.property("open"), "")

    grid.setProperty("contentY", grid.property("contentY") + 200)
    at = grid.property("contentY")
    shop._installed[package] = "1.0"
    shop.changed.emit()
    QGuiApplication.processEvents()
    check("after installing you keep your place", grid.property("contentY"), at)
    check("the button is gone or says Open", named("Install " + name), None)
    del shop._installed[package]
    shop.changed.emit()

    shop._busy, shop._action, shop._progress = package, "install", 40
    shop.stateChanged.emit()
    QGuiApplication.processEvents()
    check("while installing the card shows how far", any(i.property("text") == "40%" for i in look()))
    shop._busy, shop._action = "", ""
    shop.stateChanged.emit()

    card = named(name)
    card.forceActiveFocus()
    press(window, Qt.Key.Key_Return)
    check("Return on a card shows the app", window.property("open"), package)

    window.setProperty("open", "")
    window.setProperty("page", "updates")
    shop._updates = [{"package": "vlc", "name": "VLC", "icon": "", "group": "apps", "from": "1", "to": "2",
                      "fromShort": "1", "toShort": "2"}]
    shop.updatesChanged.emit()
    QGuiApplication.processEvents()
    buttons = [spoken(i) for i in look() if i.activeFocusOnTab() and spoken(i).startswith("Update")]
    check("one update button", [b for b in buttons if b != "Updates"], ["Update all"])

    app = {"package": "star-map", "name": "Star Map", "summary": "The stars", "description": "", "icon": "", "homepage": ""}
    shop._installed["star-map"] = "2.0"
    shop._take_own([app], {package: "Debian"}, {})
    shop._installed[package] = "1.0"
    window.setProperty("page", "installed")
    QGuiApplication.processEvents()
    own = lambda group, text: [a["package"] for a in shop.apps(group, text) if a["package"] == "star-map"]
    check("an app from a file is under Installed", own("installed", ""), ["star-map"])
    check("and is found by searching", own("picks", "star map"), ["star-map"])
    check("but is no app of a group", own("", ""), [])
    shown = lambda: [i.property("text") for i in look() if i.property("text")]
    check("where it came from", (shop.source("star-map"), shop.source(package)), ("From a file", "From Debian"))
    window.setProperty("query", "star map")
    QGuiApplication.processEvents()
    check("the card says so", "From a file" in shown())
    window.setProperty("query", "")
    window.setProperty("open", "star-map")
    QGuiApplication.processEvents()
    check("it can be removed", (named("Remove") is not None, named("Install")), (True, None))
    del shop._installed["star-map"]
    shop._take_own([], {}, {})
    del shop._installed[package]
    shop.changed.emit()
    QGuiApplication.processEvents()
    check("removed: gone, and not offered again", (own("installed", ""), named("Install"), named("Remove")), ([], None, None))
    # our own apps, which can be removed and come back (this Pi may not know their packages yet)
    known = {a["package"] for a in shop._apps}
    shop._take([a for a in shop._apps] + [a for a in market.own_apps() if a["package"] not in known],
               [p for p in PICKS if p["package"] in shop._picks])
    window.setProperty("open", "")
    window.setProperty("page", "lychee")
    QGuiApplication.processEvents()
    check("our own apps have a group", [a["name"] for a in shop.apps("lychee", "")], ["Photos", "Music", "Camera Studio", "Pi Lab", "Pit Crew"])
    check("each with its icon", all(a["icon"] for a in shop.apps("lychee", "")))
    was = shop._installed.pop("lychee-photos", None)
    shop.changed.emit()
    QGuiApplication.processEvents()
    check("a removed one can be installed", named("Install Photos") is not None)
    shop._installed["lychee-photos"] = "3.27.0"
    window.setProperty("open", "lychee-photos")
    shop.changed.emit()
    QGuiApplication.processEvents()
    check("an installed one can be removed", named("Remove") is not None)
    asked = []
    market.jobs.add = lambda **job: asked.append((job["action"], job["package"], job.get("tidy", False)))
    change(shop, "remove", "lychee-photos")
    change(shop, "remove", "vlc")
    check("with what is only there for it", asked, [("remove", "lychee-photos", True), ("remove", "vlc", False)])
    if was is None:
        del shop._installed["lychee-photos"]
    shop.stateChanged.emit()
    window.setProperty("open", "")
    QGuiApplication.processEvents()
    tabs = [i for i in look() if spoken(i) == "Updates" and i.activeFocusOnTab()]
    window.setProperty("height", 580)
    QTimer.singleShot(300, lambda: finish(tabs[0]))


def finish(tab):
    tab.forceActiveFocus()
    QGuiApplication.processEvents()
    top = tab.mapToScene(tab.boundingRect().topLeft()).y()
    check("the group with the keyboard is in view", 0 < top < 580 - tab.height())
    QGuiApplication.quit()


load_window = market.load_window


def testing(app, qml, context):
    engine = load_window(app, qml, context)
    shop, window = context["market"], engine.rootObjects()[0]

    def when_ready():
        if not shop.ready or shop.checking:
            return QTimer.singleShot(200, when_ready)

        def go():
            try:
                steps(shop, window)
            except Exception as e:      # say so and stop
                check(f"the test runs to the end: {e!r}", False)
                app.quit()
        QTimer.singleShot(1500, go)

    QTimer.singleShot(200, when_ready)
    return engine


market.load_window = testing
QTimer.singleShot(60000, lambda: (print("FAIL timed out"), sys.exit(1)))
market.main()
sys.exit(1 if failed else 0)

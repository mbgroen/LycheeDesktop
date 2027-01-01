"""The window of Market with a queue: mouse, keyboard and what a screen reader hears. With pretend commands and
apps, see tools/market-queue-test.sh. python3 window.py <lychee folder> <light|dark>"""
import json
import os
import sys
from pathlib import Path

code, look = Path(sys.argv[1]), sys.argv[2]
sys.path[:0] = [str(code / "test"), str(code / "apps/market"), str(code / "apps/common")]
from common import T, asked, check, clean, failed, go, lines  # noqa: E402

(T / "installed").write_text("old-app 1.0 installed\nvlc 1.0 installed\nlychee-desktop 3.0 installed\n")
(T / "slow").touch()
(T / ".cache/lychee").mkdir(parents=True, exist_ok=True)
if look == "dark":
    (T / ".config/lychee/colors").write_text(json.dumps({"mode": "dark", "accent": "#C9405F", "dark": "#F2A3B6", "soft": "#4A2A3A", "deep": "#A82C4A"}))
sys.argv = [str(code / "apps/market/market.py")]
import market  # noqa: E402
from PySide6.QtCore import QObject, QEvent, QEventLoop, QPointF, QTimer, Qt  # noqa: E402
from PySide6.QtGui import QAccessible, QGuiApplication, QKeyEvent, QMouseEvent  # noqa: E402

app_ = lambda package, name, summary, group: {"package": package, "name": name, "summary": summary, "description": summary, "categories": [group], "keywords": "",
                                              "icon": "", "homepage": "", "screenshot": "", "pick": False}
APPS = [app_("firefox", "Firefox", "Browse the web", "Network"), app_("gimp", "GIMP", "Edit photos and drawings", "Graphics"),
        app_("bad-app", "Star Map", "The stars above you", "Education"), app_("inkscape", "Inkscape", "Draw with lines", "Graphics"),
        app_("old-app", "Old Game", "A game from long ago", "Game"), app_("vlc", "VLC", "Plays videos", "AudioVideo")]
market.FORGETS = False      # the disk of a container is an overlay
market.Market._lists_old = lambda self: False
market.apt_names = lambda: {a["package"] for a in APPS}
market.kept_catalogue = lambda langs: (None, False)
market.read_catalogue = lambda langs: [dict(a) for a in APPS]
market.pending_updates = lambda: [("vlc", "1.0", "2.0")]
market.desktop_file = lambda package: ""
market.restart_needed = lambda: False
market.automatic_updates = lambda: {"on": False, "last": {}}
market.debfile.policy = lambda names: {}
market.debfile.source_names = lambda: {}
market.debfile.own_packages = lambda *_a: []
market.debfile.inspect = lambda *_a: {"problem": "", "checksum": "0" * 64, "package": "filed", "version": "1", "installed": "", "relation": "new", "summary": "From a disk",
                                      "maker": "Anna", "website": "", "description": "", "adds": [], "removes": [], "askPassword": True}
market.debfile.looks = lambda *_a: {"name": "Filed", "icon": ""}


def items(root):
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


def click(window, item):
    at = item.mapToScene(QPointF(item.width() / 2, item.height() / 2))
    for kind, held in ((QEvent.Type.MouseButtonPress, Qt.MouseButton.LeftButton), (QEvent.Type.MouseButtonRelease, Qt.MouseButton.NoButton)):
        QGuiApplication.sendEvent(window, QMouseEvent(kind, at, window.mapToGlobal(at), Qt.MouseButton.LeftButton, held, Qt.KeyboardModifier.NoModifier))


def wait(ms):
    loop = QEventLoop()
    QTimer.singleShot(ms, loop.quit)
    loop.exec()


def until(true, seconds=8):
    for _i in range(int(seconds * 20)):
        if true():
            return True
        wait(50)
    return False


def steps(shop, window):
    check("nothing busy: no bar at the bottom", window.findChild(QObject, "busyBar").isVisible(), False)
    see = lambda: list(items(window.contentItem()))
    named = lambda text: next((i for i in see() if spoken(i) == text and i.activeFocusOnTab()), None)
    texts = lambda: [i.property("text") for i in see() if i.property("text")]
    stand = lambda: [(j["package"], j["state"]) for j in shop._shown()]
    grab = lambda name: (wait(350), window.grabWindow().save(str(code.parent / "shots" / f"{name}-{look}.png")))
    news, bad = [], []
    shop.done.connect(news.append)
    shop.failed.connect(bad.append)

    window.setProperty("page", "all")
    wait(200)
    click(window, named("Install Firefox"))
    check("Install with the mouse: it is being installed", until(lambda: shop.busy == "firefox"))
    click(window, named("Install GIMP"))
    button = named("Install Star Map")
    button.forceActiveFocus()
    press(window, Qt.Key.Key_Return)
    wait(200)
    click(window, named("Install Inkscape"))
    wait(200)
    check("a second one is no error", bad, [])
    check("the others wait", until(lambda: stand() == [("firefox", "running"), ("gimp", "waiting"), ("bad-app", "waiting"), ("inkscape", "waiting")]))
    check("the buttons say so", texts().count("Waiting"), 3)
    wait(50)
    waits = named("GIMP is waiting. Take it out of the queue")
    check("and are read with the name", waits is not None)
    bar = named("Installing Firefox, 3 waiting")
    check("one line says what is busy and how many wait", bar is not None and "3 waiting" in texts())
    grab("cards")
    wait(400)
    button = named("Inkscape is waiting. Take it out of the queue")
    button.forceActiveFocus()
    press(window, Qt.Key.Key_Space)
    wait(100)
    check("a second click takes it out", "inkscape" in str(stand()), False)
    click(window, named("Install Inkscape"))
    wait(100)
    click(window, named("Inkscape is waiting. Take it out of the queue"))
    wait(100)
    check("the other half of a double click does not", ("inkscape", "waiting") in stand())
    wait(700)
    click(window, named("Inkscape is waiting. Take it out of the queue"))
    wait(100)
    check("later it does, with the mouse", named("Install Inkscape") is not None)

    window.setProperty("page", "updates")
    wait(200)
    click(window, named("Update all"))
    wait(200)
    check("updates wait too", stand()[-1], ("*", "waiting"))
    check("the button of the updates", named("Updates is waiting. Take it out of the queue") is not None)
    window.setProperty("open", "old-app")
    wait(200)
    click(window, named("Remove"))
    click(window, named("Really remove?"))
    wait(200)
    check("removing waits too", stand()[-1], ("old-app", "waiting"))
    check("on its page as well", named("Old Game is waiting. Take it out of the queue") is not None)
    grab("details")

    shop.readFile("/tmp/filed.deb")
    window.setProperty("open", "")
    window.setProperty("page", "file")
    wait(300)
    check("a file says that it can start later", "This can start when the queue is finished." in texts())
    shop.installFile("secret")
    check("and does not start", (shop._turn, bad), (None, ["This can start when the queue is finished."]))
    grab("file")
    bad.clear()

    named("Installing Firefox, 4 waiting").forceActiveFocus()
    press(window, Qt.Key.Key_Return)
    wait(300)
    check("Return on the line opens the list", window.property("page"), "installed")
    check("with what is to come at the top", [spoken(i) for i in see() if ": " in spoken(i)][:5],
          ["Firefox: Is being installed", "GIMP: Waiting to be installed", "Star Map: Waiting to be installed", "Updates: Waiting to be installed", "Old Game: Waiting to be removed"])
    check("its heading is read", "In the queue" in [spoken(i) for i in see()])
    top = next(i for i in see() if i.property("text") == "In the queue")
    check("and is in sight", 0 < top.mapToScene(QPointF(0, 0)).y() < 200)
    grab("list")
    focus = lambda: spoken(window.activeFocusItem())
    named("GIMP is waiting. Take it out of the queue").forceActiveFocus()
    press(window, Qt.Key.Key_Tab)
    check("Tab goes to the next one", focus(), "Star Map is waiting. Take it out of the queue")
    shop.install("inkscape")
    wait(700)
    check("the keyboard keeps its place when the queue changes", focus(), "Star Map is waiting. Take it out of the queue")
    shop.cancel("inkscape")
    wait(100)

    (T / "slow").unlink()
    (T / "slow").touch()
    go("firefox", "gimp", "bad-app")
    check("one that fails: the rest goes on", until(lambda: shop.busy == "*"))
    wait(300)
    check("what was done is said", news, ["Firefox is installed.", "GIMP is installed."])
    check("and why it failed", bad, ["Star Map could not be installed: Unable to locate package bad-app"])
    check("it stays in the list, with the reason", stand()[0], ("bad-app", "failed"))
    check("and can be tried again", named("Try again: Star Map") is not None)
    check("the new ones are under Installed", {"Firefox", "GIMP"} <= {a["name"] for a in shop.apps("installed", "")})
    grab("failed")
    window.setProperty("open", "bad-app")
    wait(200)
    check("its own page says why", bad[0] in texts())
    grab("failed-page")
    window.setProperty("open", "")
    window.setProperty("page", "all")
    wait(200)
    check("its card offers it again", named("Try again: Star Map") is not None)

    check("what does not fit is said in plain words", shop._problem({"action": "install", "name": "Photos", "error":
          "Unable to correct problems, you have held broken packages.\nThe following information from --solver 3.0 may provide additional context:"}),
          "Photos could not be installed: This package does not fit with the software on this Pi.")

    print("-- closing and opening")
    shop.install("inkscape")
    until(lambda: ("inkscape", "waiting") in stand())
    window.close()
    shop.watch(False)
    wait(100)
    again = market.Market()
    check("Market that opens again shows it as it is", ([(j["package"], j["state"]) for j in again._shown()], again.busy, again.waiting),
          ([("bad-app", "failed"), ("*", "running"), ("old-app", "waiting"), ("inkscape", "waiting")], "*", 2))
    later = []
    again.done.connect(later.append)
    again._by_pkg = {}      # the apps are not read yet
    go("upgrade")
    check("it says the name of the app that is busy, also before the apps are read", until(lambda: again.busyName == "Old Game"))
    go("old-app", "inkscape")
    check("it goes on to the end", until(lambda: not again.queued))
    wait(300)
    check("nothing started twice", sorted(a.split()[2:][-1] for a in asked()), sorted(["firefox", "gimp", "bad-app", "upgrade", "old-app", "inkscape"]))
    check("with its news", later, ["Everything is up to date.", "Old Game is removed.", "Inkscape is installed."])
    check("and a notification", until(lambda: len(lines("told")) > 1) and (lines("told")[0], "Did not work: Star Map" in lines("told")), ("Market is finished", True))
    print(json.dumps(lines("told")))


load_window = market.load_window


def testing(app, qml, context):
    engine = load_window(app, qml, context)
    app.setQuitOnLastWindowClosed(False)
    shop, window = context["market"], engine.rootObjects()[0]

    def when_ready():
        if not shop.ready or shop.checking:
            return QTimer.singleShot(100, when_ready)
        try:
            wait(300)
            steps(shop, window)
        except Exception as e:      # say so and stop
            __import__("traceback").print_exc()
            check(f"the test runs to the end: {e!r}", False)
        app.quit()
    QTimer.singleShot(100, when_ready)
    return engine


market.load_window = testing
QTimer.singleShot(75000, lambda: (print("FAIL timed out"), os._exit(1)))
market.main()
sys.exit(1 if failed else 0)

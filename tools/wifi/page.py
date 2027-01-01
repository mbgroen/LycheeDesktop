"""Uses Settings → Wi-Fi and network with a pretend NetworkManager, mouse and keyboard; run by tools/wifi-test.sh.

    python3 page.py <lychee folder> <folder for the pictures>
"""
import os
import subprocess
import sys
import time
import traceback
from pathlib import Path

code, out = Path(sys.argv[1]), sys.argv[2]
sys.path[:0] = [str(code / "apps/settings"), str(code / "apps/common"), str(Path(__file__).parent)]
sys.argv = ["settings.py", "--network"]
import nm  # noqa: E402

net = nm.start()
import settings  # noqa: E402
from PySide6.QtCore import QCoreApplication, QEvent, QPointF, Qt  # noqa: E402
from PySide6.QtGui import QAccessible, QFocusEvent, QKeyEvent, QMouseEvent  # noqa: E402

K = Qt.Key
SECRET = "correct horse"
failed = 0


def check(what, got, wanted=True):
    global failed
    ok = got == wanted
    failed += not ok
    print(("ok   " if ok else "FAIL ") + what + ("" if ok else f": {got!r}, not {wanted!r}"), flush=True)


def walk(app, engine):
    win = engine.rootObjects()[0]
    wifi = engine.rootContext().contextProperty("wifi")
    wifi._again.setInterval(2000)       # not to wait so long
    wifi._seek.setInterval(400)
    refused, failures, good = [], [], []
    wifi.refused.connect(lambda _k, t: refused.append(t))
    wifi.failed.connect(failures.append)
    wifi.done.connect(good.append)

    def pump(seconds=0.15):
        end = time.time() + seconds
        while time.time() < end:
            app.processEvents()
            time.sleep(0.005)

    def until(true, seconds=8):
        end = time.time() + seconds
        while time.time() < end and not true():
            pump(0.05)
        pump(0.1)
        return bool(true())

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
            if item.isVisible():
                if item.objectName() == name:
                    found.append(item)
                todo += reversed(item.childItems())
        return sorted(found, key=lambda i: i.mapToScene(QPointF(0, 0)).y())

    def texts():
        found, todo = [], [win.contentItem()]
        while todo:
            item = todo.pop()
            if item.isVisible():
                if isinstance(item.property("text"), str) and item.metaObject().className().startswith("QQuickText"):
                    found.append(item.property("text"))
                todo += item.childItems()
        return found

    def press(item):
        page = item
        while page.property("contentY") is None:
            page = page.parentItem()
        y = item.mapToItem(page, QPointF(0, 0)).y()
        if not 0 < y < page.height() - 60:
            page.setProperty("contentY", max(0, min(page.property("contentHeight") - page.height(), page.property("contentY") + y - 200)))
            pump()
        at = item.mapToScene(QPointF(item.width() / 2, item.height() / 2))
        for kind, held in ((QEvent.Type.MouseButtonPress, Qt.MouseButton.LeftButton), (QEvent.Type.MouseButtonRelease, Qt.MouseButton.NoButton)):
            QCoreApplication.sendEvent(win, QMouseEvent(kind, at, win.mapToGlobal(at), Qt.MouseButton.LeftButton, held, Qt.KeyboardModifier.NoModifier))
        pump()

    def said(item):
        return QAccessible.queryAccessibleInterface(item).text(QAccessible.Text.Name)

    def rows():
        return [said(i).split(",")[0] for i in items("wifi-row")]

    def row(name):
        return next(i for i in items("wifi-row") if said(i).startswith(name + ","))

    def focus():
        item = win.activeFocusItem()
        return item.objectName() if item else ""

    def picture(name):
        pump(0.6)
        p = subprocess.Popen(["grim", f"{out}/wifi-{name}.png"])
        while p.poll() is None:
            pump(0.05)

    def asked(method):
        return [a for m, a in net.log if m == method]

    def leave():
        key(K.Key_Left, "", Qt.KeyboardModifier.AltModifier)

    QCoreApplication.sendEvent(win, QFocusEvent(QEvent.Type.FocusIn))
    check("the networks nearby show", until(lambda: len(rows()) == 6))
    check("strongest first, each name once, hidden ones not", rows(), ["Kitchen", "Living room", "Old router", "School", "Café <b>x</b>", "Garden"])
    check("a screen reader hears the name, the lock and the strength", said(row("Kitchen")), "Kitchen, with a password, strong signal")
    check("and that a network is known or open", [said(row("Garden")), said(row("Café <b>x</b>"))],
          ["Garden, known, with a password, fair signal", "Café <b>x</b>, without a password, fair signal"])
    check("the known networks are still there", [t in texts() for t in ("Library", "Holiday park", "Forget")], [True] * 3)
    picture("list")
    press(items("wifi-more")[0])
    check("More networks shows the weaker ones too", rows()[6:], ["Far away", "Neighbours"])

    # A new network: a wrong password first
    press(row("Kitchen"))
    check("a click asks for the password, with the keyboard in the field", focus(), "wifi-password")
    field = items("wifi-password")[0]
    page = field
    while page.property("contentY") is None:
        page = page.parentItem()
    page.setProperty("contentY", 0)
    key(K.Key_Escape)
    page.setProperty("contentY", max(0, page.property("contentY") + row("Kitchen").mapToItem(page, QPointF(0, 0)).y() - page.height() + 50))
    pump()
    key(K.Key_Return)
    pump(0.3)
    y = items("wifi-password")[0].mapToItem(page, QPointF(0, 0)).y()
    check("the page scrolls along, so all of the field shows", 0 < y < page.height() - 40)
    before = rows()
    net.point("Aardvark", 99)
    net.news()
    write("sho")
    pump(1)
    write("rt")
    check("while you type no network changes its place, and the field keeps the text", (rows(), items("wifi-password")[0].property("text")), (before, "short"))
    key(K.Key_Return)
    check("a password that is too short is told at once", (refused[-1:], len(asked("AddAndActivateConnection"))), (["A Wi-Fi password has 8 to 63 characters."], 0))
    field = items("wifi-password")[0]
    field.setProperty("text", "")
    write("wrong horse")
    key(K.Key_Return)
    check("the row says that it is joining", "Joining…" in said(row("Kitchen")))
    check("a wrong password is told", (until(lambda: len(refused) == 2), refused[-1]), (True, "The password is not right."))
    check("next to the field, which stays open", ("The password is not right." in texts(), focus()), (True, "wifi-password"))
    check("nothing with the wrong password stays behind", "Kitchen" in net.names(), False)
    picture("wrong")
    items("wifi-password")[0].setProperty("text", "")
    write(SECRET)
    press(items("wifi-join")[0])
    check("the right password joins", (until(lambda: good), good[-1:]), (True, ["Connected to Kitchen."]))
    check("and the network is at the top, connected", until(lambda: said(items("wifi-row")[0]) == "Kitchen, connected, with a password, strong signal"))
    check("the password field is gone", items("wifi-password"), [])
    check("and the new network is there", until(lambda: "Aardvark" in rows()))
    given = asked("AddAndActivateConnection")[-1][0]["802-11-wireless-security"]
    check("NetworkManager got the password over D-Bus", given, {"key-mgmt": "wpa-psk", "psk": SECRET})
    picture("joined")

    # Known, open, school, no password at all, trouble
    net.right["Garden"] = "new password"
    n = len(refused)
    press(row("Garden"))
    check("a known network joins without asking; a changed password is asked for",
          (until(lambda: len(refused) > n), focus(), "Garden" in net.names()), (True, "wifi-password", True))
    n = len(good)
    write("new password")
    key(K.Key_Return)
    check("and kept, with the other settings of the network",
          (until(lambda: len(good) > n), [s["ipv4"]["method"].unpack() for p, s in net.known.items() if net.name(p) == "Garden"]), (True, ["manual"]))
    n = len(good)
    press(row("Café <b>x</b>"))
    check("an open network joins at once", (until(lambda: len(good) > n), "802-11-wireless-security" in asked("AddAndActivateConnection")[-1][0]), (True, False))
    press(row("School"))
    check("a network that asks for a user name is explained", "user name" in refused[-1] and not items("wifi-password"))
    for name, words in (("Far away", "out of reach"), ("Living room", "no address")):
        n = len(refused)
        press(row(name))
        write(SECRET)
        key(K.Key_Return)
        until(lambda: len(refused) > n)
        check(f"trouble is told in its own words: {words}", (words in refused[-1], name in net.names()), (True, False))
        key(K.Key_Escape)
    net.early = True
    n = len(refused)
    press(row("Neighbours"))
    write("wrong horse")
    key(K.Key_Return)
    check("also when it is over before the answer comes", (until(lambda: len(refused) > n), "Neighbours" in net.names()), (True, False))
    net.early = False
    key(K.Key_Escape)

    # The keyboard
    check("Escape closes the field and goes back to the network", (items("wifi-password"), focus()), ([], "wifi-row"))
    at = win.activeFocusItem()
    key(K.Key_Tab)
    key(K.Key_Backtab)
    check("Tab goes along the networks", win.activeFocusItem() is at or focus() == "wifi-row")
    key(K.Key_Return)
    check("Enter opens the field", focus(), "wifi-password")
    key(K.Key_Escape)

    # A hidden network
    net.hidden["Cellar"], net.right["Cellar"] = {"strength": 50}, SECRET
    n = len(good)
    wifi.joinHidden("Cellar", SECRET)
    check("a hidden network joins", (until(lambda: len(good) > n, 12), asked("AddAndActivateConnection")[-1][0]["802-11-wireless"].get("hidden")), (True, True))
    n = len(failures)
    wifi.joinHidden("Nowhere", SECRET)
    check("one that is not there is told", (until(lambda: len(failures) > n, 25), "No network with this name" in failures[-1]), (True, True))
    check("no password went to a command", SECRET in (Path.home() / "nmcli.log").read_text(), False)

    # Off, and away from the page
    net.on = False
    net.news(nm.NM, nm.ROOT)
    check("Wi-Fi that is off can be turned on", until(lambda: items("wifi-on")))
    picture("off")
    press(items("wifi-on")[0])
    check("and then the list is back", (net.on, until(lambda: len(rows()) > 6)), (True, True))
    leave()
    n = len(asked("RequestScan"))
    pump(5)
    check("away from the page it no longer looks for networks", len(asked("RequestScan")), n)
    net.card = False
    if not items("page-network"):        # back on the overview its group is closed
        press(next(i for i in (x for n in range(20) for x in items(f"group-{n}")) if "Network and internet" in said(i)))
        until(lambda: items("page-network"))
    settings_page = items("page-network")
    press(settings_page[0])
    check("a computer without Wi-Fi has no list", (until(lambda: not wifi.property("available")), "Wi-Fi networks nearby" in texts()), (True, False))


def run(app, engine):
    try:
        net.point("Living room", 90, rsn=nm.PSK | nm.SAE)
        net.point("Kitchen", 40)
        net.point("Kitchen", 95)
        net.point("Garden", 50)
        net.point("School", 70, rsn=nm.ENTERPRISE)
        net.point("Café <b>x</b>", 60, rsn=0, flags=0)
        net.point("Old router", 80, rsn=0)
        net.point("Far away", 20)
        net.point("Neighbours", 12)
        net.point(b"", 88)
        net.right.update({"Kitchen": SECRET, "Neighbours": SECRET})
        net.trouble.update({"Far away": (53, 3), "Living room": (5, 5)})
        from gi.repository import GLib
        net.know("Garden", "old password", ipv4={"method": GLib.Variant("s", "manual")})
        net.news()
        walk(app, engine)
        print("     " + (f"{failed} failed" if failed else "all good"), flush=True)
    except Exception:
        print("FAIL " + traceback.format_exc(), flush=True)
        os._exit(1)
    os._exit(1 if failed else 0)


settings.run_app = run
settings.main()

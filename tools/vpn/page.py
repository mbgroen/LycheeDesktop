"""Clicks through the VPN part of Settings → Network, without a screen but with the real
NetworkManager. For tools/vpn-test.sh; the files are in ~/vpn."""
import sys
import time
from pathlib import Path

sys.path[:0] = ["/src/apps/settings", "/src/apps/common"]
from PySide6.QtCore import QEventLoop, QMetaObject, QTimer  # noqa: E402

import settings  # noqa: E402

sys.argv = ["settings", "--network"]
folder = Path.home() / "vpn"
bad = 0


def check(what, good, info=""):
    global bad
    print("ok  " if good else "FAIL", what, "" if good else info)
    bad += not good


def until(good, seconds=20):
    end = time.monotonic() + seconds
    while not good() and time.monotonic() < end:
        loop = QEventLoop()
        QTimer.singleShot(50, loop.quit)
        loop.exec()
    return bool(good())


def use(_app, engine):
    window = engine.rootObjects()[0]
    vpn = engine._context["vpn"]
    said = []
    vpn.failed.connect(lambda t: said.append("FAILED " + t))
    vpn.done.connect(said.append)

    def seen():
        found, todo = [], [window.contentItem()]
        while todo:
            item = todo.pop()
            if item.isVisible():
                todo += item.childItems()
                found.append(item)
        return found

    def items(name):
        return [i for i in seen() if i.objectName() == name]

    def texts():
        return "\n".join(t for t in (i.property("text") for i in seen()) if isinstance(t, str))

    def click(name):
        until(lambda: items(name), 5)
        QMetaObject.invokeMethod(items(name)[0], "clicked")

    check("the page is there", until(lambda: items("vpnChoose")))
    vpn._window.open = lambda *_a: vpn.read(str(folder / "one.ovpn"))       # as if chosen in the file window
    click("vpnChoose")
    check("it warns about commands", until(lambda: "script-security, up, plugin" in texts()), texts())
    items("vpnName")[0].setProperty("text", "Holiday")
    click("vpnAdd")
    check("added, with another name", until(lambda: "Holiday is added." in said), said)
    check("the card is gone", not items("vpnAdd"))
    click("vpnSwitch")
    check("connecting shows", until(lambda: "connecting…" in texts(), 3), texts())
    check("connected", until(lambda: "Connected to Holiday." in said), said)
    check("the page shows it", until(lambda: "Holiday  ·  connected" in texts()), texts())
    vpn.read(str(folder / "three.ovpn"))
    check("it asks for a user name and password", until(lambda: items("vpnUser") and items("vpnPassword"), 3))
    click("vpnAdd")
    check("and wants them", until(lambda: any("user name" in s for s in said)), said)
    items("vpnUser")[0].setProperty("text", "anna")
    items("vpnPassword")[0].setProperty("text", (folder / "password").read_text().rstrip("\n"))
    click("vpnAdd")
    check("added", until(lambda: "three is added." in said), said)
    vpn.read(str(folder / "both.conf"))
    click("vpnAdd")
    check("WireGuard too", until(lambda: "both is added." in said), said)
    check("a switch for all traffic only with OpenVPN", until(lambda: len(items("vpnAll")) == 2, 3), len(items("vpnAll")))
    vpn.typed({"key": "x", "address": "10.0.0.2", "server": "a:1", "public": "", "shared": "", "dns": "", "networks": ""})
    check("by hand: what is missing", said[-1] == "FAILED Fill in: Public key of the server", said[-1])
    vpn.typed({"key": "x", "address": "10.0.0.2", "server": "a:1", "public": "y", "shared": "", "dns": "", "networks": ""})
    check("by hand: what is wrong", said[-1] == "FAILED This is not right: Your private key", said[-1])
    key = "A" * 43 + "="
    vpn.typed({"key": key, "address": "10.0.0.2", "server": "a.example:1", "public": key, "shared": "", "dns": "", "networks": "10.0.0.0/24"})
    check("by hand", until(lambda: "10.0.0.0/24" in texts(), 3))
    vpn.cancel()
    vpn.refresh()
    while vpn.connections:
        count = len(vpn.connections)
        click("vpnRemove")
        click("vpnRemove")
        if not until(lambda: len(vpn.connections) < count, 5):
            break
    check("removed with a second click", not vpn.connections, vpn.connections)
    until(lambda: False, 1)
    return bad


settings.run_app = use
sys.exit(bool(settings.main()))

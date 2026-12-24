"""Uses the VPN part of Settings without a window, for tools/vpn-test.sh: the real class
Vpn, NetworkManager and root helper.

    drive.py add FILE [user=NAME] [password=FILE] [keypass=FILE]
    drive.py connect | disconnect | remove NAME
    drive.py all | part NAME       all traffic, or only the VPN's own network
    drive.py list                  a line for each VPN

Prints what Settings would say."""
import sys

sys.path[:0] = ["/src/apps/settings", "/src/apps/common"]
from PySide6.QtCore import QCoreApplication, QTimer  # noqa: E402

import vpn  # noqa: E402

app = QCoreApplication([])
v = vpn.Vpn()
said = []
v.failed.connect(lambda t: said.append("FAILED " + t))
v.done.connect(said.append)
word, *args = sys.argv[1:]
v.refresh()


def show():
    for e in v.connections:
        print(e["name"], e["kind"], e["state"], "all" if e["all"] else "part", "dns" if e["dns"] else "no-dns", sep="|")


def uuid():
    return next(e["uuid"] for e in v.connections if e["name"] == args[0])


def text(name):
    with open(name) as f:
        return f.read().rstrip("\n")


if word == "list":
    show()
    sys.exit()
if word == "add":
    v.read(args[0])
    given = dict(a.split("=", 1) for a in args[1:])
    if v.plan["there"]:
        print("left out:", ",".join(v.plan["commands"]))
        v.add("", given.get("user", ""), text(given["password"]) if "password" in given else "",
              text(given["keypass"]) if "keypass" in given else "")
elif word == "connect":
    v.connectTo(uuid())
elif word == "disconnect":
    v.disconnectFrom(uuid())
elif word == "remove":
    v.remove(uuid())
else:
    v.setAll(uuid(), word == "all")


def look():
    # A moment longer: what follows a change (connecting again, deleting files) starts after it
    if v.busy or (word in ("all", "part") and not said and look.turns < 5):
        look.turns = 0 if v.busy else look.turns + 1
        return
    look.turns += 1
    if look.turns > 7:
        app.quit()


look.turns = 0
timer = QTimer(interval=100)
timer.timeout.connect(look)
timer.start()
QTimer.singleShot(80000, app.quit)
app.exec()
print("\n".join(said))

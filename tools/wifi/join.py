"""Joins networks as the first start does (session/lychee-wifi-join), with the pretend NetworkManager; run by tools/wifi-test.sh.

    python3 join.py <lychee folder>
"""
import subprocess
import sys
from pathlib import Path

code = Path(sys.argv[1])
sys.path.insert(0, str(Path(__file__).parent))
import nm  # noqa: E402

net, failed = nm.start(), 0


def check(what, got, wanted=True):
    global failed
    failed += got != wanted
    print(("ok   " if got == wanted else "FAIL ") + "first start: " + what + ("" if got == wanted else f": {got!r}, not {wanted!r}"), flush=True)


def join(name, password=""):
    done = subprocess.run([str(code / "session/lychee-wifi-join"), name], input=password + "\n", capture_output=True, text=True, timeout=60)
    return done.returncode, done.stderr.strip()


net.point("Home", 80)
net.right["Home"] = "correct horse"
net.point("Library", 60, rsn=0, flags=0)
net.point("School", 60, rsn=nm.ENTERPRISE)
net.point("Router", 60)
net.trouble["Router"] = (5, 5)
check("a wrong password is told", join("Home", "wrong horse"), (1, "password"))
check("and does not stay behind", net.names(), [])
check("no password", join("Home"), (1, "password"))
check("a password that is too short", join("Home", "short"), (1, "length"))
check("the right password", join("Home", "correct horse"), (0, ""))
check("is kept, for the whole computer", (net.names(), "permissions" in next(iter(net.known.values())).get("connection", {})), (["Home"], False))
check("a known network needs no password", join("Home"), (0, ""))
check("a wrong one leaves the known one alone", (join("Home", "wrong horse")[0], net.names()), (1, ["Home"]))
check("a new right one takes its place", (join("Home", "correct horse"), net.names()), ((0, ""), ["Home"]))
check("an open network", join("Library"), (0, ""))
check("a network of a school", join("School", "whatever it is"), (1, "enterprise"))
check("a router without an address", join("Router", "whatever it is"), (1, "address"))
check("a network that is not there", join("Gone", "whatever it is"), (1, "reach"))
text = (code / "session/lychee-setup").read_text()
check("no password on a command line", 'password "$password"' in text, False)
sys.exit(1 if failed else 0)

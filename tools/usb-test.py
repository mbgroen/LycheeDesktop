#!/usr/bin/env python3
"""Tests session/lychee-usb and apps/common/ejected.py with a pretend /sys, on this Mac (half a minute).
The real thing, on the Pi: tools/usb-again-test.sh."""
import os
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "apps/common"))
os.environ["XDG_RUNTIME_DIR"] = tempfile.mkdtemp()
import ejected   # noqa: E402

failed = 0


def check(what, got, wanted=True):
    global failed
    failed += got != wanted
    print(("ok   " if got == wanted else "FAIL ") + what + ("" if got == wanted else f": {got!r}, not {wanted!r}"))


def bus(top, n, speed, state="not attached"):
    port = top / f"usb{n}" / f"{n}-0:1.0" / f"usb{n}-port1"
    port.mkdir(parents=True)
    (top / f"usb{n}" / "speed").write_text(speed)
    (port / "disable").write_text("0")
    (port / "state").write_text(state)
    (top / f"{n}-0:1.0").symlink_to(port.parent)         # /sys/bus/usb/devices has them all next to each other
    return port


def world(state3="not attached", state4="not attached"):
    top = Path(tempfile.mkdtemp()).resolve()
    slow, fast = bus(top, 3, "480", state3), bus(top, 4, "5000", state4)
    (slow / "peer").symlink_to(fast)
    (fast / "peer").symlink_to(slow)
    return top, slow, fast


def run(top, *args, comes=None):
    """Runs the helper. comes: the port where a drive appears after it was off and on.
    Returns the exit code and what was written to the ports, in order."""
    seen, ports = [], list(top.glob("usb*/*/usb*-port1"))
    last = {p: "0" for p in ports}
    process = subprocess.Popen([sys.executable, str(ROOT / "session/lychee-usb"), *args], stderr=subprocess.DEVNULL,
                               env={**os.environ, "LYCHEE_USB_TEST": str(top)})
    while process.poll() is None:
        for p in ports:
            now = (p / "disable").read_text()
            if now and now != last[p]:
                last[p] = now
                seen.append((p.name, now))
                if now == "0" and p == comes:
                    threading.Timer(1.5, (p / "state").write_text, ("configured",)).start()
        time.sleep(0.002)
    return process.returncode, seen, sorted(last.values())


top, slow, fast = world()
code, seen, end = run(top, "again", "usb3-port1", comes=slow)
check("a drive comes back", (code, end), (0, ["0", "0"]))
check("the fast port of the socket is on first", [p for p, v in seen if v == "0"], ["usb4-port1", "usb3-port1"])
top, slow, fast = world()
check("nothing there: it says so, and the ports are on", run(top, "again", "usb4-port1")[::2], (3, ["0", "0"]))
top, slow, fast = world(state3="configured")
check("a port in use is left alone", run(top, "again", "usb3-port1")[:2], (3, []))
check("and so is the other half of its socket", run(top, "again", "usb4-port1")[:2], (3, []))
three = bus(top, 1, "480")
code, seen, _end = run(top, "again", "usb3-port1", "usb1-port1", comes=three)
check("of several ports only the empty ones", (code, {p for p, _v in seen}), (0, {"usb1-port1"}))
top, slow, fast = world()
code, seen, _end = run(top, "again", "usb3-port1", "usb4-port1", comes=slow)
check("both halves asked for: each once", (code, sorted(seen)), (0, [("usb3-port1", "0"), ("usb3-port1", "1"), ("usb4-port1", "0"), ("usb4-port1", "1")]))
for bad in (["again", "../usb3-port1"], ["again", "usb3-port1/../x"], ["again", "*"], ["again", "usb3-port1", "x"], ["again", "usb3-port1 usb4-port1"], ["again", ""], ["off", "usb3-port1"], []):
    check(f"refused: {bad}", run(top, *bad)[:2], (2, []))
check("a port that does not exist", run(top, "again", "usb9-port1")[0], 3)

ejected.DEVICES, slow, fast = world()
bus(ejected.DEVICES, 1, "480")
bus(ejected.DEVICES, 2, "480", "configured")
check("looking for a camera: every empty port", ejected.empty_ports(), ["usb1-port1", "usb3-port1", "usb4-port1"])
drive = {"drive": "/drives/A", "device": "/dev/sdb", "model": "Example", "size": 5, "volumes": [{"label": "Films"}, {"label": ""}]}
ejected.remember(drive, "usb3-port1")
check("an ejected drive is listed by its name", [(e["port"], e["name"]) for e in ejected.ejected([])], [("usb3-port1", "Films")])
check("but not where an ejected drive may be", ejected.empty_ports(), ["usb1-port1"])
ejected.remember({**drive, "volumes": []}, "usb3-port1")
check("once for each port", len(ejected.ejected([])), 1)
check("not when it is at another port now", ejected.ejected([drive]), [])
(slow / "state").write_text("configured")
check("not when something else is in its port", ejected.ejected([]), [])
(slow / "state").write_text("not attached")
ejected.forget("usb3-port1")
check("forgotten", ejected.ejected([]), [])
ejected._file().write_text("{broken")
check("a damaged list is an empty one", ejected.ejected([]), [])
sys.exit(bool(failed))

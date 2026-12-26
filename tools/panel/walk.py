#!/usr/bin/env python3
"""Uses the Dock and the quick panel with a pretend mouse and keyboard, inside tools/panel-test.sh.

Usage: walk.py <code folder> <output folder>   (wtype types; what the shell says aloud is in $HOME/spoken)
"""
import os
import subprocess
import sys
import time
from pathlib import Path

code, out = Path(sys.argv[1]), Path(sys.argv[2])
sys.path.insert(0, str(code / "desktop-icons"))
from mouse import HEIGHT, WIDTH, Mouse   # noqa: E402

wrong = 0
spoken = Path(os.environ["HOME"]) / "spoken"


def ipc(*args):
    r = subprocess.run(["qs", "-p", str(code / "shell"), "ipc", "call", *args], capture_output=True, text=True, timeout=5)
    return r.stdout.strip()


def press(*keys, wait=0.35):
    """Presses keys one after the other and tells what the shell said."""
    before = len(spoken.read_text().splitlines()) if spoken.exists() else 0
    for key in keys:
        subprocess.run(["wtype", "-k", key], timeout=5, check=False)
        time.sleep(wait)
    said = spoken.read_text().splitlines()[before:] if spoken.exists() else []
    return [line.split("-- ", 1)[-1] for line in said]


def check(what, good, seen=""):
    global wrong
    wrong += not good
    print(("ok   " if good else "FAIL ") + what + ("" if good else f": {seen}"))


def picture(name):
    subprocess.run(["grim", str(out / f"panel-{WIDTH}-{name}.png")], check=False)


def state():
    return ipc("quickpanel", "status")


mouse = Mouse()
if WIDTH == 1600:
    # ---- the Dock: the round button opens Compass, and typing works at once ----
    width = int(ipc("dock", "width"))
    search = ((WIDTH - width) / 2 + 15 + 27, HEIGHT - 14 - 37)
    mouse.move(*search)
    time.sleep(0.6)
    picture("dock-label")
    mouse.click(*search)
    time.sleep(0.6)
    subprocess.run(["wtype", "-s", "200", "12*7"], check=False)
    time.sleep(0.6)
    check("the search button of the Dock opens Compass", ipc("compass", "isOpen") == "true")
    check("typing works at once", ipc("compass", "text") == "12*7", ipc("compass", "text"))
    picture("search")
    press("Escape")

# ---- the quick panel with the keyboard, and what a screen reader says ----
mouse.click(WIDTH - 60, 25)
time.sleep(1)
check("the pill opens the panel", state() == "open", state())
check("every tile lies in the panel", ipc("quickpanel", "outside") == "0", ipc("quickpanel", "outside"))
said = []
for _ in range(14):
    said += press("Tab")
names = "\n".join(said)
picture("keyboard")
for name in ("Bluetooth", "Do not disturb", "Dark mode", "Volume", "Sound", "This computer is fine", "Settings", "Lock", "Turn off…"):
    if name != "Bluetooth" or ipc("quickpanel", "tiles") == "4":
        check(f"Tab reaches {name}", any(s.startswith(name) for s in said), names)


def go(name):
    """Tab until the shell says this name."""
    for _ in range(20):
        if any(s.startswith(name) for s in press("Tab")):
            return True
    return False


check("Tab finds the computer", go("This computer"))
press("Return")
check("Enter opens the page", state() == "open computer", state())
check("Tab finds Remote access", go("Remote access"))
press("space")
check("space opens the page behind it", state() == "open remote", state())
time.sleep(0.6)
picture("remote")
check("Tab finds the switch of SSH", go("SSH"))
press("Escape")
check("Escape goes one step back", state() == "open computer", state())
press("Escape")
check("and back to the panel", state() == "open", state())
said = press("Tab")
check("Tab goes on from the line about the computer", not any(s.startswith(("Wi-Fi", "Network")) for s in said), said)
check("Tab finds Turn off", go("Turn off…"))
press("Return")
check("Turn off… opens its page", state() == "open power", state())
check("Tab finds Restart", go("Restart"))
press("Return")
time.sleep(0.4)
picture("question")
check("Restart asks first", ipc("quickpanel", "status") == "open power")
press("Escape", "Escape")
check("Escape closes the panel", state() == "closed", state())
ipc("quickpanel", "open")
time.sleep(0.6)
mouse.click(300, 400)
time.sleep(0.5)
check("a click beside it closes the panel", state() == "closed", state())

# ---- something wrong, and many notifications: it stays above the Dock ----
for n in range(6):
    subprocess.run(["notify-send", "-a", "Market", f"Message {n + 1}", "Five apps can be updated in Market, and one part of the system."], check=False)
if "pi" in ipc("quickpanel", "kind"):
    ipc("health", "simulate", "0x50005")
ipc("quickpanel", "open")
time.sleep(1.2)
picture("full")
bottom = int(ipc("quickpanel", "bottom"))
check("it stays above the Dock", bottom <= HEIGHT - 14 - 74, bottom)
ipc("health", "real")
ipc("quickpanel", "close")
sys.exit(1 if wrong else 0)

#!/usr/bin/env python3
"""Uses the Dock, Compass and the quick panel with a pretend mouse and keyboard, inside tools/panel-test.sh.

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

# ---- Compass: all apps, with the arrow keys and what a screen reader says ----
def chosen():
    return ipc("compass", "chosen")


def find(text):
    """What Compass shows for this, once the files are there too."""
    ipc("compass", "search", text)
    time.sleep(1.2)
    return ipc("compass", "results").splitlines()


def opened():
    f = spoken.with_name("opened")
    return f.read_text().splitlines()[-1] if f.exists() else ""


press("Shift_L")       # there is no keyboard at all before the first pretend key
ipc("compass", "open")
time.sleep(1.5)
apps = ipc("compass", "results").splitlines()
picture("compass")
check("Compass shows the apps", len(apps) > 5 and all(a.startswith("app ") for a in apps), apps)
check("Htop and GNOME's Screenshot are left out", not [a for a in apps if "Htop" in a or "Schermafdruk" in a], apps)
check("it fits in the width", ipc("compass", "outside") == "0")
check("the first app is chosen", chosen() and apps[0].startswith(chosen()), chosen())
said = press("Right")
check("the right arrow chooses the next app", apps[1].startswith(chosen()), chosen())
check("the screen reader says which", any(chosen()[4:] in s for s in said), said)
press("Left", "Down")
check("the down arrow goes a row down", chosen() and apps.index(next(a for a in apps if a.startswith(chosen() + " ("))) in range(2, 7), chosen())
press("Menu")
picture("compass-more")
app = chosen()
check("the menu key shows more about the app", app.startswith("more "), app)
before = ipc("dock", "list")
press("Tab", "space")
check("there you change the Dock", ipc("dock", "list") != before, before)
press("space")
check("and back", sorted(ipc("dock", "list").split()) == sorted(before.split()), ipc("dock", "list"))
press("Escape")
check("Escape closes only that card", ipc("compass", "isOpen") == "true" and chosen().startswith("app "), chosen())
said = press("Tab", "Tab")
check("Tab finds the categories", len(said) > 1 and said[0].startswith("All") and said[1].endswith("off"), said)
press("space")
fewer = ipc("compass", "results").splitlines()
check("a category shows fewer apps", 0 < len(fewer) < len(apps), len(fewer))
subprocess.run(["wtype", "printer"], check=False)
time.sleep(1)
check("typing searches from everywhere", ipc("compass", "text") == "printer", ipc("compass", "text"))
check("it finds the page of Settings", "setting Printers (Settings · Devices)" in ipc("compass", "results"), ipc("compass", "results"))
picture("compass-setting")
press("Escape")
check("Escape closes Compass", ipc("compass", "isOpen") == "false")

found = find("zebra")
picture("compass-files")
check("it finds a folder and a file, with where they are", sorted(f for f in found if "ebra" in f) == ["file Zebra (1) & café.txt (Documents)", "folder Zebra trip (Documents)"], found)
check("no hidden files", not any("hidden" in f for f in found), found)
press("Return")
check("Enter opens the folder in Files", opened().endswith("/Documents/Zebra trip") and opened().startswith("nemo /"), opened())
found = find("cafe zeb")
check("two words, without accents, find the file", found == ["file Zebra (1) & café.txt (Documents)"], found)
press("Return")
check("Enter opens the file", opened().endswith("/Documents/Zebra (1) & café.txt") and opened().startswith("gio open /"), opened())
time.sleep(0.5)
ours = [p for p in Path("/proc").glob("[0-9]*/cmdline") if str(code).encode() in p.read_bytes() and b"lychee-find-files" in p.read_bytes()]
check("the search for files ends with Compass", not [p for p in ours if os.environ["XDG_RUNTIME_DIR"].encode() in (p.parent / "environ").read_bytes()], ours)
check("a sum", find("12*7") == ["calc = 84 (12*7)"])
check("an action", any(f.startswith("action Shut down") for f in find("shut")))
check("nothing", find("qqqqq") == [])
ipc("compass", "close")
ipc("compass", "open")
time.sleep(1)
check("it opens again with all apps", ipc("compass", "results").splitlines() == apps)
mouse.click(20, HEIGHT / 2)
time.sleep(0.5)
check("a click beside the apps closes it", ipc("compass", "isOpen") == "false")
found = find("bluetooth")
press("Return")
time.sleep(1.5)
mine = [p.parent.name for p in Path("/proc").glob("[0-9]*/cmdline") if b"settings.py\0--bluetooth" in p.read_bytes()
        and os.environ["XDG_RUNTIME_DIR"].encode() in (p.parent / "environ").read_bytes()]
check("Enter opens that page of Settings", len(mine) == 1, found)
for pid in mine:
    os.kill(int(pid), 15)
time.sleep(1)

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
for name in ("Bluetooth", "Do not disturb", "Dark mode", "Volume", "Sound", "This Pi is fine", "Settings", "Lock", "Turn off…"):
    if name != "Bluetooth" or ipc("quickpanel", "tiles") == "4":
        check(f"Tab reaches {name}", any(s.startswith(name) for s in said), names)


def go(name):
    """Tab until the shell says this name."""
    for _ in range(20):
        if any(s.startswith(name) for s in press("Tab")):
            return True
    return False


check("Tab finds the computer", go("This Pi"))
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

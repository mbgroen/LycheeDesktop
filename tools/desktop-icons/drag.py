#!/usr/bin/env python3
"""Drives the desktop icons with a pretend mouse, inside tools/desktop-icons-test.sh.

Usage: drag.py <code folder> <output folder>
"""
import json
import os
import subprocess
import sys
import time
from pathlib import Path

from mouse import HEIGHT, LEFT_BUTTON, RIGHT_BUTTON, WIDTH, Mouse

TOP = 64                          # Desktop.qml's topRoom


code, out = Path(sys.argv[1]), Path(sys.argv[2])
home = Path(os.environ["HOME"])
desk = home / "Desktop"
store = home / ".config/lychee/desktop-icons.json"
failed = []


def check(what, ok):
    print(("ok    " if ok else "FAIL  ") + what)
    if not ok:
        failed.append(what)


def places():
    """name → where the icon's picture is on the screen, from the saved places"""
    try:
        saved = json.loads(store.read_text())
    except (OSError, ValueError):
        return {}
    height = HEIGHT - TOP - 130
    found = {}
    for name, p in saved.items():
        x = WIDTH - 88 - p["x"] if p["r"] else p["x"]
        y = height - 92 - p["y"] if p["b"] else p["y"]
        found[name] = (x + 44, y + TOP + 30)
    return found


def column(i):
    return (24 + 44, TOP + 30 + 108 * i)


def shot(name):
    subprocess.run(["grim", str(out / f"icons-{name}.png")], check=True)


def near(a, b):
    return a is not None and abs(a[0] - b[0]) <= 2 and abs(a[1] - b[1]) <= 2


def resolution(mode):
    subprocess.run(["wlr-randr", "--output", "HEADLESS-1", "--custom-mode", mode], check=True)
    time.sleep(4)


mouse = Mouse()
shot("1-columns")
check("no places saved at the start", not store.exists())

# The Wastebasket, then Holiday photos, Shopping list.txt, Work.txt
mouse.drag(column(2), (900, 500))
p = places()
check("dragging an icon puts it where it is dropped", near(p.get("Shopping list.txt"), (900, 500)))
check("the other icons stay where they were",
      near(p.get("/trash"), column(0)) and near(p.get("Holiday photos"), column(1)) and near(p.get("Work.txt"), column(3)))
check("the file itself is still on the desktop", (desk / "Shopping list.txt").is_file() and len(list(desk.iterdir())) == 3)

mouse.drag(column(0), (1500, 250))
check("the Wastebasket moves too", near(places().get("/trash"), (1500, 250)))

mouse.drag((900, 500), (200, 700))
check("a placed icon moves again", near(places().get("Shopping list.txt"), (200, 700)))

# Draw a box around two icons and drag them together
mouse.drag((500, 100), (20, 450))
shot("2-selected")
mouse.drag(column(1), (600, 200))
p = places()
check("a selection keeps its shape", near(p.get("Holiday photos"), (600, 200)) and near(p.get("Work.txt"), (600, 416)))

mouse.click(1000, 600)
mouse.drag((600, 416), (600, 200))
time.sleep(2)
check("dropped on a folder, a file still goes into it", (desk / "Holiday photos/Work.txt").is_file())

(desk / "New file.txt").write_text("hello\n")
time.sleep(5)
p = places()
check("a new file gets a place of its own", near(p.get("New file.txt"), column(0)))
shot("3-placed")

mouse.click(1100, 400, RIGHT_BUTTON)
time.sleep(1)
mouse.click(1160, 400 + 6 + 16)                   # New folder
time.sleep(2)
subprocess.run(["wtype", "-s", "700", "Music"], check=True)
subprocess.run(["wtype", "-k", "Return"], check=True)
time.sleep(5)
p = places()
check("a new folder appears where you right-clicked, and keeps that place when named",
      (desk / "Music").is_dir() and near(p.get("Music"), (1100, 400)))

mouse.click(900, 600, RIGHT_BUTTON)
time.sleep(1)
mouse.click(960, 600 + 6 + 16)                    # New folder again
time.sleep(2)
subprocess.run(["wtype", "-k", "Return"], check=True)
time.sleep(4)
check("the next new folder does not take the old place of that name", near(places().get("New folder"), (900, 600)))

# A picture in the middle of a drag, to see what goes along with the pointer
mouse.move(1100, 400)
mouse.button(LEFT_BUTTON, True)
time.sleep(0.5)
for i in range(1, 11):
    mouse.move(1100 - 30 * i, 400)
time.sleep(0.5)
subprocess.run(["grim", "-c", str(out / "icons-9-dragging.png")], check=True)
for i in range(9, -1, -1):
    mouse.move(1100 - 30 * i, 400)
mouse.button(LEFT_BUTTON, False)
time.sleep(1.5)
check("dropped where it was, an icon stays", near(places().get("Music"), (1100, 400)))
p = places()

resolution("1024x640")
shot("4-small")
check("a smaller screen does not change the saved places", places() == p)
resolution("1600x900")
shot("5-big-again")

# The shell again, as after a restart
subprocess.run(["pkill", "-f", f"qs -p {code}/shell$"])
time.sleep(2)
shell = subprocess.Popen(["qs", "-p", str(code / "shell")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(8)
shot("6-restarted")
check("the places are the same after a restart", places() == p)

mouse.click(800, 600, RIGHT_BUTTON)
time.sleep(1)
shot("7-menu")
mouse.click(860, 600 + 6 + 32 * 3 + 16)
time.sleep(3)
check("Put the icons back in columns", places() == {})
shot("8-columns-again")
shell.kill()
sys.exit(1 if failed else 0)

"""Uses Files (Nemo) in a screen without a monitor. Run by tools/files-test.sh."""
import os
import subprocess
import sys
import time
import zipfile
from pathlib import Path

import gi
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi, Gio, GLib
from PySide6.QtGui import QImage

there, home = Path(os.environ["there"]), Path.home()
code = Path(os.environ["LYCHEE_DIR"])
failed = 0


def check(what, got, wanted=True):
    global failed
    good = got == wanted
    failed += not good
    print(("ok    " if good else "FAIL  ") + what + ("" if good else f": {got!r}, not {wanted!r}"), flush=True)


def shell(*args, **env):
    return subprocess.run(args, capture_output=True, text=True, env={**os.environ, **env}).stdout.strip()


def wait(until, seconds=8):
    end = time.time() + seconds
    while time.time() < end:
        value = until()
        if value:
            return value
        time.sleep(0.1)
    return until()


def start(*args):
    return subprocess.Popen(args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def windows(app="nemo"):
    found = []
    try:
        desk = Atspi.get_desktop(0)
        for i in range(desk.get_child_count()):
            a = desk.get_child_at_index(i)
            if a and a.get_name() == app:
                found += [a.get_child_at_index(n) for n in range(a.get_child_count())]
        return [w for w in found if w and w.get_name()]
    except GLib.Error:
        return []


def titles(app="nemo"):
    return sorted(w.get_name() for w in windows(app))


def items(top, roles, name=None):
    """Everything below a window with one of these roles that is on the screen."""
    found, todo = [], [top]
    while todo:
        item = todo.pop(0)
        try:
            shown = item.get_state_set().contains(Atspi.StateType.SHOWING)
            if item.get_role_name() in roles and shown and (name is None or item.get_name() == name):
                found.append(item)
            todo += [c for c in (item.get_child_at_index(n) for n in range(min(item.get_child_count(), 200))) if c]
        except GLib.Error:
            pass
    return found


def picture(name):
    time.sleep(0.8)
    subprocess.run(["grim", there / "out" / f"files-{name}.png"])


def folder_tiles(name):
    """Pixels in the colour of the folder in the Dock, in the upper half of a picture (so not the Dock)."""
    image = QImage(str(there / "out" / f"files-{name}.png"))
    return sum(image.pixelColor(x, y).name() == "#4f7bd9" for y in range(image.height() // 2) for x in range(image.width()))


def theme(name, mode):
    """As Settings does: the shell sees the files and changes the theme."""
    before = shell("gsettings", "get", "org.gnome.desktop.interface", "gtk-theme")
    (home / ".config/lychee/theme").write_text(name + "\n")
    (home / ".config/lychee/mode").write_text(mode + "\n")
    wait(lambda: shell("gsettings", "get", "org.gnome.desktop.interface", "gtk-theme") != before)
    time.sleep(1)


def close():
    subprocess.run(["nemo", "--quit"], capture_output=True)
    wait(lambda: not windows())


# Something to look at
pictures = home / "Pictures"
for folder in ("Desktop", "Documents/School", "Documents/Recipes", "Music", "Pictures/Holiday", "Downloads"):
    (home / folder).mkdir(parents=True, exist_ok=True)
(home / "Shopping list.txt").write_text("Milk\n")
(home / "Documents/Letter.txt").write_text("Dear all\n")
(home / "Documents/Notes.md").write_text("# Notes\n")
with zipfile.ZipFile(home / "Documents/Old work.zip", "w") as z:
    z.writestr("one.txt", "1")
os.utime(home / "Shopping list.txt", (time.time() - 5 * 86400,) * 2)
shell("mkdir", "-p", str(home / ".config/lychee"))
theme("Lychee", "light")

# Our defaults: only in a session called Lychee, and someone's own choice wins
get = lambda key, desktop="Lychee:labwc:wlroots": shell("gsettings", "get", *key.split(), XDG_CURRENT_DESKTOP=desktop)
menu = "org.nemo.window-state start-with-menu-bar"
check("no menu bar in Lychee", get(menu), "false")
check("Cinnamon keeps its own", get(menu, "X-Cinnamon"), "true")
check("the terminal it opens", get("org.cinnamon.desktop.default-applications.terminal exec"), "'x-terminal-emulator'")
shell("gsettings", "set", *menu.split(), "true")
check("your own choice wins", get(menu), "true")
shell("gsettings", "reset", *menu.split())
app = Gio.AppInfo.get_default_for_type("inode/directory", False)
check("Nemo opens folders", app and app.get_id(), "nemo.desktop")

# The Dock: Files takes the place of PCManFM, also in one you made yourself
ipc = lambda *args: shell("timeout", "5", "qs", "-p", str(code / "shell"), "ipc", "call", *args)
wait(lambda: ipc("dock", "list"))
dock = home / ".config/lychee/dock"
dock.write_text("lxterminal\npcmanfm\n")
check("a saved Dock with PCManFM shows Files", wait(lambda: ipc("dock", "list") == "lxterminal nemo"))
dock.write_text("default\n")
check("Files is first in the standard Dock", wait(lambda: ipc("dock", "list").startswith("nemo ")))

# A folder, as the desktop and the Dock open it
start("nemo", str(home))
check("a folder opens", bool(wait(windows)))
picture("home")
check("the title bar has the folder of the Dock", folder_tiles("home") > 40)
window = windows()[0]
check("the menu bar is hidden", len(items(window, ["menu bar"])), 0)
start("nemo", "trash:///")
check("the Wastebasket opens", bool(wait(lambda: len(windows()) == 2)))
start("xdg-open", str(home / "Documents"))
check("xdg-open opens a folder in Files", bool(wait(lambda: any("Documents" in t for t in titles()))))
start("gdbus", "call", "--session", "--dest", "org.freedesktop.FileManager1", "--object-path", "/org/freedesktop/FileManager1",
      "--method", "org.freedesktop.FileManager1.ShowItems", f"['file://{home}/Documents/School']", "")
check("\"Show in folder\" of other apps opens Files", bool(wait(lambda: len(windows()) == 4)))
close()

# Open windows follow the theme
start("nemo", str(home / "Documents"))
wait(windows)
theme("Kiwi", "dark")
picture("dark")
theme("Lychee", "light")

# Two folders next to each other, and a list with dates on the clock of Lychee
shell("gsettings", "set", "org.nemo.preferences", "start-with-dual-pane", "true")
shell("gsettings", "set", "org.nemo.preferences", "default-folder-viewer", "list-view")
(home / ".config/lychee/formats.json").write_text('{"clock": "12"}')
check("Files follows the clock of Lychee", wait(lambda: shell("gsettings", "get", "org.cinnamon.desktop.interface", "clock-use-24h") == "false"))
close()
start("nemo", str(home / "Documents"))
wait(windows)
picture("two-lists")
shell("gsettings", "reset", "org.nemo.preferences", "start-with-dual-pane")
shell("gsettings", "reset", "org.nemo.preferences", "default-folder-viewer")
close()

# The terminal, in the folder you look at
shell("gsettings", "set", "org.nemo.preferences", "show-open-in-terminal-toolbar", "true")
start("nemo", str(home / "Documents"))
window = wait(windows)[0]
button = [b for b in items(window, ["push button", "button"]) if "erminal" in (b.get_name() or "") + (b.get_description() or "")]
check("there is a terminal button", len(button), 1)
if button:
    button[0].get_action_iface().do_action(0)


def terminal_folder():
    """The folder of the shell inside the terminal that Files started."""
    for p in Path("/proc").glob("[0-9]*"):
        try:
            parent = (p / "stat").read_text().rsplit(")", 1)[1].split()[1]
            if str(there) in os.readlink(p / "cwd") and "term" in Path(f"/proc/{parent}/comm").read_text():
                return os.readlink(p / "cwd")
        except (OSError, IndexError):
            pass
    return ""


found = wait(terminal_folder)
check("the terminal opens in that folder", found, str(home / "Documents"))
shell("gsettings", "reset", "org.nemo.preferences", "show-open-in-terminal-toolbar")
close()

# Packing and unpacking: Files loads the menu of File Roller, and that works
start("nemo", str(home / "Documents"))
wait(windows)


def loaded():
    for p in Path("/proc").glob("[0-9]*"):
        try:
            if (p / "comm").read_text().strip() == "nemo" and "libnemo-fileroller" in (p / "maps").read_text():
                return True
        except OSError:
            pass
    return False


if os.environ.get("UNPACKED"):
    print("      (packing, and Files in Dutch: not tested without Nemo installed)")
else:
    check("the menu to pack and unpack is there", wait(loaded))
    start("file-roller", "--extract-here", str(home / "Documents/Old work.zip"))
    check("unpacking works", bool(wait(lambda: list((home / "Documents").rglob("one.txt")))))
close()
if os.environ.get("UNPACKED"):
    sys.exit(1 if failed else 0)

# In another language
subprocess.Popen(["nemo", str(home)], env={**os.environ, "LANG": "nl_NL.UTF-8", "LANGUAGE": "nl"}, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
wait(windows)
names = [i.get_name() or "" for i in items(windows()[0], ["table cell"])]
check("Files speaks Dutch", any("Prullenbak" in n for n in names))
picture("dutch")
close()
sys.exit(1 if failed else 0)

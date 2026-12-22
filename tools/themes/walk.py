"""Saves, adds and removes a theme in Settings → Appearance and watches the desktop follow;
run by tools/themes-test.sh, inside its off-screen session, with the shell running.

    python3 walk.py <lychee folder> <folder for the pictures> walk|window

"walk" answers for the file window itself; "window" opens the real one and presses its buttons.
"""
import json
import os
import re
import subprocess
import sys
import time
import traceback
from pathlib import Path

code, out, part = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
home = Path(os.environ["HOME"])
sys.path[:0] = [str(code / "apps/settings"), str(code / "apps/common")]
sys.argv = ["settings.py", "--appearance"]
import settings  # noqa: E402
import themes    # noqa: E402
from PySide6.QtCore import QCoreApplication, QEvent, QPointF, Qt  # noqa: E402
from PySide6.QtGui import QMouseEvent  # noqa: E402

failed = 0
mango = json.loads(re.search(r"```json\n(.*?)```", (code / "docs-themes.md").read_text(), re.S)[1])


def check(what, got, wanted=True):
    global failed
    failed += got != wanted
    print(f"ok   {what}" if got == wanted else f"FAIL {what}: {got!r}, not {wanted!r}")


def shell(*args):
    return subprocess.run(["qs", "-p", str(code / "shell"), "ipc", "call", *args], capture_output=True, text=True, timeout=9).stdout.strip()


def colours():
    try:
        return json.loads((home / ".config/lychee/colors").read_text())
    except (OSError, ValueError):
        return {}


def sent():             # what the login screen was sent last (the pretend sudo)
    try:
        return (home / "sudo-args").read_text().split()[-2:], (home / "sudo-stdin").read_bytes()
    except OSError:
        return [], b""


def walk(app, engine):
    win, look = engine.rootObjects()[0], engine._context["look"]
    said = []
    look.failed.connect(said.append)
    look.done.connect(said.append)

    def pump(until=lambda: False, seconds=0.4):
        end = time.time() + seconds
        while time.time() < end and not until():
            app.processEvents()
            time.sleep(0.01)
        return until()

    def find(prop, value):
        todo = [win.contentItem()]
        while todo:
            item = todo.pop()
            if item.isVisible():
                if item.property(prop) == value:
                    return item
                todo += item.childItems()

    def show(item):
        flick = item
        while flick and flick.property("contentY") is None:
            flick = flick.parentItem()
        y = item.mapToItem(flick, QPointF(0, 0)).y() + flick.property("contentY")
        flick.setProperty("contentY", max(0, min(y - 150, flick.property("contentHeight") - flick.height())))
        pump()

    def click(item):
        show(item)
        at = item.mapToScene(QPointF(item.width() / 2, item.height() / 2))
        for kind, buttons in ((QEvent.Type.MouseButtonPress, Qt.MouseButton.LeftButton), (QEvent.Type.MouseButtonRelease, Qt.MouseButton.NoButton)):
            QCoreApplication.sendEvent(win, QMouseEvent(kind, at, win.mapToGlobal(at), Qt.MouseButton.LeftButton, buttons, Qt.KeyboardModifier.NoModifier))
        pump()

    def picture(name):
        pump(seconds=1)
        subprocess.run(["grim", f"{out}/themes-{name}.png"])

    pump(seconds=2)
    if part == "window":
        press = """
import gi, sys, time
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi
def find(item, name):
    if item is None: return None
    if item.get_role_name() in ("button", "push button") and item.get_name() == name: return item
    for i in range(min(item.get_child_count(), 60)):
        found = find(item.get_child_at_index(i), name)
        if found: return found
for turn in range(20):
    desk = Atspi.get_desktop(0)
    for i in range(desk.get_child_count()):
        app = desk.get_child_at_index(i)
        button = find(app, sys.argv[1]) if app and "portal" in app.get_name() else None
        if button: sys.exit(not button.do_action(0))
    time.sleep(0.4)
sys.exit(3)"""

        def answer(button):         # in a process of its own: this one has to go on
            p = subprocess.Popen([sys.executable, "-c", press, button])
            pump(lambda: p.poll() is not None, 14)
            return p.poll()
        look.choose("Kiwi")
        pump(lambda: colours().get("name") == "Kiwi", 10)
        click(find("label", "Choose a file…"))
        pump(seconds=3)
        picture("file-window")
        check("the file window opens, with our button", answer("Cancel"), 0)
        pump(seconds=1)
        check("closing it changes nothing", (said, look.property("name")), ([], "Kiwi"))
        click(find("label", "Save…"))
        pump(seconds=2)
        picture("save-window")
        check("the window to save has a Save button", answer("Save"), 0)
        pump(lambda: bool(said), 6)
        check("saved through it", said, ["The theme is saved as “My Kiwi.lychee-theme”."])
        saved = themes.parse((home / "My Kiwi.lychee-theme").read_bytes())
        check("with the colours of now", (saved["name"], saved["accent"], saved["night"]), ("My Kiwi", "#11806A", themes.THEMES["Kiwi"]["night"]))
        return
    # refused files
    bad = home / "bad.lychee-theme"
    for text, answer in [("hello", "not a theme file"), (json.dumps({**mango, "accent": "red"}), "“accent”"),
                         (json.dumps({**mango, "name": "Kiwi"}), "built-in"), (json.dumps({**mango, "night": {}}), "night › sky1")]:
        said.clear()
        bad.write_text(text)
        look.importTheme(str(bad))
        check(f"refused, and says why ({answer})", bool(said) and answer in said[0])
    check("nothing was added", len(look.property("themes")), 5)

    # adding one
    file = home / "Mango.lychee-theme"
    file.write_text(json.dumps(mango))
    said.clear()
    look._open_window.open = lambda *_a: look._open_window._chosen(str(file))
    click(find("label", "Choose a file…"))
    check("added", said[-1:], ["The theme “Mango” is added."])
    check("Settings uses it", look.property("name"), "Mango")
    check("the shell follows", pump(lambda: shell("theme", "get").startswith("Mango"), 8))
    check("apps get its colours", pump(lambda: colours().get("accent") == mango["accent"], 15))
    check("the login screen gets it whole", pump(lambda: sent()[0] == ["-", "light"], 8) and themes.parse(sent()[1])["name"], "Mango")
    picture("added")

    # the same name again: other colours, at once
    file.write_text(json.dumps({**mango, "accent": "#0F766E"}))
    look.importTheme(str(file))
    check("updated", said[-1:], ["The theme “Mango” is updated."])
    check("the new colours are used", pump(lambda: colours().get("accent") == "#0F766E", 15))
    file.write_text(json.dumps({**mango, "accent": "#FFE680"}))
    look.importTheme(str(file))
    check("a warning when it is hard to read", "hard to read" in said[-1])
    look.importTheme(str(file))
    pump(seconds=3)

    # dark mode
    shell("theme", "mode", "dark")
    check("the login screen gets it dark", pump(lambda: sent()[0] == ["-", "dark"], 15))
    picture("dark")
    shell("theme", "mode", "light")

    # saving
    said.clear()
    look.saveTheme("Kiwi")
    check("a built-in name is refused", "built-in" in said[-1])
    look.choose("Kiwi")
    pump(seconds=2)
    check("a name to save a built-in theme with", look.property("suggestedName"), "My Kiwi")
    # the colour editor, from Kiwi
    from themeeditor import flat, follow
    editor = engine._context["editor"]
    look.choose("Kiwi")
    pump(seconds=1)
    kiwi = flat(themes.THEMES["Kiwi"])
    click(find("label", "Change the colours…"))
    check("the editor starts with the theme in use", (editor.property("basedOn"), dict(editor.property("flatColours"))), ("Kiwi", kiwi))
    field = find("objectName", "hex")
    check("and its theme colour", field.property("text"), "#11806A")
    check("a wrong code is refused", (editor.type("blue"), "six digits" in said[-1]), (False, True))
    editor.type("7b3fa0")
    now = dict(editor.property("flatColours"))
    check("all others move along", [k for k in kiwi if now[k] == kiwi[k]], [])
    check("the code follows", field.property("text"), "#7B3FA0")
    click(find("partKey", "night.hill1"))
    check("a dot chooses its colour", editor.property("key"), "night.hill1")
    slider = find("name", "Hills, far away, Lightness")
    click(slider)
    by_hand = editor.property("flatColours")["night.hill1"]
    check("a slider changes it", by_hand != now["night.hill1"] and abs(editor.property("light") - 0.5) < 0.05)
    click(find("partKey", "accent"))
    editor.type("#C95A14")
    after = editor.property("flatColours")
    check("what was changed by hand stays, the rest moves", (after["night.hill1"] == by_hand, after["sky1"] != now["sky1"]), (True, True))
    picture("editor")
    editor.type("#FFEE99")
    check("a warning for white text", "darker" in editor.property("warning"))
    editor.type("#11806A")
    check("the old theme colour gives the old colours", {k: c for k, c in editor.property("flatColours").items() if k != "night.hill1"},
          {k: c for k, c in kiwi.items() if k != "night.hill1"})
    unreadable = [(n, a) for n, t in themes.THEMES.items() for a in ("#B8304F", "#11806A", "#1D4ED8", "#555555", "#7A5C00", "#000080", "#C2185B")
                  for c in [follow(flat(t), a)] if themes.hard_to_read(c) or any(not re.fullmatch("#[0-9A-F]{6}", v) for v in c.values())]
    check("every theme stays readable with other theme colours", unreadable, [])
    editor.type("#7B3FA0")
    name = find("objectName", "themeName")
    check("a name is there already", name.property("text"), "My Kiwi")
    name.setProperty("text", "Mango")
    click(find("label", "Save as my theme"))
    check("the name of another theme is refused", ("already have" in said[-1], editor.property("isOpen")), (True, True))
    name.setProperty("text", "Grape")
    click(find("label", "Save as my theme"))
    check("saved and used", (said[-1], look.property("name"), editor.property("isOpen")), ("The theme “Grape” is saved.", "Grape", False))
    check("apps get the new colour", pump(lambda: colours().get("accent") == "#7B3FA0", 15))
    editor.start()
    editor.type("#0E7490")
    editor.save("Grape")
    check("changed again under its own name", (themes.load_own()["Grape"]["accent"], sorted(themes.load_own())), ("#0E7490", ["Grape", "Mango"]))
    editor.start()
    editor.close()
    look.removeTheme("Grape")
    pump(seconds=1)

    # removing the theme in use: asks first, and the desktop goes back to Lychee
    look.choose("Mango")
    check("back to Mango", pump(lambda: shell("theme", "get").startswith("Mango"), 8))
    cross = find("removeName", "Mango")
    show(cross)
    click(cross)
    picture("remove")
    click(find("label", "Cancel"))
    check("Cancel keeps it", "Mango" in themes.load_own())
    click(find("removeName", "Mango"))
    click(find("label", "Remove"))
    check("removed", (said[-1:], themes.load_own()), (["The theme “Mango” is removed."], {}))
    check("the shell goes back to Lychee", pump(lambda: shell("theme", "get").startswith("Lychee"), 8))
    check("the shell no longer knows it", shell("theme", "set", "Mango").startswith("Unknown"))
    check("the login screen too", pump(lambda: sent()[0] == ["Lychee", "light"], 15))
    picture("removed")


def run(app, engine):
    try:
        walk(app, engine)
    except Exception:       # noqa: BLE001 - never wait for the time to run out
        traceback.print_exc()
        print("FAIL", part, "stopped halfway")
        os._exit(1)
    sys.stdout.flush()
    os._exit(failed > 0)


settings.run_app = run
settings.main()

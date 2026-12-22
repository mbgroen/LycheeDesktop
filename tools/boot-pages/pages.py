"""Clicks through the copy on the page Backup and config.txt on the page Startup; run
by tools/boot-pages-test.sh. `sudo` is a pretend one that copies nothing, and
config.txt is a file in a temporary folder.

    python3 pages.py <lychee folder> <folder for the pictures> backup|boot
"""
import json
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path

code, out, part = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
GB = 1024 ** 3
bootfs, tools = Path(tempfile.mkdtemp()), Path(tempfile.mkdtemp())
(bootfs / "config.txt").write_text("dtparam=audio=on\n[all]\ndtoverlay=disable-bt\n")
(bootfs / "cmdline.txt").write_text("console=tty1 root=PARTUUID=1-02 rootwait\n")
os.environ.update(LYCHEE_BOOTCONFIG_DIR=str(bootfs), LYCHEE_BOOTCONFIG_MODEL="Raspberry Pi 5 Model B",
                  PATH=f"{tools}:{os.environ['PATH']}")
(tools / "sudo").write_text(f'''#!/usr/bin/python3
import os, select, sys, time
a = sys.argv[1:]
if a[0] == "-n":
    if a[1].endswith("/lychee-bootconfig"):
        os.execv(sys.executable, [sys.executable, "-B", "{code}/session/lychee-bootconfig", *a[2:]])
    sys.exit(1)
word = b""
while not word.endswith(b"\\n"):
    word += os.read(0, 1)
if word != b"right\\n":
    sys.exit("sudo: 1 incorrect password attempt")
if a[-1] == "-v":
    sys.exit(0)
open("{tools}/asked", "a").write(" ".join(a[-3:]) + "\\n")
print("stage prepare", flush=True)
for n in range(0, 101, 5):
    if n == 5: print("stage system", flush=True)
    print("progress", n, flush=True)
    if select.select([0], [], [], 0.15)[0]:
        sys.exit("stopped")
print("done")
''')
(tools / "sudo").chmod(0o755)
sys.path[:0] = [str(code / "apps/settings"), str(code / "apps/common")]
sys.argv = ["settings.py", "--" + part]
import boot      # noqa: E402
import settings  # noqa: E402
from PySide6.QtCore import QCoreApplication, QEvent, QPointF, Qt  # noqa: E402
from PySide6.QtGui import QMouseEvent  # noqa: E402


def disk(name, tran, model, seq, mount, label):
    return {"name": name, "path": "/dev/" + name, "type": "disk", "tran": tran, "model": model, "size": 500 * GB, "disk-seq": seq,
            "ro": False, "mountpoints": [None], "children": [
                {"name": name + "1", "path": f"/dev/{name}1", "type": "part", "label": label, "fstype": "ext4", "size": 500 * GB,
                 "uuid": name, "fsused": GB, "fsavail": 9 * GB, "mountpoint": mount, "mountpoints": [mount]}]}


LSBLK = json.dumps({"blockdevices": [disk("mmcblk0", "mmc", None, 1, "/", "rootfs"), disk("sda", "usb", "Portable SSD", 7, None, "Photos"),
                                     disk("sdb", "usb", "Server disk", 8, "/srv/data", "Data")]})
real_run = boot.run
boot.run = lambda *a, **k: LSBLK if a[0] == "lsblk" else "/dev/mmcblk01" if a[0] == "findmnt" else real_run(*a, **k)
boot.Boot._connected = classmethod(lambda cls: ["HDMI-A-1"])
failed = 0


def check(what, ok):
    global failed
    failed += not ok
    print("ok  " if ok else "FAIL", what)


def walk(app, engine):
    win, b = engine.rootObjects()[0], engine._context["boot"]
    said = []
    b.failed.connect(lambda t: said.append(t))
    b.done.connect(lambda t: said.append(t))

    def pump(until=lambda: False, seconds=0.2):
        end = time.time() + seconds
        while time.time() < end and not until():
            app.processEvents()
            time.sleep(0.005)

    def items(test):
        found, todo = [], [win.contentItem()]
        while todo:
            item = todo.pop()
            if item.isVisible():
                if test(item):
                    found.append(item)
                todo += item.childItems()
        return found

    def find(prop, value):
        found = items(lambda i: i.property(prop) == value)
        return found[0] if found else None

    def show(item):         # scroll to it
        flick = item
        while flick and flick.property("contentY") is None:
            flick = flick.parentItem()
        if flick:
            y = item.mapToItem(flick, QPointF(0, 0)).y() + flick.property("contentY")
            flick.setProperty("contentY", max(0, min(y - 60, flick.property("contentHeight") - flick.height())))
        pump()

    def click(item, x=0.5):
        show(item)
        at = item.mapToScene(QPointF(item.width() * x, item.height() / 2))
        for kind, held in ((QEvent.Type.MouseButtonPress, Qt.MouseButton.LeftButton), (QEvent.Type.MouseButtonRelease, Qt.MouseButton.NoButton)):
            QCoreApplication.sendEvent(win, QMouseEvent(kind, at, win.mapToGlobal(at), Qt.MouseButton.LeftButton, held, Qt.KeyboardModifier.NoModifier))
        pump()

    def button(label):
        return find("label", label)

    def switch(title):      # the switch of a setting
        return items(lambda i: i.property("on") is not None and any(
            p.property("settingTitle") == title for p in above(i)))[0]

    def above(item):
        while item := item.parentItem():
            yield item

    def picture(name):
        pump(seconds=0.3)
        subprocess.run(["grim", f"{out}/boot-pages-{name}.png"])

    def idle():
        pump(lambda: b.property("busy") == "", 10)
        pump()

    pump(seconds=1.5)
    if part == "backup":
        asked = tools / "asked"
        check("only the free disk is offered", [t["value"] for t in b.property("targets")] == ["/dev/sda 7"])
        choice = find("placeholder", "Choose a disk")
        choice.picked.emit("/dev/sda 7")
        pump()
        click(button("Copy…"))
        check("it says what is lost", find("title", "Erase Portable SSD (500.0 GB)?") is not None
              and "Photos" in find("title", "Erase Portable SSD (500.0 GB)?").property("hint"))
        picture("confirm")
        click(button("Erase and copy"))
        check("nothing without a password", b.property("busy") == "" and not asked.exists())
        secret = find("placeholderText", "Your password")
        secret.setProperty("text", "wrong")
        click(button("Erase and copy"))
        idle()
        check("a wrong password copies nothing", said[-1:] == ["The password is not right."] and not asked.exists())
        click(button("Copy…"))
        check("the password is not kept", secret.property("text") == "")
        secret.setProperty("text", "right")
        click(button("Erase and copy"))
        pump(lambda: b.property("progress") > 20, 10)
        check("this disk, by its number", asked.read_text() == "/usr/libexec/lychee/lychee-copy /dev/sda 7\n")
        picture("copying")
        click(button("Stop"))
        idle()
        check("stopped", said[-1].startswith("The copy is stopped. The other disk cannot"))
        click(button("Copy…"))
        secret.setProperty("text", "right")
        click(button("Erase and copy"))
        idle()
        check("ready", said[-1] == "The copy is ready." and b.property("copying")["result"] == "done")
        check("the watcher of drives works again", not (Path(os.environ["XDG_RUNTIME_DIR"]) / "lychee-formatting").exists())
        picture("ready")
    else:
        config = lambda: (bootfs / "config.txt").read_text()     # noqa: E731
        find("settingTitle", "Processor speed")
        speed = items(lambda i: i.property("options") is not None and any(p.property("settingTitle") == "Processor speed" for p in above(i)))[0]
        click(speed, 0.9)
        check("a faster speed asks first", button("Use it") is not None and "arm_freq" not in config())
        picture("speed")
        click(button("Cancel"))
        check("Cancel changes nothing", button("Use it") is None and "arm_freq" not in config())
        click(speed, 0.9)
        click(button("Use it"))
        idle()
        check("2.8 GHz is written", "[pi5]\narm_freq=2800" in config() and speed.property("value") == "faster")
        click(speed, 0.1)
        idle()
        check("Normal needs no question", "arm_freq" not in config())
        click(switch("Infrared receiver"))
        idle()
        check("an extra is written", "gpio-ir" in config() and switch("Infrared receiver").property("on"))
        cards = items(lambda i: i.property("placeholder") is not None and any(p.property("settingTitle") == "Sound card on the GPIO pins" for p in above(i)))[0]
        cards.picked.emit("sound-dac")
        idle()
        check("the same pins: it says which", "Infrared receiver" in said[-1] and "hifiberry" not in config())
        before = config()
        click(switch("Turn off built-in Bluetooth"))
        idle()
        check("what is set by hand stays", config() == before and switch("Turn off built-in Bluetooth").property("on"))
        picture("extras")
        turn = items(lambda i: i.property("options") is not None and any(p.property("settingTitle") == "Rotation while starting" for p in above(i)))[0]
        click(turn, 0.35)
        idle()
        check("rotation", "video=HDMI-A-1:panel_orientation=right_side_up" in (bootfs / "cmdline.txt").read_text() and turn.property("value") == "90")
    return failed


def run_app(app, engine):
    try:
        walk(app, engine)
    except Exception:
        import traceback
        traceback.print_exc()
        print("FAIL", part, "stopped halfway")
    sys.stdout.flush()
    os._exit(bool(failed))


settings.run_app = run_app
settings.main()

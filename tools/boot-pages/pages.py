"""Clicks through the app Backup and config.txt on the page Startup and speed of Settings; run
by tools/boot-pages-test.sh. `sudo` is a pretend one that copies nothing, and
config.txt is a file in a temporary folder.

    python3 pages.py <lychee folder> <folder for the pictures> home|none|system|second|boot|network|power|advanced|tv

home: My files; none: no disk to back up to; system: the whole system, on a Pi; second: the same, for a
second computer; boot: Settings → Startup and speed; network and power: what raspi-config has on
those pages; advanced: Settings → Advanced on a Pi 5; tv: analogue video there on a Pi 4.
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
os.environ.update(LYCHEE_BOOTCONFIG_DIR=str(bootfs), LYCHEE_COMPUTER="pi4" if part == "tv" else "pi5",
                  PATH=f"{tools}:{os.environ['PATH']}")
(tools / "sudo").write_text(f'''#!/usr/bin/python3
import os, select, sys, time
a = sys.argv[1:]
if a[0] == "-n":
    if a[1].endswith("/lychee-bootconfig"):
        os.execv(sys.executable, [sys.executable, "-B", "{code}/session/lychee-bootconfig", *a[2:]])
    if a[1].endswith(("/lychee-system", "/lychee-boot", "/lychee-advanced")):
        open("{tools}/asked", "a").write(" ".join([os.path.basename(a[1]), *a[2:]]) + "\\n")
        sys.exit(0)
    if a[1].endswith("/lychee-backup"):
        open("{tools}/asked", "a").write(" ".join(a[1:]) + "\\n")
        if a[2] == "drive":
            print('{{"free": 9000000000, "size": 500000000000, "last": "2026-12-20T20:00:00+01:00"}}')
        for n in range(0, 101, 5) if a[2] != "drive" else ():
            print("progress", n, flush=True)
            time.sleep(0.05)
        sys.exit(0)
    sys.exit(1)
word = b""
while not word.endswith(b"\\n"):
    word += os.read(0, 1)
if word != b"right\\n":
    sys.exit("sudo: 1 incorrect password attempt")
if a[-1] == "-v":
    sys.exit(0)
if a[-1] == "never":
    open("{tools}/asked", "a").write(" ".join(a[a.index("--") + 1:]) + "\\n")
    sys.exit(0)
open("{tools}/asked", "a").write(" ".join(a[a.index("--") + 1:]) + "\\n")
print("stage prepare", flush=True)
for n in range(0, 101, 5):
    if n == 5: print("stage system", flush=True)
    print("progress", n, flush=True)
    if select.select([0], [], [], 0.15)[0]:
        sys.exit("stopped")
print("done")
''')
(tools / "sudo").chmod(0o755)
SETTINGS = ("boot", "network", "power", "advanced", "tv")
name = "settings" if part in SETTINGS else "backup"
sys.path[:0] = [str(code / "apps" / name), str(code / "apps/common")]
sys.argv = [str(code / "apps" / name / (name + ".py")), "--" + ("home" if part == "none" else "advanced" if part == "tv" else part if part in (*SETTINGS, "home") else "system")]
import disks     # noqa: E402
if part in SETTINGS:
    import boot              # noqa: E402
    import settings as tested      # noqa: E402
else:
    import backup as tested  # noqa: E402
from PySide6.QtCore import QCoreApplication, QEvent, QPointF, Qt  # noqa: E402
from PySide6.QtGui import QMouseEvent  # noqa: E402


def disk(name, tran, model, seq, mount, label, size=500):
    return {"name": name, "path": "/dev/" + name, "type": "disk", "tran": tran, "model": model, "size": size * GB, "disk-seq": seq,
            "ro": False, "mountpoints": [None], "children": [
                {"name": name + "1", "path": f"/dev/{name}1", "type": "part", "label": label, "fstype": "ext4", "size": size * GB,
                 "uuid": name, "fsused": GB, "fsavail": 9 * GB, "mountpoint": mount, "mountpoints": [mount]}]}


LSBLK = json.dumps({"blockdevices": [
    disk("mmcblk0", "mmc", None, 1, "/", "rootfs"), disk("sda", "usb", "Portable SSD", 7, None, "Photos"),
    disk("sdb", "usb", "Server disk", 8, "/srv/data", "Data"), disk("sdc", "usb", "Little stick", 9, None, "Old", 4),
    disk("sdd", "sata", "Built-in SSD", 10, None, "Windows")][:1 if part == "none" else None]})
real_run = disks.run


def pretend_run(*a, **k):
    return LSBLK if a[0] == "lsblk" else "/dev/mmcblk01" if a[0] == "findmnt" else real_run(*a, **k)


disks.run = tested.run = pretend_run
if part in SETTINGS:
    boot.run = pretend_run
    boot.Boot._connected = classmethod(lambda cls: ["HDMI-A-1"])
else:
    tested.can_copy = lambda: {"problem": "", "need": 20 * GB}
failed = 0


def check(what, ok):
    global failed
    failed += not ok
    print("ok  " if ok else "FAIL", what)


def walk(app, engine):
    win, context = engine.rootObjects()[0], engine._context
    b = context["tweaks" if part == "network" else "advanced" if part in ("advanced", "tv") else "boot" if part in SETTINGS else "tasks"]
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
        pump(lambda: b.property("busy" if part in SETTINGS else "what") in ("", None), 10)
        pump()

    pump(seconds=1.5)
    asked = tools / "asked"
    if part == "home":
        home = context["home"]
        # Not Data: the system uses it. Windows is a second disk in the computer.
        check("the drives to choose from", [d["label"][:6] for d in home.property("drives")] == ["Photos", "Old (4", "Window"])
        check("no back up without a drive", not home.property("state")["connected"])
        picture("home-empty")
        check("the first step is to choose one", find("text", "Step 1: choose a disk") is not None and button("Back up now") is None)
        click(find("objectName", "disk-sda"))
        idle()
        check("the drive is asked about", asked.read_text() == "/usr/libexec/lychee/lychee-backup drive /dev/sda1\n"
              and home.property("state")["hasBackup"])
        click(button("Back up now"))
        pump(lambda: b.property("percent") > 20, 5)
        picture("home-busy")
        win.close()
        pump()
        check("the window stays while it is busy", win.isVisible())
        idle()
        check("backed up", said[-1].startswith("Your files are backed up.") and "lychee-backup backup /dev/sda1\n" in asked.read_text())
        idle()
        picture("home")
        click(button("Choose another disk…"))
        check("another disk can be chosen, and nothing changes until then",
              find("objectName", "disk-sdc") is not None and button("Back up now") is None and home.property("state")["connected"])
        click(button("Cancel"))
        check("Cancel goes back", button("Back up now") is not None)
    elif part == "none":
        home = context["home"]
        check("without a disk it says to connect one, and why", home.property("drives") == [] and find("objectName", "connect") is not None
              and find("title", "Connect a USB disk") is not None and "keeps your files safe" in find("objectName", "connect").property("text")
              and button("Back up now") is None)
        picture("none")
        win.setProperty("page", "system")
        pump(seconds=1)
        check("the whole computer asks for a disk too", find("title", "Connect a disk") is not None and button("Copy…") is None)
        picture("none-system")
    elif part in ("system", "second"):
        system = context["system"]
        row = lambda name: find("objectName", "disk-/dev/" + name)      # noqa: E731
        check("only the free disks are offered", [t["value"] for t in system.property("targets")]
              == ["/dev/sda 7", "/dev/sdc 9"])
        click(row("sdc 9"))
        check("a disk that is too small cannot be chosen", button("Copy…") is None)
        click(row("sda 7"))
        if part == "second":
            click(items(lambda i: i.property("options") is not None)[0], 0.8)
        picture(part)
        click(button("Copy…"))
        check("it says what is lost", (sure := items(lambda i: str(i.property("title")).startswith("Erase "))) != []
              and "Portable SSD" in sure[0].property("title") and "500" in sure[0].property("title") and "Photos" in sure[0].property("hint"))
        picture(part + "-confirm")
        click(button("Erase and copy"))
        check("nothing without a password", b.property("what") == "" and not asked.exists())
        secret = find("placeholderText", "Your password")
        secret.setProperty("text", "wrong")
        click(button("Erase and copy"))
        idle()
        check("a wrong password copies nothing", said[-1:] == ["The password is not right."] and not asked.exists())
        click(button("Copy…"))
        check("the password is not kept", secret.property("text") == "")
        secret.setProperty("text", "right")
        click(button("Erase and copy"))
        pump(lambda: b.property("percent") > 20, 10)
        check("this disk, by its number", asked.read_text() == "/usr/libexec/lychee/lychee-copy /dev/sda 7" + (" second" if part == "second" else "") + "\n")
        picture(part + "-copying")
        click(button("Stop"))
        idle()
        check("stopped", said[-1].startswith("The copy is stopped. The other disk cannot"))
        click(button("Copy…"))
        secret.setProperty("text", "right")
        click(button("Erase and copy"))
        idle()
        check("ready", said[-1] == "The copy is ready." and system.property("ready") == "usb")
        check("the watcher of drives works again", not (Path(os.environ["XDG_RUNTIME_DIR"]) / "lychee-formatting").exists())
        picture(part + "-ready")
    elif part == "network":
        import tweaks
        file = bootfs / "proxy.sh"
        tweaks.PROXY = file
        field = lambda title: items(lambda i: i.property("placeholderText") is not None and any(     # noqa: E731
            p.property("settingTitle") == title for p in above(i)))[-1]
        click(switch("An address of its own without a router"))
        idle()
        check("an address of its own", asked.read_text().splitlines()[-1].startswith("lychee-system link-local o") and said[-1] == "This works after a restart.")
        check("no exceptions without a proxy server", find("settingTitle", "Not for these addresses") is None and button("Stop using it") is None)
        address = field("Address")
        address.setProperty("text", "me:secret@proxy:80")
        pump()
        before = asked.read_text()
        click(items(lambda i: i.property("label") == "Save")[-1])
        idle()
        check("a wrong address is not sent", asked.read_text() == before and said[-1].startswith("Check the address"))
        address.setProperty("text", "proxy.example.com:8080")
        pump()
        picture("proxy")
        file.write_text('export http_proxy="http://proxy.example.com:8080"\nexport no_proxy="localhost,127.0.0.1,.local"\n')
        click(items(lambda i: i.property("label") == "Save")[-1])
        idle()
        check("the proxy server is sent", asked.read_text().splitlines()[-1] == "lychee-system proxy http://proxy.example.com:8080 localhost,127.0.0.1,.local")
        check("the page shows what was saved", address.property("text") == "http://proxy.example.com:8080" and button("Save") is None)
        address.setProperty("text", "")
        pump()
        file.write_text("")
        click(button("Stop using it"))
        idle()
        check("and none again", asked.read_text().splitlines()[-1] == "lychee-system proxy off" and button("Stop using it") is None)
    elif part == "power":
        pump(lambda: not b.property("firmware").get("loading"), 10)
        click(switch("Completely off after shutting down"))
        idle()
        check("completely off", asked.read_text() in ("lychee-boot halt full\n", "lychee-boot halt standby\n"))
        picture("power")
    elif part == "tv":
        click(switch("Analogue video"))
        check("analogue video asks first, as HDMI goes off", find("settingTitle", "Turn HDMI off?") is not None and not asked.exists())
        picture("advanced-tv")
        click(button("Turn on"))
        idle()
        check("analogue video", asked.read_text() == "lychee-advanced composite on\n")
        check("two bootloaders are for a Pi 5", find("settingTitle", "Two copies of the bootloader") is None)
    elif part == "advanced":
        both = context["boot"]
        both.failed.connect(lambda t: said.append(t))
        both.done.connect(lambda t: said.append(t))

        def ready():
            pump(lambda: not both.property("busy") and not b.property("busy") and not both.property("firmware").get("loading"), 10)
            pump()
        last = lambda: asked.read_text().splitlines()[-1] if asked.exists() else ""      # noqa: E731
        ready()
        picture("advanced")
        for title, wanted in (("Log in over the serial port", "lychee-advanced serial-login o"), ("Network adapters keep their own name", "lychee-advanced net-names "),
                              ("Two copies of the bootloader", "lychee-advanced two-bootloaders o"), ("Analogue video", "lychee-advanced composite o"),
                              ("Start from the network", "lychee-boot network o"), ("Always show the network install screen", "lychee-boot install-screen a")):
            click(switch(title))
            ready()
            check(title, last().startswith(wanted) and said[-1] == "This works after a restart.")
        before = asked.read_text()
        click(button("Reset…"))
        check("the bootloader asks first", button("Reset") is not None and asked.read_text() == before)
        picture("advanced-reset")
        click(button("Cancel"))
        check("Cancel changes nothing", button("Reset") is None and asked.read_text() == before)
        click(button("Reset…"))
        click(button("Reset"))
        ready()
        check("the bootloader is reset", last() == "lychee-boot firmware reset")
        click(switch("Test versions (beta)"))
        check("beta asks first", last() == "lychee-boot firmware reset" and find("settingTitle", "Use test versions?") is not None)
        click(button("Turn on"))
        ready()
        check("beta", last() == "lychee-advanced beta on")
        admin = "Administrator without a password"
        click(switch(admin))
        secret = lambda: find("placeholderText", "Your password")       # noqa: E731
        check("without a password asks for yours", secret() is not None and last() == "lychee-advanced beta on")
        click(button("Turn on"))
        check("nothing without it", last() == "lychee-advanced beta on" and not b.property("busy"))
        picture("advanced-admin")
        secret().setProperty("text", "wrong")
        click(button("Turn on"))
        ready()
        check("a wrong password changes nothing", last() == "lychee-advanced beta on" and said[-1] == "The password is not right." and secret() is None)
        click(switch(admin))
        check("the password is not kept", secret().property("text") == "")
        secret().setProperty("text", "right")
        click(button("Turn on"))
        ready()
        check("with the right one", last().endswith("lychee-advanced admin-password never") and said[-1] == "The system no longer asks for your password.")
    else:
        def order(now, chosen):     # as read from the bootloader
            b._got_firmware({"order": now, "pendingOrder": chosen, "pending": bool(chosen), "written": bool(chosen)})
            pump()
            return [find("settingTitle", t).property("hint") for t in ("Started from", "Try first")]
        now, first = order("0xf146", "")
        check("the order is only under Try first", now == "" and first.startswith("The order it tries: NVMe SSD → USB drive → SD card."))
        now, first = order("0xf146", "0xf461")
        check("a new order replaces the old one at once", now == "" and first.startswith("From the next restart: SD card → NVMe SSD → USB drive.")
              and "The order it tries" not in first)
        show(find("settingTitle", "Try first"))
        picture("order")
        click(switch("Keep the logs after a restart"))
        pump(seconds=1)
        check("the logs", asked.read_text() in ("lychee-system logs keep\n", "lychee-system logs forget\n"))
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


tested.run_app = run_app
tested.main()

"""Clicks through "Forget changes at restart" on the page Startup and speed; run by
tools/overlay-test.sh. `sudo` and raspi-config are pretend ones, with their state in files.

    python3 page.py <lychee folder> <folder for the pictures>
"""
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path

code, out = Path(sys.argv[1]), sys.argv[2]
tools = Path(tempfile.mkdtemp())
(tools / "sudo").write_text(f'''#!/bin/sh
echo "$*" >> {tools}/asked
sleep 0.3
case "$*" in
  *"install overlayroot") [ -e {tools}/offline ] && {{ echo "No network" >&2; exit 1; }}; touch {tools}/installed ;;
  *"overlay on") touch {tools}/chosen ;;
  *"overlay off") rm -f {tools}/chosen {tools}/locked ;;
esac
''')
(tools / "raspi-config").write_text(f'''#!/bin/sh
case "$2" in
  get_overlay_conf) [ -e {tools}/chosen ]; echo $? ;;
  get_bootro_*) [ -e {tools}/locked ]; echo $? ;;
  *) echo 1 ;;
esac
''')
(tools / "dpkg-query").write_text(f"#!/bin/sh\n[ -e {tools}/installed ] && printf installed\n")
(tools / "systemctl").write_text(f'#!/bin/sh\n[ "$1" = reboot ] && echo "$*" >> {tools}/restart\n')
for f in tools.iterdir():
    f.chmod(0o755)
os.environ["PATH"] = f"{tools}:{os.environ['PATH']}"
sys.path[:0] = [str(code / "apps/settings"), str(code / "apps/common")]
sys.argv = ["settings.py", "--performance"]
import settings  # noqa: E402
from PySide6.QtCore import QCoreApplication, QEvent, QPointF, Qt  # noqa: E402
from PySide6.QtGui import QMouseEvent  # noqa: E402

on_now = False
settings.forgets_changes = lambda: on_now
failed = 0


def check(what, ok):
    global failed
    failed += not ok
    print("ok   page:" if ok else "FAIL page:", what)


def walk(app, engine):
    global on_now
    win, p = engine.rootObjects()[0], engine._context["performance"]
    said = []
    p.failed.connect(lambda t: said.append(t))
    p.done.connect(lambda t: said.append(t))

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
        return next(iter(items(lambda i: i.property(prop) == value)), None)

    def above(item):
        while item := item.parentItem():
            yield item

    def click(item):
        at = item.mapToScene(QPointF(item.width() / 2, item.height() / 2))
        for kind, held in ((QEvent.Type.MouseButtonPress, Qt.MouseButton.LeftButton), (QEvent.Type.MouseButtonRelease, Qt.MouseButton.NoButton)):
            QCoreApplication.sendEvent(win, QMouseEvent(kind, at, win.mapToGlobal(at), Qt.MouseButton.LeftButton, held, Qt.KeyboardModifier.NoModifier))
        pump()

    def switch():
        return items(lambda i: i.property("on") is not None and any(
            a.property("settingTitle") == "Forget changes at restart" for a in above(i)))[0]

    def hint():
        return find("title", "Forget changes at restart").property("hint")

    def idle():
        pump(lambda: p.property("busy") == "", 10)
        pump(seconds=0.4)

    def picture(name):
        pump(seconds=0.3)
        subprocess.run(["grim", f"{out}/overlay-{name}.png"])

    def restarted(now):     # the Pi started again
        global on_now
        on_now = now
        p.refresh()
        pump()

    asked = lambda: (tools / "asked").read_text() if (tools / "asked").exists() else ""   # noqa: E731
    pump(seconds=1.5)
    check("off", not switch().property("on") and find("label", "Restart now") is None)
    click(switch())
    check("it asks first and says what is lost", find("label", "Install and turn on") is not None and asked() == "")
    picture("ask")
    click(find("label", "Cancel"))
    check("Cancel changes nothing", not switch().property("on") and asked() == "")
    (tools / "offline").touch()
    click(switch())
    click(find("label", "Install and turn on"))
    check("it says that it installs", hint().startswith("Installing"))
    idle()
    check("no network: nothing is turned on", said[-1] == "Installing did not work: No network" and "overlay on" not in asked())
    (tools / "offline").unlink()
    click(switch())
    click(find("label", "Install and turn on"))
    idle()
    check("on from the next restart", switch().property("on") and hint().startswith("On from the next restart"))
    picture("waiting")
    click(switch())
    idle()
    check("back off: nothing to wait for", not switch().property("on") and find("label", "Restart now") is None
          and said[-1] == "Nothing changes at the next restart.")
    click(switch())
    click(find("label", "Turn on"))
    idle()
    click(find("label", "Restart now"))
    check("one click does not restart", not (tools / "restart").exists())
    click(find("label", "Click once more"))
    pump(lambda: (tools / "restart").exists(), 3)
    check("two clicks restart", (tools / "restart").exists() and (tools / "restart").read_text() == "reboot\n")
    restarted(True)
    check("it is on", hint().startswith("This is on") and find("label", "Restart now") is None)
    picture("on")
    win.setProperty("page", "sound")
    pump(seconds=0.5)
    banner = items(lambda i: i.objectName() == "forgets")
    check("the other pages say so", len(banner) == 1 and banner[0].height() > 20)
    picture("banner")
    click(banner[0])
    pump(seconds=0.5)
    check("and lead here, with the switch in view", win.property("page") == "boot" and 0 <= switch().mapToScene(QPointF(0, 0)).y() < win.height() - 40 and not items(lambda i: i.objectName() == "forgets"))
    click(switch())
    idle()
    check("off from the next restart", not switch().property("on") and hint().startswith("Off from the next restart")
          and find("label", "Restart now") is not None)
    picture("turning-off")
    restarted(False)
    check("and off", find("label", "Restart now") is None and hint().startswith("Every restart"))
    (tools / "locked").touch()
    restarted(False)
    click(find("label", "Make it writable"))
    idle()
    check("a locked boot partition can be opened", said[-1] == "The boot partition can be written again."
          and find("label", "Make it writable") is None)


def run_app(app, engine):
    try:
        walk(app, engine)
    except Exception:
        import traceback
        traceback.print_exc()
        print("FAIL page: stopped halfway")
    sys.stdout.flush()
    os._exit(bool(failed))


settings.run_app = run_app
settings.main()

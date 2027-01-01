"""Mail with pretend mails in every theme: does nothing become read by itself, and pictures of read and unread mails and of
the bar about blocked pictures. For tools/accounts-test.sh look."""
import json
import os
import subprocess
import sys
import time
from pathlib import Path

import gi
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi  # noqa: E402

sys.path.insert(0, "/src/apps/common")
import themes  # noqa: E402

bad, out = 0, os.environ.get("SHOT", "")


def check(what, good, info=""):
    global bad
    print("ok  " if good else "FAIL", what, "" if good else info, flush=True)
    bad += not good


def until(good, seconds):
    end = time.monotonic() + seconds
    while not (found := good()) and time.monotonic() < end:
        time.sleep(0.2)
    return found


def setting(desktop):
    return subprocess.run(["gsettings", "get", "org.gnome.Geary", "autoselect"], capture_output=True, text=True, env=os.environ | {"XDG_CURRENT_DESKTOP": desktop}).stdout.strip()


check("in Lychee a mail is not opened by itself", setting("Lychee:labwc:wlroots") == "false", setting("Lychee:labwc:wlroots"))
check("… in another desktop Mail keeps its own way", setting("GNOME") == "true", setting("GNOME"))
subprocess.run(["gsettings", "set", "org.gnome.Geary", "autoselect", "true"])
check("… and your own choice wins", setting("Lychee:labwc:wlroots") == "true")
subprocess.run(["gsettings", "reset", "org.gnome.Geary", "autoselect"])


def theme(name, mode, high=False):
    t = themes.THEMES[name]
    (Path.home() / ".config/lychee/accessibility.json").write_text(json.dumps({"highContrast": high}))
    subprocess.run(["sh", "/src/session/lychee-theme", name, t["accent"], t["dark"], t["soft"], mode], capture_output=True)


def all_of(node, role, found=None):
    found = [] if found is None else found
    for i in range(node.get_child_count() if node else 0):
        child = node.get_child_at_index(i)
        if child:
            if child.get_role_name() == role:
                found.append(child)
            all_of(child, role, found)
    return found


def mail_list():
    desktop = Atspi.get_desktop(0)
    for i in range(desktop.get_child_count()):
        app = desktop.get_child_at_index(i)
        if app and "geary" in (app.get_name() or "").lower():
            lists = [b for b in all_of(app, "list box") if b.get_child_count() >= 7]
            if lists:
                return lists[0]
    return None


subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "toolkit-accessibility", "true"])
for key, value in (("window-width", "1400"), ("window-height", "800")):
    subprocess.run(["gsettings", "set", "org.gnome.Geary", key, value])
theme("Lychee", "light")
mail = subprocess.Popen(["geary"], stdout=open("/tmp/geary.log", "w"), stderr=subprocess.STDOUT)
rows = until(mail_list, 25)
check("Mail shows the pretend mails", rows, Path("/tmp/geary.log").read_text()[-800:])


def in_dock():      # the number that the Dock shows on the icon of Mail, from the real database of Mail
    return json.loads(subprocess.run(["/src/session/lychee-unread-mail"], capture_output=True, text=True).stdout or "{}").get("count")


if not rows:
    if out:
        subprocess.run(["grim", out + "/mail-failed.png"])
    desktop = Atspi.get_desktop(0)
    for app in [desktop.get_child_at_index(i) for i in range(desktop.get_child_count())]:
        print("note", app and app.get_name(), app and [(b.get_child_count(), b.get_name()) for b in all_of(app, "list box")])
    sys.exit(1)
time.sleep(4)


def chosen():
    return [i for i in range(rows.get_child_count()) if rows.get_child_at_index(i).get_state_set().contains(Atspi.StateType.SELECTED)]


check("no mail is opened by itself", not chosen(), chosen())
if out:
    subprocess.run(["grim", out + "/mail-start.png"])
unread = Path("/src/tools/accounts/mails.py").read_text().count("\n    (False, ") * len(list((Path.home() / ".local/share/geary").glob("*/geary.db")))
check(f"the Dock knows the {unread} unread mails of all accounts", until(lambda: in_dock() == unread, 10), in_dock())
rows.get_selection_iface().select_child(0)            # the newest, with pictures from the internet
check("a mail can be opened", until(chosen, 5) == [0], chosen())
time.sleep(3)
if not out:                                        # not in the pictures: there the second one is unread
    rows.get_selection_iface().select_child(1)
    check("and the Dock counts one less when one is read", until(lambda: in_dock() == unread - 1, 15), in_dock())
if out:
    for name in themes.THEMES:                     # with Mail open: it must follow at once
        for mode in ("light", "dark"):
            theme(name, mode)
            time.sleep(1.5)
            subprocess.run(["grim", f"{out}/mail-{name}-{mode}.png"])
    for mode in ("light", "dark"):                 # the marks of high contrast come when Mail starts
        mail.terminate()
        mail.wait()
        theme("Lychee", mode, True)
        mail = subprocess.Popen(["geary"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        check(f"Mail starts again with high contrast, {mode}", rows := until(mail_list, 15))
        time.sleep(1)
        if rows:
            rows.get_selection_iface().select_child(0)
        time.sleep(2)
        subprocess.run(["grim", f"{out}/mail-Lychee-{mode}-high.png"])
mail.terminate()
sys.exit(bool(bad))

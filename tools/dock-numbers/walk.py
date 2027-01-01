#!/usr/bin/env python3
"""The numbers in the Dock, inside tools/dock-numbers-test.sh.

Usage: walk.py <code folder> <output folder> <part>   (notes, own, mail or look; what the shell says aloud is in $HOME/spoken)
"""
import json
import os
import sqlite3
import subprocess
import sys
import time
from pathlib import Path

code, out, part = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
sys.path.insert(0, str(code / "desktop-icons"))
from mouse import HEIGHT, WIDTH, Mouse   # noqa: E402

home = Path.home()
config = home / ".config/lychee"
MAIL, CHAT, OTHER = "org.gnome.Geary", "org.example.App", "org.other.App"
wrong = 0


def ipc(*args):
    r = subprocess.run(["qs", "-p", str(code / "shell"), "ipc", "call", *args], capture_output=True, text=True, timeout=5)
    return (r.stdout or r.stderr).strip()


def check(what, good, seen=""):
    global wrong
    wrong += not good
    print(("ok   " if good else "FAIL ") + what + ("" if good else f": {seen}"), flush=True)


def number(app, wanted, what, wait=3.0):
    """Waits until the icon of the app shows this number (and its words)."""
    end = time.time() + wait
    while (seen := ipc("dock", "number", app)) != str(wanted).strip() and time.time() < end:
        time.sleep(0.2)
    check(what, seen == str(wanted).strip(), f"{seen!r}, not {wanted!r}")


def send(name, title, *more):
    r = subprocess.run(["notify-send", "-p", "-a", name, *more, title, "Pretend"], capture_output=True, text=True, check=False)
    time.sleep(0.2)
    return r.stdout.strip()


def choose(**values):
    (config / "notifications.json").write_text(json.dumps(values))
    time.sleep(0.6)


def picture(name):
    subprocess.run(["grim", "-g", f"{WIDTH // 2 - 500},{HEIGHT - 170} 1000x170", str(out / f"numbers-{name}.png")], check=False)


def news(n):
    return "1 new notification" if n == 1 else f"{n} new notifications"


def mails(n):
    return "1 unread mail" if n == 1 else f"{n} unread mails"


# A program that stays on the bus and gives a number itself
LAUNCHER = """
import sys
from gi.repository import Gio, GLib
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
for line in sys.stdin:
    app, values = eval(line)
    bus.emit_signal(None, "/pretend", "com.canonical.Unity.LauncherEntry", "Update", GLib.Variant("(sa{sv})",
        (f"application://{app}.desktop", {k: GLib.Variant("b" if isinstance(v, bool) else "d" if isinstance(v, float) else "x", v) for k, v in values.items()})))
    bus.flush_sync()
"""
WINDOW = """
import sys
from PySide6.QtGui import QGuiApplication, QRasterWindow
app = QGuiApplication(sys.argv); app.setDesktopFileName(sys.argv[1])
w = QRasterWindow(); w.setTitle("Pretend"); w.resize(300, 200); w.show(); app.exec()
"""


def launcher():
    return subprocess.Popen(["/usr/bin/python3", "-c", LAUNCHER], stdin=subprocess.PIPE, text=True)


def tell(program, app, **values):
    program.stdin.write(repr((app, {k.replace("_", "-"): v for k, v in values.items()})) + "\n")
    program.stdin.flush()


def window(app):
    p = subprocess.Popen(["/usr/bin/python3", "-c", WINDOW, app], stderr=subprocess.DEVNULL)
    time.sleep(2)
    return p


# Mail: a pretend mailbox, with the tables of Geary 46 that matter
data, settings = home / ".local/share/geary", home / ".config/geary"


def account(name, unread, status="enabled"):
    (settings / name).mkdir(parents=True)
    (settings / name / "geary.ini").write_text(f"[Metadata]\nversion=1\nstatus={status}\n\n[Account]\nlabel=100% pretend\n")
    (data / name).mkdir(parents=True)
    base = sqlite3.connect(data / name / "geary.db")
    base.executescript(f"""
        CREATE TABLE FolderTable (id INTEGER PRIMARY KEY, name TEXT NOT NULL, parent_id INTEGER, unread_count INTEGER DEFAULT 0);
        CREATE TABLE MessageTable (id INTEGER PRIMARY KEY, body TEXT, flags TEXT);
        CREATE TABLE MessageLocationTable (id INTEGER PRIMARY KEY, message_id INTEGER, folder_id INTEGER, ordering INTEGER, remove_marker INTEGER DEFAULT 0);
        INSERT INTO FolderTable (name, parent_id, unread_count) VALUES ('INBOX', NULL, 99), ('Spam', NULL, 40), ('Inbox', 2, 50);""")
    for n in range(30):      # unread in the inbox: as many as asked; the same number in the other folders, and one that is being deleted
        for folder in (1, 2, 3):
            mail = base.execute("INSERT INTO MessageTable (body, flags) VALUES ('x', ?)", ("\\Recent" if n < unread else "\\Recent \\Seen",)).lastrowid
            base.execute("INSERT INTO MessageLocationTable (message_id, folder_id, ordering) VALUES (?, ?, ?)", (mail, folder, n))
    gone = base.execute("INSERT INTO MessageTable (flags) VALUES ('')").lastrowid
    base.execute("INSERT INTO MessageLocationTable (message_id, folder_id, ordering, remove_marker) VALUES (?, 1, 99, 1)", (gone,))
    base.commit()
    return base


def unread(base, n):
    base.execute("""UPDATE MessageTable SET flags = CASE WHEN (SELECT ordering FROM MessageLocationTable WHERE message_id = MessageTable.id) < ?
        THEN '\\Recent' ELSE '\\Seen \\Recent' END WHERE id IN (SELECT message_id FROM MessageLocationTable WHERE folder_id = 1 AND remove_marker = 0)""", (n,))
    base.commit()


def notes():
    """Notifications."""
    number(CHAT, "0", "no number at the start")
    send("Whatever", "One", "-h", f"string:desktop-entry:{CHAT}")
    second = send("Whatever", "Two", "-h", f"string:desktop-entry:{CHAT}.desktop")
    number(CHAT, f"2 {news(2)}", "an app is found by its id, as Flatpak gives it")
    number(OTHER, "0", "another app whose id also ends in .App has no number")
    send("Telegram", "Hi", "-h", "string:desktop-entry:org.telegram.desktop")
    number("org.telegram.desktop", f"1 {news(1)}", "an id that ends in .desktop itself")
    send("Market", "Updates are ready")
    number("lychee-market", f"1 {news(1)}", "an app of our own is found by its name")
    send("Drives", "Ready", "-h", "string:desktop-entry:lychee-drives")
    number("lychee-drives", f"1 {news(1)}", "Drives")
    send("Geary", "New mail")
    number(MAIL, f"1 {news(1)}", "Mail without a mailbox: its notifications count")
    send("Market", "Briefly", "-e")
    number("lychee-market", f"1 {news(1)}", "a passing notification does not count")
    send("Nobody knows", "Hello")
    check("a sender that is no app belongs to no icon", ipc("dock", "appOf", "", "Nobody knows") == "", ipc("dock", "appOf", "", "Nobody knows"))
    subprocess.run(["gdbus", "call", "--session", "-d", "org.freedesktop.Notifications", "-o", "/org/freedesktop/Notifications",
                    "-m", "org.freedesktop.Notifications.CloseNotification", second], capture_output=True, check=False)
    number(CHAT, f"1 {news(1)}", "a notification that is taken back no longer counts")
    choose(dnd=True)
    number(CHAT, "0", "Do not disturb: no numbers")
    choose()
    number(CHAT, f"1 {news(1)}", "and they come back after it")
    choose(off=["Chat example"])
    number(CHAT, "0", "no number for an app that may not notify")
    choose()
    one = window(CHAT)
    number(CHAT, "0", "opening the app takes the number away")
    number("lychee-market", f"1 {news(1)}", "but not that of another app")
    send("x", "While you look", "-h", f"string:desktop-entry:{CHAT}")
    number(CHAT, "0", "nothing is counted for the app in front")
    two = window(OTHER)
    send("x", "While you look elsewhere", "-h", f"string:desktop-entry:{CHAT}")
    number(CHAT, f"1 {news(1)}", "behind another window it counts again")
    two.terminate()
    number(CHAT, "0", "the app comes to the front again", 4)
    one.terminate()
    time.sleep(0.5)
    for n in range(12):
        send("Market", f"Message {n}")
    number("lychee-market", f"13 {news(13)}", "many: 9+ on the icon, 13 in words")
    ipc("quickpanel", "open")
    number("lychee-market", "0", "the quick panel shows them all, so the numbers go away")
    ipc("quickpanel", "close")


def own():
    """Apps that give a number themselves."""
    program = launcher()
    tell(program, CHAT, progress=0.5, progress_visible=True)
    send("x", "One", "-h", f"string:desktop-entry:{CHAT}")
    number(CHAT, f"1 {news(1)}", "only progress is no number: the notifications count")
    tell(program, CHAT, count=5, count_visible=True)
    number(CHAT, "5 5", "the number of the app itself goes first")
    tell(program, CHAT, count=7)
    number(CHAT, "7 7", "it changes")
    tell(program, CHAT, count_visible=False)
    number(CHAT, "0", "the app hides it")
    tell(program, CHAT, count=4, count_visible=True)
    number(CHAT, "4 4", "and shows it again")
    program.stdin.close()
    program.wait()
    number(CHAT, f"1 {news(1)}", "the app stopped: its number goes away")


def mail():
    """The unread mails of Mail."""
    first = account("account_01", 3)
    number(MAIL, f"3 {mails(3)}", "the first account of Mail: its unread mails, without spam", 14)
    second = account("account_02", 2)
    number(MAIL, f"5 {mails(5)}", "two accounts together", 14)
    third = account("account_03", 20, "disabled")
    time.sleep(7)
    number(MAIL, f"5 {mails(5)}", "an account that is off does not count")
    send("Geary", "New mail")
    number(MAIL, f"5 {mails(5)}", "its notifications are not counted on top")
    opened = window(MAIL)
    number(MAIL, f"5 {mails(5)}", "opening Mail does not make mails read")
    opened.terminate()
    unread(second, 0)
    unread(first, 1)
    number(MAIL, f"1 {mails(1)}", "reading mails lowers the number", 8)
    time.sleep(6)
    looks = home / "looks"
    before = len(looks.read_text())
    time.sleep(8)
    check("nothing runs while the mailbox does not change", len(looks.read_text()) == before)
    end = time.time() + 15
    while time.time() < end:
        unread(first, 12)
        time.sleep(0.05)
    ran = (len(looks.read_text()) - before) // 2
    check("a mailbox that changes all the time is read once in five seconds", 1 <= ran <= 4, ran)
    number(MAIL, f"12 {mails(12)}", "and the number is right afterwards", 8)
    first.execute("BEGIN EXCLUSIVE")
    os.utime(data / "account_01/geary.db")
    time.sleep(9)
    number(MAIL, f"12 {mails(12)}", "a mailbox that is busy keeps its number")
    first.rollback()

    first.execute("ALTER TABLE MessageTable RENAME COLUMN flags TO something_new")
    second.execute("ALTER TABLE MessageTable RENAME COLUMN flags TO something_new")
    first.commit()
    second.commit()
    send("Geary", "New mail")
    number(MAIL, f"1 {news(1)}", "a newer Mail that keeps it elsewhere: back to its notifications", 9)


def look():
    """How it looks and sounds."""
    account("account_01", 12)
    number(MAIL, f"12 {mails(12)}", "the unread mails", 14)
    send("Market", "Updates are ready")
    send("Chromium", "Download finished")
    tell(program := launcher(), "lychee-music", count=3, count_visible=True)
    (home / "Desktop").mkdir(exist_ok=True)
    (home / "Desktop/old.txt").write_text("x")
    subprocess.run(["gio", "trash", str(home / "Desktop/old.txt")], check=False)
    spoken = home / "spoken"
    ipc("compass", "open")
    ipc("compass", "search", "Mail")
    time.sleep(2)
    said = spoken.read_text() if spoken.exists() else ""
    check("the screen reader hears it with the app", "12 unread mails" in said, said[-200:])
    ipc("compass", "close")
    time.sleep(5)
    mouse = Mouse()
    left = (WIDTH - int(ipc("dock", "width"))) / 2
    mouse.move(left + 15 + 54 + 10 + 1 + 10 + 60 + 25, HEIGHT - 14 - 37)      # the second app
    time.sleep(1)
    picture("light")
    ipc("theme", "mode", "dark")
    time.sleep(4)
    picture("dark")
    ipc("theme", "mode", "light")
    (config / "accessibility.json").write_text('{"highContrast": true}')
    (config / "text-size").write_text("1.5")
    time.sleep(4)
    picture("contrast-large")
    (config / "accessibility.json").write_text("{}")
    (config / "text-size").write_text("1")
    program.stdin.close()


{"notes": notes, "own": own, "mail": mail, "look": look}[part]()
sys.exit(1 if wrong else 0)

"""Uses the page Online accounts of Settings with the keyboard, with the real GNOME Online Accounts and keyring
and pretend providers. For tools/accounts-test.sh."""
import os
import subprocess
import sys
import time
from pathlib import Path

sys.path[:0] = ["/src/apps/settings", "/src/apps/common"]
from PySide6.QtCore import QCoreApplication, QEvent, QEventLoop, Qt, QTimer  # noqa: E402
from PySide6.QtGui import QKeyEvent  # noqa: E402

import settings  # noqa: E402

KEEP = "keep" in sys.argv[1:]          # leaves the accounts, for apps.py
sys.argv = ["settings", "--accounts"]
WRONG, bad = "wrong-one", 0
CONFIG = Path.home() / ".config/goa-1.0/accounts.conf"


def check(what, good, info=""):
    global bad
    print("ok  " if good else "FAIL", what, "" if good else info, flush=True)
    bad += not good
    if not good:            # what comes after it would only wait for nothing
        os._exit(1)


def wait(seconds):
    loop = QEventLoop()
    QTimer.singleShot(int(seconds * 1000), loop.quit)
    loop.exec()


def picture(name):
    """With SHOT=<folder>: what the page looks like now."""
    if os.environ.get("SHOT"):
        wait(4)             # the message at the bottom is gone by then
        subprocess.run(["grim", f"{os.environ['SHOT']}/{name}.png"])


def until(good, seconds=25):
    end = time.monotonic() + seconds
    while not good() and time.monotonic() < end:
        wait(0.05)
    return bool(good())


def use(_app, engine):
    window, accounts = engine.rootObjects()[0], engine._context["accounts"]
    said = []
    accounts.failed.connect(lambda t: said.append("FAILED " + t))
    accounts.done.connect(said.append)

    def seen():
        found, todo = [], [window.contentItem()]
        while todo:
            item = todo.pop()
            if item.isVisible():
                todo += item.childItems()
                found.append(item)
        return found

    def items(name):
        return [i for i in seen() if i.objectName() == name]

    def texts():
        return "\n".join(t for t in (i.property("text") for i in seen()) if isinstance(t, str))

    def key(code, text="", shift=False):
        for kind in (QEvent.Type.KeyPress, QEvent.Type.KeyRelease):
            QCoreApplication.sendEvent(window, QKeyEvent(kind, code, Qt.KeyboardModifier.ShiftModifier if shift else Qt.KeyboardModifier.NoModifier, text))

    def write(text):
        for c in text:
            key(Qt.Key.Key_unknown, c)

    def focus():
        """The name of what has the keyboard (a field is inside its line)."""
        item = window.activeFocusItem()
        while item is not None and not item.objectName():
            item = item.parentItem()
        return item.objectName() if item is not None else ""

    def tab_to(name, most=60):
        for _nr in range(most):
            if focus() == name:
                return True
            key(Qt.Key.Key_Tab, "\t")
        return False

    def press(name):
        if not until(lambda: items(name), 5):
            return check(f"there is a button {name}", False, texts())
        if not tab_to(name):
            return check(f"Tab comes to {name}", False, focus())
        key(Qt.Key.Key_Space, " ")
        wait(0.1)

    def fill(**fields):
        for name, text in fields.items():
            if not tab_to(name):
                return check(f"Tab comes to {name}", False, focus())
            window.activeFocusItem().setProperty("text", "")
            write(text)

    def says(what, words, seconds=40):
        check(what, until(lambda: said and words in said[-1], seconds), said)
        until(lambda: accounts.property("busy") == "", 5)

    window.requestActivate()
    check("the window has the keyboard", until(window.isActive, 10))
    until(lambda: items("add-mail"))
    check("the page is there, without accounts", bool(items("add-mail")) and not items("accountRemove"), texts())

    picture("empty")
    press("add-mail")
    check("the first field has the keyboard", focus() == "accountAddress", focus())
    key(Qt.Key.Key_Return, "\r")
    says("nothing filled in", "FAILED Fill in all")
    fill(accountAddress="anna@example.test", accountPerson="Anna Bakker", accountPassword=WRONG)
    key(Qt.Key.Key_Return, "\r")
    says("a wrong password", "FAILED imap.example.test does not accept")
    check("nothing is kept, and the fields stay", "Account" not in (CONFIG.read_text() if CONFIG.exists() else "") and bool(items("accountPassword")))
    fill(accountPassword="pass wörd 1")
    press("accountAdd")
    says("a mail account", "anna@example.test is added")
    check("the page shows it and the form is gone", until(lambda: "Mail account" in texts() and not items("accountPassword"), 5), texts())
    press("add-mail")
    fill(accountAddress="Anna@example.test", accountPassword="pass wörd 1")
    key(Qt.Key.Key_Return, "\r")
    says("the same one again", "is already there")
    fill(accountAddress="x@nothing.test", accountPassword="x")
    key(Qt.Key.Key_Return, "\r")
    says("servers that are not found", "were not found")
    check("then it asks for them, with the keyboard there", until(lambda: focus() == "accountImap", 3), focus())
    picture("mail")
    fill(accountAddress="nomail@example.test", accountPassword="x", accountImap="plain.example.test", accountSmtp="plain.example.test:2525")
    key(Qt.Key.Key_Return, "\r")
    says("servers by hand, one without encryption", "FAILED")
    check("… and nothing is kept of that", "nomail" not in CONFIG.read_text())
    fill(accountAddress="anna@guess.test", accountPassword="guess1", accountImap="imap.guess.test", accountSmtp="smtp.guess.test")
    key(Qt.Key.Key_Return, "\r")
    says("servers by hand that are right", "anna@guess.test is added")

    press("add-icloud")
    fill(accountAddress="bea@icloud.com", accountPassword=WRONG)
    key(Qt.Key.Key_Return, "\r")
    says("iCloud with the ordinary password", "app-specific")
    fill(accountPassword="abcd-efgh")
    key(Qt.Key.Key_Return, "\r")
    says("iCloud", "bea@icloud.com is added. Mail and Calendar")
    mine = [a for a in accounts.property("accounts") if a["name"] == "bea@icloud.com"]
    check("it is one account, for mail and calendar", len(mine) == 1 and mine[0]["mail"] and mine[0]["calendar"] and mine[0]["service"] == "iCloud", mine)
    press("add-icloud")
    fill(accountAddress="only@icloud.com", accountPassword="ijkl-mnop")
    key(Qt.Key.Key_Return, "\r")
    says("iCloud without mail", "for the calendar only")

    press("add-nextcloud")
    check("Nextcloud asks for a server first", focus() == "accountServer", focus())
    fill(accountServer="https://cloud.example.test/index.php/apps/files", accountUser="anna", accountPassword="cal1")
    key(Qt.Key.Key_Return, "\r")
    says("Nextcloud", "anna@cloud.example.test is added")
    press("add-calendar")
    fill(accountServer="calendar.example.test", accountUser="anna", accountPassword="cal1")
    key(Qt.Key.Key_Return, "\r")
    says("a calendar", "anna@calendar.example.test is added")

    accounts.use("icloud bea@icloud.com", "mail", False)
    mine = [a for a in accounts.property("accounts") if a["name"] == "bea@icloud.com"][0]
    check("Mail can be turned off for it", not mine["mail"] and mine["calendar"] and mine["hasMail"], mine)
    accounts.use("icloud bea@icloud.com", "mail", True)

    calendar = next(a["key"] for a in accounts.property("accounts") if a["name"] == "anna@calendar.example.test")
    accounts.signIn(calendar, WRONG)
    says("a new password that is wrong", "does not accept")
    accounts.signIn(calendar, "cal1")
    says("a new password", "The new password of anna@calendar.example.test works")
    accounts.signIn("icloud bea@icloud.com", "abcd-efgh")
    says("a new password for both parts of iCloud", "The new password of bea@icloud.com works")

    picture("accounts")
    config = CONFIG.read_text()
    secrets = ("pass w", "abcd-efgh", "ijkl-mnop", "cal1", "guess1", WRONG)
    check("no password in a file of the accounts", not any(s in config for s in secrets), config)
    found = [str(p) for p in Path.home().rglob("*") if p.is_file() and any(s.encode() in p.read_bytes() for s in secrets)]
    check("… nor anywhere in the home folder", not found, found)
    check("and certificates are always checked", "SslErrors=true" not in config)

    if not KEEP:
        while accounts.property("accounts"):
            count, name = len(accounts.property("accounts")), accounts.property("accounts")[0]["name"]
            press("accountRemove")
            check(f"one press does not remove {name}", len(accounts.property("accounts")) == count)
            key(Qt.Key.Key_Space, " ")
            if not until(lambda: len(accounts.property("accounts")) < count, 10):
                check(f"{name} is removed", False, said)
                break
        check("all removed with a second press", not accounts.property("accounts"))
        check("… also from the service", "Account " not in CONFIG.read_text(), CONFIG.read_text())
    wait(0.5)
    os._exit(0)             # without taking the window apart, which complains


settings.run_app = use
sys.exit(bool(settings.main()))

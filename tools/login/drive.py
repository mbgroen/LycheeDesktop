#!/usr/bin/env python3
"""Uses the login screen with pretend keys and a pretend mouse, inside
tools/login-test.sh: chooses people, types a password and looks at what stays on
the screen. Usage: drive.py <code folder> <output folder>, with
LYCHEE_GREETER_PEOPLE set.
"""
import os
import sys
from pathlib import Path

code, out = Path(sys.argv[1]), Path(sys.argv[2])
sys.argv = [str(code / "apps/greeter/greeter.py"), "--demo"]
sys.path.insert(0, str(code / "apps/greeter"))

import greeter as screen                                         # noqa: E402
from PySide6.QtCore import QCoreApplication, QEvent, QEventLoop, QPoint, QPointF, Qt, QTimer   # noqa: E402
from PySide6.QtGui import QKeyEvent, QMouseEvent               # noqa: E402
from PySide6.QtQml import QQmlExpression                        # noqa: E402

PEOPLE = [p.strip() for p in os.environ["LYCHEE_GREETER_PEOPLE"].split(",")]
failed = []


def check(what, got, wanted):
    ok = got == wanted
    print(f"{'ok  ' if ok else 'FAIL'} {what}" + ("" if ok else f": {got!r}, wanted {wanted!r}"))
    if not ok:
        failed.append(what)


def walk(item):
    yield item
    for child in item.childItems():
        yield from walk(child)


class QTest:
    """The few parts of Qt's QTest that are needed (Raspberry Pi OS has no QtTest)."""

    @staticmethod
    def qWait(ms):
        loop = QEventLoop()
        QTimer.singleShot(ms, loop.quit)
        loop.exec()

    @staticmethod
    def keyClick(win, k, modifiers=Qt.NoModifier, text=""):
        text = text or {Qt.Key_Return: "\r", Qt.Key_Space: " "}.get(k, "")
        for kind in (QEvent.KeyPress, QEvent.KeyRelease):
            QCoreApplication.sendEvent(win, QKeyEvent(kind, k, modifiers, text))

    @classmethod
    def keyClicks(cls, win, text):
        for c in text:
            cls.keyClick(win, Qt.Key(ord(c.upper())), text=c)

    @staticmethod
    def mouseClick(win, button, modifiers, at):
        local, far = QPointF(at), QPointF(win.mapToGlobal(at))
        for kind, held in ((QEvent.MouseButtonPress, button), (QEvent.MouseButtonRelease, Qt.NoButton)):
            QCoreApplication.sendEvent(win, QMouseEvent(kind, local, local, far, button, held, modifiers))


def test(app, engine):
    win = engine.rootObjects()[0]
    greeter = engine.rootContext().contextProperty("greeter")
    wait = QTest.qWait

    # Questions to the screen go in QML, with its own ids: walking the items from
    # Python crashes PySide
    def ask(js):
        expression = QQmlExpression(engine.contextForObject(win), win, js)
        value = expression.evaluate()
        value = value[0] if isinstance(value, tuple) else value
        if expression.hasError():
            raise RuntimeError(f"{js}: {expression.error().toString()}")
        return value.toVariant() if hasattr(value, "toVariant") else value

    def box(js):
        return ask(f"(() => {{ const i = {js}; const p = i.mapToItem(null, 0, 0); return [p.x, p.y, i.width, i.height]; }})()")

    def row(n):
        return f"people.itemAtIndex({PEOPLE.index(n)})"

    def on_screen(n):
        return ask(f"people.visible && {row(n)} !== null")

    def click(js):
        x, y, w, h = box(js)
        QTest.mouseClick(win, Qt.LeftButton, Qt.NoModifier, QPoint(int(x + w / 2), int(y + h / 2)))
        wait(200)

    def key(k):
        QTest.keyClick(win, k)
        wait(200)

    def focused():
        at = ask("(() => { const i = activeFocusItem; return i === password ? -1 : i && i.chosen !== undefined ? i.index : -2; })()")
        return "password" if at == -1 else "row " + PEOPLE[int(at)] if at >= 0 else "something else"

    def grab(name):
        wait(400)
        win.grabWindow().save(str(out / f"login-{name}.png"))

    wait(1500)
    win.requestActivate()
    wait(300)
    last = screen.read_last_user()
    check("chosen at the start", greeter.property("user"), last if last in PEOPLE else PEOPLE[0])
    check("the password has the keyboard", focused(), "password")

    if len(PEOPLE) == 1:
        check("no list for one person", ask("people.visible"), False)
        key(Qt.Key_Down)
        check("arrows change nothing", greeter.property("user"), PEOPLE[0])
    else:
        check("the chosen row is on screen", greeter.property("user") in PEOPLE and on_screen(greeter.property("user")), True)
        for _ in PEOPLE:
            key(Qt.Key_Up)
        check("arrow up stops at the first", greeter.property("user"), PEOPLE[0])
        QTest.keyClicks(win, "abc")
        key(Qt.Key_Down)
        check("arrow down takes the next", greeter.property("user"), PEOPLE[1])
        check("what was typed for another is gone", ask("password.text"), "")
        click(row(PEOPLE[0]))
        check("a click chooses", (greeter.property("user"), focused()), (PEOPLE[0], "password"))
        QTest.keyClick(win, Qt.Key_Backtab, Qt.ShiftModifier)
        wait(200)
        check("Shift+Tab reaches the list", focused(), "row " + PEOPLE[0])
        for _ in PEOPLE:
            key(Qt.Key_Down)
        check("the arrows go through everyone", (greeter.property("user"), focused()), (PEOPLE[-1], "row " + PEOPLE[-1]))
        x, y, w, h = box(row(PEOPLE[-1]))
        lx, ly, lw, lh = box("people")
        check("the last one is scrolled into view", ly - 1 <= y and y + h <= ly + lh + 1, True)
        key(Qt.Key_Return)
        check("Enter goes on to the password", focused(), "password")

    grab("chosen")
    # the card stays clear of the bottom row, also on a small screen and with keys
    for width, height, keys in ((1280, 800, False), (800, 480, False), (800, 480, True), (1280, 800, True)):
        win.setWidth(width)
        win.setHeight(height)
        ask(f"keys.visible = {'true' if keys else 'false'}")
        wait(400)
        x, y, w, h = box("card")
        limit = box("keys")[1] if keys else height - 64
        name = f"{width}x{height}" + ("-keys" if keys else "")
        if not (keys and height < 600):          # keys and card do not both fit on 480 lines
            check(f"{name}: the card is on the screen, above the bottom", y >= 0 and y + h <= limit + 1, True)
        grab(name)
        ask("keys.visible = false")
    win.setWidth(1280)
    win.setHeight(800)
    wait(300)

    # a wrong password, then the right one: only then it is remembered
    who = greeter.property("user")
    path = screen.last_user_file()
    before = screen.read_last_user()
    QTest.keyClicks(win, "wrong")
    key(Qt.Key_Return)
    wait(900)
    check("a wrong password is not remembered", screen.read_last_user(), before)
    check("and the field is empty again", ask("password.text"), "")
    leave, sys.exit = sys.exit, lambda *a: None
    QTest.keyClicks(win, "demo")
    key(Qt.Key_Return)
    if len(PEOPLE) > 1:
        key(Qt.Key_Down)
        check("nobody else can be chosen while logging in", greeter.property("user"), who)
    wait(1500)
    sys.exit = leave
    check("who logged in is remembered", screen.read_last_user(), who)
    check("in the cache", path.name, "last-user")
    return 1 if failed else 0


screen.run_app = test
sys.exit(screen.main())

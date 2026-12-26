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
sys.path[:0] = [str(code / "apps/greeter"), str(Path(__file__).parent)]

import greeter as screen                                         # noqa: E402
from PySide6.QtCore import QPoint, Qt                             # noqa: E402
from keys import QTest, asker, check, failed                      # noqa: E402

PEOPLE = [p.strip() for p in os.environ["LYCHEE_GREETER_PEOPLE"].split(",")]

def test(app, engine):
    win = engine.rootObjects()[0]
    greeter = engine.rootContext().contextProperty("greeter")
    wait = QTest.qWait

    ask = asker(engine, win)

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
    # the eye and the bottom row, with the keyboard
    ask("password.text = 'abc'")
    ask("password.forceActiveFocus()")
    names = []
    for _ in range(9):
        key(Qt.Key_Tab)
        names.append(ask("activeFocusItem ? activeFocusItem.Accessible.name : ''"))
        if names[-1] == "Show the password" and names.count(names[-1]) == 1:
            key(Qt.Key_Space)
            check("the eye shows the password", ask("password.echoMode === 0"), True)
    check("Tab reaches the eye and the whole bottom row",
          [n for n in ("Show the password", "Log in", "Readability", "On-screen keyboard", "Restart", "Turn off") if n not in names], [])
    ask("password.text = ''")
    check("an empty field hides it again", ask("password.echoMode === 2"), True)
    ask("password.forceActiveFocus()")

    # everything stays clear of each other, also on a small screen, with keys and with large letters
    theme = engine.rootContext().contextProperty("theme")
    for width, height, keys, size in ((1280, 800, False, "1"), (800, 480, False, "1"), (800, 480, True, "1"), (1280, 800, True, "1"),
                                      (1024, 600, False, "1.5"), (800, 480, True, "1.5"), (800, 480, False, "1.5")):
        theme.read(size, False)
        win.setWidth(width)
        win.setHeight(height)
        ask(f"keys.visible = {'true' if keys else 'false'}")
        wait(400)
        x, y, w, h = box("card")
        limit = box("keys")[1] if keys else box("powerRow")[1]
        name = f"{width}x{height}" + ("-keys" if keys else "") + ("-large" if size != "1" else "")
        check(f"{name}: the card is on the screen, above the bottom", y >= 0 and y + h <= limit + 1, True)
        cx, cy, cw, ch = box("clock")
        apart = not ask("clock.visible") or cy + ch <= y or cx + cw <= x
        check(f"{name}: the time is clear of the card", (apart, cy >= 0), (True, True))
        check(f"{name}: the name of the computer is clear of the buttons",
              ask("host.x >= left.x + left.width && host.x + host.width <= powerRow.x"), True)
        grab(name)
        ask("keys.visible = false")
    theme.read("1", False)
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

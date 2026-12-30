#!/usr/bin/env python3
"""The login screen after Switch person, inside tools/login-test.sh: who is still logged in, who is chosen,
and what restarting, turning off and the power button say. Usage: here.py <code folder> <output folder>"""
import os
import sys
from pathlib import Path

code, out = Path(sys.argv[1]), Path(sys.argv[2])
sys.argv = [str(code / "apps/greeter/greeter.py"), "--demo"]
sys.path[:0] = [str(code / "apps/greeter"), str(Path(__file__).parent)]
os.environ.update(LYCHEE_GREETER_PEOPLE="Anna,Bob Jansen,Carla", LYCHEE_GREETER_HERE="Anna", LYCHEE_GREETER_VIEWERS="Anna")

import greeter as screen                                         # noqa: E402
from keys import QTest, asker, check, failed                      # noqa: E402

A, B, C = "anna", "bob", "carla"
for what, hint, last, here, wanted in (
        ("nobody logged in: who was last", "", B, [], B),
        ("nobody known: the first", "", "", [], A),
        ("LightDM names someone", C, B, [A], C),
        ("the last one just made place: another", "", A, [A], B),
        ("both have a desktop: the other one", "", B, [A, B], A),
        ("the last one logged out: who is still there", "", B, [A], A),
        ("someone who no longer exists was last", "", "gone", [A], B)):
    check(f"chosen, {what}", screen.first_choice([{"name": n} for n in (A, B, C)], hint, last, here), wanted)


def test(app, engine):
    win = engine.rootObjects()[0]
    greeter = engine.rootContext().contextProperty("greeter")
    ask = asker(engine, win)
    said = []
    greeter.power = said.append
    QTest.qWait(1500)
    win.requestActivate()
    QTest.qWait(300)
    check("someone else than Anna is chosen", greeter.property("user") != "Anna", True)
    label = "(() => { const r = people.itemAtIndex(%d); return [r.here, r.Accessible.name]; })()"
    check("Anna is logged in, also for a screen reader", list(ask(label % 0)), [True, "Anna, Logged in"])
    check("Bob is not", list(ask(label % 1)), [False, "Bob Jansen"])
    check("Anna watches with VNC and hears what happens when Bob logs in",
          (ask("vncBox.visible"), "Bob Jansen" in ask("vncBox.title")), (True, True))
    greeter.chooseUser("Anna")
    QTest.qWait(200)
    check("not when she logs in herself", ask("vncBox.visible"), False)
    greeter.chooseUser("Bob Jansen")
    QTest.qWait(200)
    check("the warning waits", ask("stillHereBox.visible"), False)
    ask("win.powerKey()")          # the key itself: tools/switch-test.sh
    QTest.qWait(400)
    check("the power button asks first", (ask("powerRow.asking"), ask("stillHereBox.visible")), ("shutdown", True))
    check("and names Anna", "Anna" in ask("stillHereBox.title"), True)
    win.grabWindow().save(str(out / "login-here.png"))
    for width, height, size in ((1280, 800, "1"), (800, 480, "1"), (800, 480, "1.5")):
        engine.rootContext().contextProperty("theme").read(size, False)
        win.setWidth(width)
        win.setHeight(height)
        QTest.qWait(400)
        x, y, w, h = ask("(() => { const i = stillHereBox; const p = i.mapToItem(null, 0, 0); return [p.x, p.y, i.width, i.height]; })()")
        check(f"{width}x{height}, letters {size}: the warning is on the screen", x >= 0 and y >= 0 and x + w <= width and y + h <= height, True)
        fits, chosen = ask("(() => { const p = card.mapToItem(null, 0, 0); return [vncBox.visible && p.y >= 0 && p.y + card.height <= powerRow.y, "
                           "people.itemAtIndex(people.currentIndex) !== null]; })()")
        check(f"{width}x{height}, letters {size}: so is the card, with what happens to VNC and who is chosen", (bool(fits), bool(chosen)), (True, True))
        win.grabWindow().save(str(out / f"login-here-{width}-{size}.png"))
    return 1 if failed else 0


screen.run_app = test
sys.exit(screen.main())

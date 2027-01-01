#!/usr/bin/env python3
"""Goes through the first start with pretend keys, inside tools/login-test.sh: every step with the keyboard only,
Wi-Fi with a wrong and a right password, readability, and what would be set. Usage: setup.py <code folder> <output folder>"""
import io
import json
import os
import sys
from contextlib import redirect_stdout
from pathlib import Path

code, out = Path(sys.argv[1]), Path(sys.argv[2])
os.environ.setdefault("LYCHEE_GREETER_PEOPLE", "Anna")
sys.path[:0] = [str(code / "apps/setup"), str(Path(__file__).parent)]
sys.argv = [str(code / "apps/setup/setup.py"), "--demo"]

import setup as first                                            # noqa: E402
from PySide6.QtCore import Qt                                    # noqa: E402
from keys import QTest, asker, check, failed                     # noqa: E402

K = Qt.Key


def test(app, engine):
    win = engine.rootObjects()[0]
    setup = engine.rootContext().contextProperty("setup")
    theme = engine.rootContext().contextProperty("theme")
    ask, wait = asker(engine, win), QTest.qWait

    def key(k, times=1, modifiers=Qt.NoModifier):
        for _ in range(times):
            QTest.keyClick(win, k, modifiers)
            wait(80)

    def grab(name):
        wait(300)
        win.grabWindow().save(str(out / f"setup-{name}.png"))

    def name():
        return ask("activeFocusItem ? activeFocusItem.Accessible.name : ''") or ""

    def tab_to(what, most=25):
        for _ in range(most):
            if name().startswith(what):
                return True
            key(K.Key_Tab)
        return name().startswith(what)

    wait(1200)
    win.requestActivate()
    wait(300)
    check("the language has the keyboard", name().startswith("Language: "), True)
    seen = []
    for _ in range(8):
        key(K.Key_Tab)
        seen.append(name())
    check("Tab reaches everything", {"Next", "Readability", "Restart", "Turn off"} <= set(seen), True)

    # readability: larger letters, and it is kept
    tab_to("Readability")
    key(K.Key_Space)
    wait(300)
    check("readability starts at the text size", name(), "Text size: Normal")
    key(K.Key_Right, 2)
    check("larger letters", (theme.property("textChoice"), theme.property("textScale")), ("1.5", 1.5))
    key(K.Key_Tab)
    key(K.Key_Space)
    check("high contrast", theme.property("highContrast"), True)
    grab("readability")
    check("both are kept", json.loads(first.greeter.cache("reading").read_text()), {"text": "1.5", "contrast": True})
    key(K.Key_Escape)
    wait(300)
    check("Escape goes back to the step", name().startswith("Language: "), True)

    tab_to("Next")
    key(K.Key_Return)
    for _ in range(20):         # the Pi is busy with the login screens at the same time
        wait(100)
        if name().startswith("Keyboard: "):
            break
    check("step 2 starts at the keyboard", name().startswith("Keyboard: "), True)
    tab_to("Next")
    key(K.Key_Return)
    wait(1200)

    # Wi-Fi
    check("step 3 starts at the name of the Pi", (name(), ask("piName.text")), ("Name of this Pi", "raspberrypi"))
    find = "Other computers find the Pi as "
    check("and by which name others find it", ask("piName.Accessible.description"), find + "raspberrypi.local.")
    key(K.Key_A, 1, Qt.ControlModifier)
    QTest.keyClicks(win, "pi-kit_chen-")
    check("only letters, digits and hyphens, none at the end", ask("piName.wanted"), "pi-kitchen")
    check("and that the old name then stops", ask("piName.Accessible.description"),
          find + "pi-kitchen.local. That works as soon as Setup is done; raspberrypi.local then no longer does.")
    setup.lookPi()
    check("your own name stays", ask("piName.text"), "pi-kitchen-")
    grab("name")
    key(K.Key_Return)
    check("then the country", name().startswith("Country: "), True)
    check("a network is reached", tab_to("Kitchen 5G"), True)
    check("and says that it asks for a password", name(), "Kitchen 5G, asks for a password")
    key(K.Key_Return)
    wait(200)
    check("its password is asked", name(), "Wi-Fi password")
    QTest.keyClicks(win, "wrong")
    setup.scanWifi()
    wait(1000)
    check("a new look around leaves what was typed", (name(), ask("wifiPage.typed")), ("Wi-Fi password", "wrong"))
    key(K.Key_Tab)
    check("the eye", name(), "Show the password")
    key(K.Key_Return)
    grab("wifi")
    key(K.Key_Backtab, modifiers=Qt.ShiftModifier)
    key(K.Key_Return)
    wait(2400)
    check("a wrong password is told", setup.property("wifiError"), "That password is not right.")
    y, bottom = ask("activeFocusItem.mapToItem(card, 0, 0).y + activeFocusItem.height"), ask("buttons.y")
    check("the field is in sight", 0 < y <= bottom, True)
    key(K.Key_Backspace, 5)
    QTest.keyClicks(win, "demo")
    key(K.Key_Return)
    wait(2400)
    check("the right one joins", (setup.property("joined"), setup.property("wifiError")), ("Kitchen 5G", ""))
    tab_to("Next")
    check("Skip is Next now", name(), "Next")
    key(K.Key_Return)
    wait(300)

    # theme
    check("step 4 starts at the themes", name(), "Theme: Lychee")
    key(K.Key_Right, 2)
    check("the arrows choose", (setup.property("themeName"), name()), ("Kiwi", "Theme: Kiwi"))
    tab_to("Next")
    key(K.Key_Return)
    wait(300)

    # apps: all of them are on, and what turning one off means is told
    check("step 5 starts at the first app", name(), "Photos")
    on = lambda: [a["key"] for a in setup.property("apps") if a["on"]]
    everything = [a["key"] for a in setup.property("apps")]
    check("every app is on", (on(), "assistant" in everything), (everything, True))
    check("it says that you need the internet to get one back", "internet connection" in ask("laterText.text"), True)
    grab("apps")
    key(K.Key_Space)
    check("one is turned off", on(), everything[1:])
    check("the keyboard stays there", name(), "Photos")
    key(K.Key_Tab, 4)
    check("Tab goes to the next ones", name(), "Pit Crew")
    key(K.Key_Space)
    tab_to("Code")
    y, bottom = ask("activeFocusItem.mapToItem(card, 0, 0).y + activeFocusItem.height"), ask("buttons.y")
    check("the last one is in sight", 0 < y <= bottom, True)
    key(K.Key_Space, 2)
    check("off and on again", on(), [k for k in everything if k not in ("photos", "assistant")])
    grab("apps-off")
    tab_to("Next")
    key(K.Key_Return)
    wait(300)

    # you
    check("step 6 starts at the name", name(), "Your name")
    QTest.keyClicks(win, "Anna")
    key(K.Key_Return)
    check("a user name is suggested", (name(), ask("userName.text")), ("User name", "anna"))
    key(K.Key_Return)
    QTest.keyClicks(win, "secret")
    key(K.Key_Return)
    QTest.keyClicks(win, "other")
    key(K.Key_Return)
    wait(400)
    check("two passwords that differ", ask("problem.text"), "The two passwords are not the same.")
    check("that is in sight", ask("problem.mapToItem(card, 0, 0).y + problem.height <= buttons.y + 1"), True)
    grab("you")
    key(K.Key_Backspace, 5)
    QTest.keyClicks(win, "secret")
    leave, sys.exit = sys.exit, lambda *a: None
    said = io.StringIO()
    with redirect_stdout(said):
        key(K.Key_Return)
        wait(300)
        win.grabWindow().save(str(out / "setup-ready.png"))
        wait(4500)
    sys.exit = leave
    said = said.getvalue()
    check("the choices go along to the account", all(t in said for t in ("/theme", "1.5 to", '{"highContrast": true} to')), True)
    check("the name of the Pi goes before the account", 0 < said.find("lychee-system hostname pi-kitchen") < said.find("userconf"), True)
    check("the apps go before the account", 0 < said.find("lychee-packages remove --tidy lychee-photos lychee-assistant\n") < said.find("userconf"), True)
    check("no password is shown", "secret" in said, False)
    check("and it logs in", "would log in as anna" in said, True)

    # it all fits: no step has something wider than the card, on any screen
    before = len(failed)
    for scale in ("1", "1.5"):
        theme.read(scale, False)
        for w, h in ((1024, 600), (800, 480), (1600, 900)):
            for _ in range(30):         # the window gets its new size a little later
                if (win.width(), win.height()) == (w, h):
                    break
                win.setWidth(w)
                win.setHeight(h)
                wait(100)
            for step in range(6):
                ask(f"step = {step}")
                wait(150)
                box = ask("[card.x, card.y, card.x + card.width, card.y + card.height, readability.y, buttons.x]")
                fits = box[0] >= 0 and box[1] >= 0 and box[2] <= w and box[3] <= box[4] and box[5] > 0
                if (w, step, scale) == (1600, 2, "1"):
                    grab("network")
                if not fits:
                    check(f"{w}x{h}, letters {scale}, step {step + 1} fits", box, True)
    check("every step fits on every screen", len(failed), before)
    sys.stdout.flush()
    os._exit(1 if failed else 0)         # at once: taking the window down in this order crashes PySide


first.run_app = test
sys.exit(first.main())

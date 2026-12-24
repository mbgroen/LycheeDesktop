#!/usr/bin/env python3
"""For tools/screens-test.sh: what a person does on Settings → Screens.

    settings.py <code> arrange        DP-1 on the left at 125 %, the main screen
    settings.py <code> trial <out>    tries things in the real window, with and without "Keep"
"""
import os
import sys
import time
from pathlib import Path

code, what = Path(sys.argv[1]), sys.argv[2]
sys.path.insert(0, str(code / "apps" / "settings"))
sys.argv = ["settings.py", "--screens"]
import settings  # noqa: E402
import lychee_app  # noqa: E402,F401
from PySide6.QtCore import QObject, QTimer  # noqa: E402

made = []
load = settings.load_window


class Known(settings.Screens):
    def __init__(self):
        super().__init__()
        made.append(self)


settings.Screens = Known


def state(s):
    s.refresh()
    return " | ".join(f"{o['name']} {o['x']},{o['y']} {o['scale']:g}" for o in s.outputs if o["on"])


def ok(text, got, wanted):
    print(f"ok    {text}" if got == wanted else f"FAIL  {text}: {got}, not {wanted}", flush=True)


START = "DP-1 1920,0 1 | eDP-1 0,0 1"


def arrange(s):
    s.setScale("DP-1", 1.25)
    s.keepTrial()
    s.setPositions([{"name": "DP-1", "x": 0, "y": 0}, {"name": "eDP-1", "x": 1536, "y": 100}])
    s.setMain("DP-1")
    yield 0.5


def trial(s):
    s.setScale("eDP-1", 1.5)
    yield 2.5
    ok("tried: the other screen moves along", state(s), "DP-1 1280,0 1 | eDP-1 0,0 1.5")
    ok("it asks", s.trial > 0, True)
    os.system(f"grim -o eDP-1 {out}/ask.png")
    yield 14
    ok("no answer: back", state(s), START)
    s.setScale("eDP-1", 1.25)
    yield 1
    s.undoTrial()
    ok("go back", state(s), START)
    s.setOn("DP-1", False)
    yield 3
    ok("a screen not used, and the shell leaves it off", state(s), "eDP-1 0,0 1")
    s.setOn("eDP-1", False)
    ok("never the last one", state(s), "eDP-1 0,0 1")
    s.keepTrial()
    yield 1
    s.setOn("DP-1", True)
    s.keepTrial()
    yield 2
    ok("used again", state(s), START)
    s.setMirror(True)
    ok("mirrored", state(s), "DP-1 0,0 1 | eDP-1 0,0 1")
    yield 0.5
    s.keepTrial()
    s.setMirror(False)
    s.keepTrial()
    ok("and not", state(s), START)
    s.setTransform("DP-1", "90")
    s.keepTrial()
    s.automatic()
    s.keepTrial()
    ok("arranged automatically", (state(s), s.outputs[0]["transform"]), (START, "normal"))
    yield 1
    os.system(f"grim -o eDP-1 {out}/page.png")
    s.setScale("DP-1", 2)            # and the window closes without an answer
    yield 0.5


def load_and_do(app, *args):
    engine = load(app, *args)
    steps = {"arrange": arrange, "trial": trial}[what](made[0])

    def step():
        try:
            QTimer.singleShot(int(next(steps) * 1000), step)
        except StopIteration:
            app.quit()
    QTimer.singleShot(1500, step)
    return engine


settings.load_window = load_and_do
out = sys.argv[3] if len(sys.argv) > 3 else os.environ["there"] + "/out"
sys.exit(settings.main())

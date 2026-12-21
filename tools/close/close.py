"""Starts an app, closes its window after some seconds, and leaves the rest to the app, so
tools/close-test.sh can see whether the program really ends:

    python3 close.py <lychee folder> <app> <seconds>
"""
import importlib
import sys

code, name, seconds = sys.argv[1:4]
sys.path[:0] = [f"{code}/apps/{name}", f"{code}/apps/common"]
sys.argv = [f"{code}/apps/{name}/{name}.py"] + (["--demo"] if name in ("greeter", "setup") else [])
app = importlib.import_module(name)

from PySide6.QtCore import QTimer   # noqa: E402

load = app.load_window


def load_and_close(*args):
    engine = load(*args)
    window = engine.rootObjects()[0]
    QTimer.singleShot(int(float(seconds) * 1000), lambda: (print("closing", flush=True), window.close()))
    return engine


app.load_window = load_and_close
sys.exit(app.main())

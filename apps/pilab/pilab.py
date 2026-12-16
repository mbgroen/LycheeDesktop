#!/usr/bin/env python3
"""Pi Lab: the GPIO pins of the Raspberry Pi, live, with gpiozero examples.

The window is QML (qml/Main.qml); this file reads and sets the pins with
`pinctrl` (part of Raspberry Pi OS, works without root for the gpio group)
and follows the colours of the Lychee theme.
"""

import json
import os
import re
import subprocess
import sys
from pathlib import Path

from PySide6.QtCore import (QFileSystemWatcher, QObject, QProcess, Property,
                            QTimer, QUrl, Signal, Slot)
from PySide6.QtGui import QGuiApplication, QIcon
from PySide6.QtQml import QQmlApplicationEngine

HERE = Path(__file__).resolve().parent

# The 40-pin header, in physical order: (pin, GPIO number or power kind).
HEADER = [
    (1, "3v3"), (2, "5v"), (3, 2), (4, "5v"), (5, 3), (6, "gnd"),
    (7, 4), (8, 14), (9, "gnd"), (10, 15), (11, 17), (12, 18),
    (13, 27), (14, "gnd"), (15, 22), (16, 23), (17, "3v3"), (18, 24),
    (19, 10), (20, "gnd"), (21, 9), (22, 25), (23, 11), (24, 8),
    (25, "gnd"), (26, 7), (27, 0), (28, 1), (29, 5), (30, "gnd"),
    (31, 6), (32, 12), (33, 13), (34, "gnd"), (35, 19), (36, 16),
    (37, 26), (38, 20), (39, "gnd"), (40, 21),
]

# What a pin is known for, shown as a small tag next to it.
ROLES = {
    2: "I²C SDA", 3: "I²C SCL", 4: "1-Wire", 14: "Serieel TX", 15: "Serieel RX",
    10: "SPI MOSI", 9: "SPI MISO", 11: "SPI SCLK", 8: "SPI CE0", 7: "SPI CE1",
    0: "ID-chip", 1: "ID-chip", 12: "PWM", 13: "PWM", 18: "PWM", 19: "PWM",
}

# GPIO 0 and 1 belong to the ID chip of a HAT: never touch them.
LOCKED = {0, 1}

LINE = re.compile(r"^\s*(\d+):\s+(\S+)\s+(.*?)\|\s*(\S+)\s*//\s*(\S+)\s*=\s*(.*)$")

THEMES = {   # fallback when the shell has not written the colours yet
    "Lychee": {"accent": "#B8304F", "dark": "#8E1F3B", "soft": "#FBE4EA"},
}


def pinctrl(*args):
    return subprocess.run(["pinctrl", *map(str, args)], capture_output=True,
                          text=True, timeout=3).stdout


class Theme(QObject):
    """The colours of the chosen Lychee theme, kept up to date."""
    changed = Signal()

    def __init__(self):
        super().__init__()
        self._dir = Path.home() / ".config" / "lychee"
        self._colours = THEMES["Lychee"]
        self._watch = QFileSystemWatcher(self)
        self._dir.mkdir(parents=True, exist_ok=True)
        self._file = self._dir / "kleuren"
        # Watch the folder (the file may not exist yet) and the file itself
        # (a change to it does not count as a change of the folder).
        self._watch.addPath(str(self._dir))
        self._watch.directoryChanged.connect(self._load)
        self._watch.fileChanged.connect(self._load)
        self._load()

    def _load(self):
        if self._file.exists() and str(self._file) not in self._watch.files():
            self._watch.addPath(str(self._file))
        try:
            c = json.loads(self._file.read_text())
            if all(re.fullmatch(r"#[0-9A-Fa-f]{6}", c.get(k, "")) for k in ("accent", "dark", "soft")):
                if c != self._colours:
                    self._colours = c
                    self.changed.emit()
        except (OSError, ValueError):
            pass

    accent = Property(str, lambda self: self._colours["accent"], notify=changed)
    dark = Property(str, lambda self: self._colours["dark"], notify=changed)
    soft = Property(str, lambda self: self._colours["soft"], notify=changed)


class Pins(QObject):
    """The state of all GPIO pins, read a few times a second."""
    changed = Signal()
    failed = Signal(str)

    def __init__(self):
        super().__init__()
        self._gpio = {}           # gpio -> dict(mode, level, pull, alt)
        self._original = {}       # gpio -> pinctrl words, before Pi Lab changed it
        self._model = self._read_model()
        self._timer = QTimer(self, interval=300, timeout=self.refresh)
        self._timer.start()
        self.refresh()

    @staticmethod
    def _read_model():
        try:
            return Path("/proc/device-tree/model").read_text().strip("\0\n ")
        except OSError:
            return "Raspberry Pi"

    @Slot()
    def refresh(self):
        try:
            out = pinctrl("get", "0-27")
        except (OSError, subprocess.SubprocessError):
            return
        state = {}
        for line in out.splitlines():
            m = LINE.match(line)
            if not m:
                continue
            gpio, func, extra, level, _name, what = m.groups()
            words = extra.split()
            pull = next((w for w in words if w in ("pu", "pd", "pn")), "pn")
            if func == "ip":
                mode = "in"
            elif func == "op":
                mode = "out"
            elif func == "no":
                mode = "off"
            else:
                mode = "alt"
            state[int(gpio)] = {
                "mode": mode, "level": level == "hi", "pull": pull,
                "alt": what.strip() if mode == "alt" else "",
            }
        if state != self._gpio:
            self._gpio = state
            self.changed.emit()

    def _pins(self):
        rows = []
        for pin, what in HEADER:
            if isinstance(what, int):
                s = self._gpio.get(what, {"mode": "off", "level": False, "pull": "pn", "alt": ""})
                rows.append({"pin": pin, "kind": "gpio", "gpio": what, "role": ROLES.get(what, ""),
                             "locked": what in LOCKED, **s})
            else:
                rows.append({"pin": pin, "kind": what, "gpio": -1, "role": "", "locked": True,
                             "mode": "power", "level": what != "gnd", "pull": "", "alt": ""})
        return rows

    pins = Property("QVariantList", _pins, notify=changed)
    model = Property(str, lambda self: self._model, constant=True)
    changedPins = Property(int, lambda self: len(self._original), notify=changed)

    def _set(self, gpio, *words):
        gpio = int(gpio)
        if gpio in LOCKED or not 0 <= gpio <= 27:
            self.failed.emit("Deze pin is van de ID-chip van een HAT en blijft zoals hij is.")
            return
        if self._gpio.get(gpio, {}).get("mode") == "alt":
            self.failed.emit("Deze pin is in gebruik door een andere functie.")
            return
        if gpio not in self._original:
            s = self._gpio.get(gpio, {})
            self._original[gpio] = {"in": ["ip"], "out": ["op", "dh" if s.get("level") else "dl"]}.get(
                s.get("mode"), ["no"]) + [s.get("pull", "pn")]
        result = subprocess.run(["pinctrl", "set", str(gpio), *words], capture_output=True, text=True)
        if result.returncode != 0:
            self.failed.emit("Kon de pin niet instellen: " + (result.stderr.strip() or "onbekende fout"))
        self.refresh()
        self.changed.emit()

    @Slot(int, str)
    def setMode(self, gpio, mode):
        if mode == "out":
            self._set(gpio, "op", "dl")
        elif mode == "in":
            self._set(gpio, "ip")
        else:
            self._set(gpio, "no")

    @Slot(int, bool)
    def setLevel(self, gpio, on):
        self._set(gpio, "op", "dh" if on else "dl")

    @Slot(int, str)
    def setPull(self, gpio, pull):
        if pull in ("pu", "pd", "pn"):
            self._set(gpio, pull)

    @Slot()
    def restore(self):
        """Put every pin Pi Lab changed back the way it was."""
        for gpio, words in self._original.items():
            subprocess.run(["pinctrl", "set", str(gpio), *words], capture_output=True)
        self._original.clear()
        self.refresh()
        self.changed.emit()

    @Slot(str)
    def copy(self, text):
        QGuiApplication.clipboard().setText(text)

    @Slot(str, str, result=bool)
    def openInThonny(self, name, code):
        folder = Path.home() / "Pi Lab"
        folder.mkdir(exist_ok=True)
        path = folder / (name + ".py")
        path.write_text(code)
        return QProcess.startDetached("thonny", [str(path)])[0]


def main():
    os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")
    app = QGuiApplication(sys.argv)
    app.setApplicationName("Pi Lab")
    app.setDesktopFileName("lychee-pilab")
    app.setWindowIcon(QIcon(str(HERE / "pilab.svg")))

    engine = QQmlApplicationEngine()
    theme, pins = Theme(), Pins()
    engine.rootContext().setContextProperty("thema", theme)
    engine.rootContext().setContextProperty("gpio", pins)
    # `pilab.py --pin 11` opens with that physical pin chosen
    start = sys.argv[sys.argv.index("--pin") + 1] if "--pin" in sys.argv[:-1] else "11"
    engine.rootContext().setContextProperty("startPin", int(start) if start.isdigit() and 1 <= int(start) <= 40 else 11)
    engine.load(QUrl.fromLocalFile(str(HERE / "qml" / "Main.qml")))
    if not engine.rootObjects():
        return 1
    return app.exec()


if __name__ == "__main__":
    sys.exit(main())

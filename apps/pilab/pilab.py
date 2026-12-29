#!/usr/bin/env python3
"""Pi Lab: the GPIO pins of the Raspberry Pi, live, with gpiozero examples.

The window is QML (qml/Main.qml); this file reads and sets the pins with
`pinctrl` (part of Raspberry Pi OS, works without root for the gpio group)
and follows the colours of the Lychee theme.
"""

import re
import shutil
import subprocess
import sys
from pathlib import Path

from PySide6.QtCore import QObject, QProcess, Property, QTimer, Signal, Slot
from PySide6.QtGui import QGuiApplication

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))   # shared with Settings

from lychee_app import Theme, _, load_window, make_app, run_app   # noqa: E402
from hardware import computer                                       # noqa: E402
from interfaces import Connections                                   # noqa: E402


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
    2: "I²C SDA", 3: "I²C SCL", 4: "1-Wire", 14: _("Serial TX"), 15: _("Serial RX"),
    10: "SPI MOSI", 9: "SPI MISO", 11: "SPI SCLK", 8: "SPI CE0", 7: "SPI CE1",
    0: _("ID chip"), 1: _("ID chip"), 12: "PWM", 13: "PWM", 18: "PWM", 19: "PWM",
}

# Software PWM: how often per second the pin goes on and off.
# 50 Hz suits a servo, 200 Hz a led, 1000 Hz a small motor or fan.
PWM_FREQUENCIES = (50, 200, 1000)
PWM_DEFAULT = 200

# GPIO 0 and 1 belong to the ID chip of a HAT: never touch them.
LOCKED = {0, 1}

LINE = re.compile(r"^\s*(\d+):\s+(\S+)\s+(.*?)\|\s*(\S+)\s*//\s*(\S+)\s*=\s*(.*)$")

def pinctrl(*args):
    return subprocess.run(["pinctrl", *map(str, args)], capture_output=True,
                          text=True, timeout=3).stdout


class Pins(QObject):
    """The state of all GPIO pins, read a few times a second."""
    changed = Signal()
    failed = Signal(str)

    def __init__(self):
        super().__init__()
        self._gpio = {}           # gpio -> dict(mode, level, pull, alt)
        self._original = {}       # gpio -> pinctrl words, before Pi Lab changed it
        self._pwm = {}            # gpio -> (duty cycle in %, frequency), while Pi Lab drives PWM
        self._chip = None         # lgpio handle, opened when PWM is first used
        self._model = computer()["name"]
        self._timer = QTimer(self, interval=300, timeout=self.refresh)
        self._timer.start()
        self.refresh()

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
        # Pins that a driver uses as a plain GPIO still belong to that driver
        if Path("/dev/spidev0.0").exists():
            for gpio in (7, 8):
                if gpio in state and state[gpio]["mode"] in ("in", "out"):
                    state[gpio].update(mode="alt", alt="SPI0_CE%d" % (8 - gpio))
        if any(Path("/sys/bus/w1/devices").glob("w1_bus_master*")) and 4 in state and state[4]["mode"] in ("in", "out"):
            state[4].update(mode="alt", alt="1-Wire")
        # PWM that Pi Lab itself drives: the pin flips between high and low
        for gpio, (duty, freq) in self._pwm.items():
            if gpio in state:
                state[gpio].update(mode="pwm", level=duty > 0, duty=duty, freq=freq)
        if state != self._gpio:
            self._gpio = state
            self.changed.emit()

    def _pins(self):
        rows = []
        for pin, what in HEADER:
            if isinstance(what, int):
                s = {"duty": 0, "freq": PWM_DEFAULT, **self._gpio.get(what, {"mode": "off", "level": False, "pull": "pn", "alt": ""})}
                rows.append({"pin": pin, "kind": "gpio", "gpio": what, "role": ROLES.get(what, ""),
                             "locked": what in LOCKED, **s})
            else:
                rows.append({"pin": pin, "kind": what, "gpio": -1, "role": "", "locked": True,
                             "mode": "power", "level": what != "gnd", "pull": "", "alt": "", "duty": 0, "freq": 0})
        return rows

    pins = Property("QVariantList", _pins, notify=changed)
    model = Property(str, lambda self: self._model, constant=True)
    changedPins = Property(int, lambda self: len(self._original), notify=changed)

    def _may_change(self, gpio):
        if gpio in LOCKED or not 0 <= gpio <= 27:
            self.failed.emit(_("This pin belongs to the ID chip of a HAT and stays as it is."))
            return False
        if self._gpio.get(gpio, {}).get("mode") == "alt":
            self.failed.emit(_("This pin is in use by another function."))
            return False
        if gpio not in self._original:
            s = self._gpio.get(gpio, {})
            self._original[gpio] = {"in": ["ip"], "out": ["op", "dh" if s.get("level") else "dl"]}.get(
                s.get("mode"), ["no"]) + [s.get("pull", "pn")]
        return True

    def _set(self, gpio, *words):
        gpio = int(gpio)
        if not self._may_change(gpio):
            return
        self._stop_pwm(gpio)
        result = subprocess.run(["pinctrl", "set", str(gpio), *words], capture_output=True, text=True)
        if result.returncode != 0:
            self.failed.emit(_("Could not set the pin: %s") % (result.stderr.strip() or _("unknown error")))
        self.refresh()
        self.changed.emit()

    # -- PWM: switched on and off very fast by lgpio, while Pi Lab is open --
    def _stop_pwm(self, gpio):
        if gpio in self._pwm and self._chip is not None:
            import lgpio
            try:
                lgpio.tx_pwm(self._chip, gpio, 0, 0)
                lgpio.gpio_free(self._chip, gpio)
            except lgpio.error:
                pass
        self._pwm.pop(gpio, None)

    @Slot(int, int)
    def setPwm(self, gpio, duty):
        gpio = int(gpio)
        self.setPwmFull(gpio, duty, self._pwm.get(gpio, (0, PWM_DEFAULT))[1])

    @Slot(int, int)
    def setFrequency(self, gpio, freq):
        gpio = int(gpio)
        if gpio in self._pwm and freq in PWM_FREQUENCIES:
            self.setPwmFull(gpio, self._pwm[gpio][0], freq)

    def setPwmFull(self, gpio, duty, freq):
        duty = max(0, min(100, int(duty)))
        if gpio not in self._pwm and not self._may_change(gpio):
            return
        try:
            import lgpio
            if self._chip is None:
                self._chip = lgpio.gpiochip_open(0)
            if gpio not in self._pwm:
                lgpio.gpio_claim_output(self._chip, gpio, 0)
            lgpio.tx_pwm(self._chip, gpio, freq, duty)
            self._pwm[gpio] = (duty, freq)
        except (ImportError, Exception) as e:   # lgpio raises its own error type
            self.failed.emit(_("PWM did not work: %s") % e)
        self.refresh()
        self.changed.emit()

    @Slot()
    def stopAllPwm(self):
        for gpio in list(self._pwm):
            self._stop_pwm(gpio)

    @Slot(int, str)
    def setMode(self, gpio, mode):
        if mode == "pwm":
            self.setPwm(gpio, 50)
        elif mode == "out":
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
        self.stopAllPwm()
        for gpio, words in self._original.items():
            subprocess.run(["pinctrl", "set", str(gpio), *words], capture_output=True)
        self._original.clear()
        self.refresh()
        self.changed.emit()

    @Slot(str)
    def copy(self, text):
        QGuiApplication.clipboard().setText(text)

    # The code editor: Visual Studio Code when it is installed, otherwise Geany,
    # which is lighter and comes with Raspberry Pi OS.
    editorName = Property(str, lambda self: "VS Code" if shutil.which("code") else "Geany", constant=True)

    @Slot(str, str, result=bool)
    def openInEditor(self, name, code):
        folder = Path.home() / "Pi Lab"
        folder.mkdir(exist_ok=True)
        path = folder / (name + ".py")
        path.write_text(code)
        if shutil.which("code"):
            return QProcess.startDetached("code", [str(folder), str(path)])[0]
        return QProcess.startDetached("geany", [str(path)])[0]


def main():
    app = make_app("Pi Lab", "lychee-pilab", HERE / "pilab.svg")
    pins = Pins()
    # `pilab.py --pin 11` opens with that physical pin chosen
    start = sys.argv[sys.argv.index("--pin") + 1] if "--pin" in sys.argv[:-1] else "11"
    # `pilab.py --interfaces` or `--projects` opens on that page
    page = next((a[2:] for a in sys.argv if a in ("--interfaces", "--projects")), "pins")
    engine = load_window(app, HERE / "qml" / "Main.qml", {
        "theme": Theme(), "gpio": pins, "interfaces": Connections(),
        "startPin": int(start) if start.isdigit() and 1 <= int(start) <= 40 else 11,
        "startPage": page,
    })
    if engine is None:
        return 1
    app.aboutToQuit.connect(pins.stopAllPwm)   # a pin with PWM ends low, not half on
    # `pilab.py --pwm 18:40` starts PWM on a pin (handy for trying things out)
    if "--pwm" in sys.argv[:-1]:
        gpio, _sep, duty = sys.argv[sys.argv.index("--pwm") + 1].partition(":")
        if gpio.isdigit() and duty.isdigit():
            pins.setPwm(int(gpio), int(duty))
    return run_app(app, engine)


if __name__ == "__main__":
    sys.exit(main())

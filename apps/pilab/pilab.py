#!/usr/bin/env python3
"""Pi Lab: the GPIO pins of the Raspberry Pi, live, with gpiozero examples.

The window is QML (qml/Main.qml); this file reads and sets the pins with
`pinctrl` (part of Raspberry Pi OS, works without root for the gpio group)
and follows the colours of the Lychee theme.
"""

import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

from PySide6.QtCore import (QFileSystemWatcher, QLocale, QObject, QProcess, Property,
                            QTimer, QTranslator, QUrl, Signal, Slot)
from PySide6.QtGui import QGuiApplication, QIcon
from PySide6.QtQml import QQmlApplicationEngine

HERE = Path(__file__).resolve().parent


# ---- languages ----------------------------------------------------------------
# Texts in the code are English. i18n/<language>.json holds the translations,
# as "English": "translation"; the language follows the system (LANGUAGE,
# LC_ALL, LC_MESSAGES, LANG). qsTr() in QML and _() here use the same list.

def system_languages():
    raw = (os.environ.get("LANGUAGE") or os.environ.get("LC_ALL")
           or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "")
    out = []
    for part in raw.split(":"):
        full = part.split(".")[0].split("@")[0]
        if not full or full in ("C", "POSIX"):
            continue
        short = full.split("_")[0]
        if short == "en":
            break   # English chosen before any other language
        for lang in (full, short):
            if lang not in out:
                out.append(lang)
    return out


def load_translations():
    for lang in system_languages():
        try:
            return json.loads((HERE / "i18n" / (lang + ".json")).read_text())
        except (OSError, ValueError):
            continue
    return {}


TRANSLATIONS = load_translations()


def _(text):
    t = TRANSLATIONS.get(text)
    return t if isinstance(t, str) and t else text


class Translator(QTranslator):
    """Lets qsTr() in QML use the same translations."""
    def isEmpty(self):
        return not TRANSLATIONS

    def translate(self, context, source, disambiguation=None, n=-1):
        t = TRANSLATIONS.get(source)
        if isinstance(t, list) and len(t) >= 2:
            return t[0] if n == 1 else t[1]
        return t if isinstance(t, str) and t else None   # None: keep the English text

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
        self._file = self._dir / "colors"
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
        self._pwm = {}            # gpio -> (duty cycle in %, frequency), while Pi Lab drives PWM
        self._chip = None         # lgpio handle, opened when PWM is first used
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


# ---- interfaces -------------------------------------------------------------

INTERFACES = [
    # key, name, pins, what it is for, raspi-config name
    ("i2c", "I²C", _("pins 3 and 5"),
     _("For sensors and small screens. Many devices on the same two wires."), "i2c"),
    ("spi", "SPI", _("pins 19, 21, 23, 24 and 26"),
     _("Fast connection for screens, AD converters and LED strips."), "spi"),
    ("serial", _("Serial"), _("pins 8 and 10"),
     _("Serial port (UART) for GPS, Arduino and other boards."), "serial_hw"),
    ("1wire", "1-Wire", _("pin 7"),
     _("For temperature sensors like the DS18B20."), "onewire"),
]

# Well-known I²C addresses and what usually sits there.
I2C_KNOWN = {
    0x1E: _("Compass (HMC5883L)"), 0x20: _("Pin expander (MCP23017)"),
    0x23: _("Light sensor (BH1750)"), 0x27: _("LCD screen with I²C module"),
    0x29: _("Distance sensor (VL53L0X) or light sensor"), 0x38: _("Temperature and humidity (AHT20)"),
    0x39: _("Light or gesture sensor (APDS9960, TSL2561)"), 0x3C: _("Small OLED screen (SSD1306)"),
    0x3D: _("Small OLED screen (SSD1306)"), 0x3F: _("LCD screen with I²C module"),
    0x40: _("Current meter or servo driver (INA219, PCA9685)"), 0x44: _("Temperature and humidity (SHT3x)"),
    0x48: _("AD converter or temperature (ADS1115, TMP102)"), 0x49: _("AD converter (ADS1115)"),
    0x50: _("Memory chip (EEPROM)"), 0x53: _("Motion sensor (ADXL345)"),
    0x57: _("Heart rate sensor or EEPROM (MAX30102)"), 0x5A: _("Infrared thermometer (MLX90614)"),
    0x60: _("DA converter or UV sensor (MCP4725, SI1145)"), 0x68: _("Clock or motion sensor (DS3231, MPU6050)"),
    0x69: _("Motion sensor (MPU6050)"), 0x70: _("I²C splitter (TCA9548A)"),
    0x76: _("Temperature and air pressure (BME280, BMP280)"), 0x77: _("Temperature and air pressure (BME280, BMP180)"),
}

CAMERAS = {
    "imx708": "Camera Module 3", "imx219": "Camera Module 2", "ov5647": "Camera Module 1",
    "imx477": "HQ Camera", "imx296": "Global Shutter Camera", "imx500": "AI Camera",
}

IS_PI5 = "Raspberry Pi 5" in Pins._read_model()


class Connections(QObject):
    """What is switched on, and what is connected."""
    changed = Signal()
    failed = Signal(str)

    def __init__(self):
        super().__init__()
        self._items, self._i2c, self._wire = [], [], []
        self._camera, self._hat, self._pcie = "", "", []
        self._busy = ""
        self._cameraProc = None
        self._timer = QTimer(self, interval=4000, timeout=self._tick)
        self.refresh()

    # -- state ---------------------------------------------------------------
    @staticmethod
    def _live(key):
        if key == "i2c":
            return Path("/dev/i2c-1").exists()
        if key == "spi":
            return Path("/dev/spidev0.0").exists()
        if key == "serial":
            return Path("/dev/ttyAMA0").exists() if IS_PI5 else Path("/dev/serial0").exists()
        return any(Path("/sys/bus/w1/devices").glob("w1_bus_master*"))

    def _read_items(self):
        items = []
        for key, name, pins, about, rc in INTERFACES:
            try:
                out = subprocess.run(["raspi-config", "nonint", "get_" + rc],
                                     capture_output=True, text=True, timeout=5).stdout.strip()
                on = out == "0"
            except (OSError, subprocess.SubprocessError):
                on = False
            live = self._live(key)
            items.append({"key": key, "name": name, "pins": pins, "about": about,
                          "on": on, "live": live, "restart": on != live})
        return items

    def _scan_i2c(self):
        if not Path("/dev/i2c-1").exists():
            return []
        try:
            from smbus2 import SMBus
        except ImportError:
            return []
        found = []
        try:
            with SMBus(1) as bus:
                for addr in range(0x03, 0x78):
                    try:
                        # Like i2cdetect: read where writing could do harm, else a quick write
                        if 0x30 <= addr <= 0x37 or 0x50 <= addr <= 0x5F:
                            bus.read_byte(addr)
                        else:
                            bus.write_quick(addr)
                        found.append({"addr": "0x%02X" % addr, "what": I2C_KNOWN.get(addr, _("Unknown device"))})
                    except OSError:
                        pass
        except OSError:
            return []
        return found

    @staticmethod
    def _read_wire():
        sensors = []
        for dev in sorted(Path("/sys/bus/w1/devices").glob("28-*")):
            try:
                c = int((dev / "temperature").read_text().strip()) / 1000
                value = QLocale().toString(c, "f", 1) + " °C"
            except (OSError, ValueError):
                value = _("no reading")
            sensors.append({"id": dev.name, "what": _("Temperature sensor (DS18B20)"), "value": value})
        return sensors

    @staticmethod
    def _read_hat():
        hat = Path("/proc/device-tree/hat")
        try:
            product = (hat / "product").read_text().strip("\0\n ")
            vendor = (hat / "vendor").read_text().strip("\0\n ")
            return product + (" · " + vendor if vendor else "")
        except OSError:
            return ""

    @staticmethod
    def _read_pcie():
        if not IS_PI5:
            return []
        devices = []
        for nvme in sorted(Path("/sys/class/nvme").glob("nvme*")):
            try:
                devices.append("SSD: " + (nvme / "model").read_text().strip())
            except OSError:
                pass
        try:
            out = subprocess.run(["lspci", "-mm"], capture_output=True, text=True, timeout=5).stdout
        except (OSError, subprocess.SubprocessError):
            return devices
        for line in out.splitlines():
            parts = re.findall(r'"([^"]*)"', line)
            if len(parts) < 3:
                continue
            kind, vendor, name = parts[0], parts[1], parts[2]
            if "BCM2712" in name or "RP1" in name or "Non-Volatile memory" in kind:
                continue   # the Pi itself, or an SSD already listed by name
            devices.append(name + " (" + vendor.replace(" Inc. and subsidiaries", "") + ")")
        return devices

    def _find_camera(self):
        if self._cameraProc is not None:
            return
        proc = QProcess(self)
        self._cameraProc = proc

        def done(*_):
            text = bytes(proc.readAllStandardOutput()).decode(errors="replace")
            names = []
            for m in re.finditer(r"^\s*\d+\s*:\s*(\w+)", text, re.M):
                sensor = m.group(1).lower()
                names.append(CAMERAS.get(sensor, sensor))
            camera = ", ".join(names)
            self._cameraProc = None
            proc.deleteLater()
            if camera != self._camera:
                self._camera = camera
                self.changed.emit()

        proc.finished.connect(done)
        proc.setProcessChannelMode(QProcess.MergedChannels)
        proc.start("rpicam-hello", ["--list-cameras"])

    @Slot()
    def refresh(self):
        self._items = self._read_items()
        self._i2c = self._scan_i2c()
        self._wire = self._read_wire()
        self._hat = self._read_hat()
        self._pcie = self._read_pcie()
        self._find_camera()
        self.changed.emit()

    def _tick(self):
        wire = self._read_wire()
        if wire != self._wire:
            self._wire = wire
            self.changed.emit()

    @Slot(bool)
    def setWatching(self, on):
        """Read 1-Wire sensors every few seconds while the page is shown."""
        if on:
            self.refresh()
            self._timer.start()
        else:
            self._timer.stop()

    # -- actions -------------------------------------------------------------
    @Slot(str, bool)
    def setOn(self, key, on):
        if key not in {i[0] for i in INTERFACES} or self._busy:
            return
        self._busy = key
        self.changed.emit()
        proc = QProcess(self)

        def done(code, _status):
            if code != 0:
                err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
                self.failed.emit(_("That did not work: %s") % (err or _("no permission")))
            self._busy = ""
            proc.deleteLater()
            self.refresh()

        proc.finished.connect(done)
        proc.start("sudo", ["-n", "/usr/libexec/lychee/lychee-interface", key, "on" if on else "off"])

    @Slot()
    def restart(self):
        QProcess.startDetached("systemctl", ["reboot"])

    items = Property("QVariantList", lambda self: self._items, notify=changed)
    i2c = Property("QVariantList", lambda self: self._i2c, notify=changed)
    wire = Property("QVariantList", lambda self: self._wire, notify=changed)
    camera = Property(str, lambda self: self._camera, notify=changed)
    hat = Property(str, lambda self: self._hat, notify=changed)
    pcie = Property("QVariantList", lambda self: self._pcie, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)
    isPi5 = Property(bool, lambda self: IS_PI5, constant=True)
    needsRestart = Property(bool, lambda self: any(i["restart"] for i in self._items), notify=changed)


def main():
    os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")
    app = QGuiApplication(sys.argv)
    app.setApplicationName("Pi Lab")
    app.setDesktopFileName("lychee-pilab")
    app.setWindowIcon(QIcon(str(HERE / "pilab.svg")))

    translator = Translator(app)
    if TRANSLATIONS:
        app.installTranslator(translator)
    engine = QQmlApplicationEngine()
    theme, pins, connections = Theme(), Pins(), Connections()
    engine.rootContext().setContextProperty("theme", theme)
    engine.rootContext().setContextProperty("gpio", pins)
    engine.rootContext().setContextProperty("interfaces", connections)
    # `pilab.py --pin 11` opens with that physical pin chosen
    start = sys.argv[sys.argv.index("--pin") + 1] if "--pin" in sys.argv[:-1] else "11"
    engine.rootContext().setContextProperty("startPin", int(start) if start.isdigit() and 1 <= int(start) <= 40 else 11)
    # `pilab.py --interfaces` or `--projects` opens on that page
    page = next((a[2:] for a in sys.argv if a in ("--interfaces", "--projects")), "pins")
    engine.rootContext().setContextProperty("startPage", page)
    engine.load(QUrl.fromLocalFile(str(HERE / "qml" / "Main.qml")))
    if not engine.rootObjects():
        return 1
    app.aboutToQuit.connect(pins.stopAllPwm)   # a pin with PWM ends low, not half on
    # `pilab.py --pwm 18:40` starts PWM on a pin (handy for trying things out)
    if "--pwm" in sys.argv[:-1]:
        gpio, _, duty = sys.argv[sys.argv.index("--pwm") + 1].partition(":")
        if gpio.isdigit() and duty.isdigit():
            pins.setPwm(int(gpio), int(duty))
    return app.exec()


if __name__ == "__main__":
    sys.exit(main())

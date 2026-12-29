"""I²C, SPI, serial and 1-Wire: what is switched on and what is connected.
Shared by Pi Lab and Settings; switching goes through the root helper
lychee-interface, which uses raspi-config.
"""

import re
import subprocess
from pathlib import Path

from PySide6.QtCore import QLocale, QObject, QProcess, Property, QTimer, Signal, Slot

from hardware import computer
from lychee_app import _, run_helper

PI5 = computer()["pi5"]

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
            return Path("/dev/ttyAMA0").exists() if PI5 else Path("/dev/serial0").exists()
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
        if not PI5:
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

        def done(ok, err):
            if not ok:
                self.failed.emit(_("That did not work: %s") % err)
            self._busy = ""
            self.refresh()

        run_helper(self, ["lychee-interface", key, "on" if on else "off"], done)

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
    isPi5 = Property(bool, lambda self: PI5, constant=True)
    needsRestart = Property(bool, lambda self: any(i["restart"] for i in self._items), notify=changed)

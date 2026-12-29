"""The page Startup of Settings: what the computer starts from, the bootloader (EEPROM)
and its updates, speed profiles and extras (config.txt). Reading needs no root; changes go through the root
helpers lychee-boot and lychee-bootconfig (in session/), which check every value.

For a test, LYCHEE_BOOT_FAKE can point to a file with a pretend bootloader config.
"""

import json
import os
import re
import sys
import threading
from datetime import datetime
from pathlib import Path

from PySide6.QtCore import QDate, QLocale, QObject, QProcess, Property, Signal, Slot

from hardware import computer
from disks import disk_title, kind_name, read_devices, run
from lychee_app import HELPERS, _, helper_problem, run_helper

BOOTCONFIG = Path(__file__).resolve().parents[2] / "session" / "lychee-bootconfig"   # only to read
PENDING_FLAG = Path("/run/rpi-eeprom-update-pending")
WRITTEN_ORDER = Path("/run/lychee-boot-order")   # see session/lychee-boot
WRITTEN_CONFIG = Path("/run/lychee-boot-config")

# The digits of BOOT_ORDER, read from right to left.
BOOT_MODES = {"1": "sd", "2": "network", "4": "usb", "5": "usb", "6": "nvme", "7": "network"}
# What /proc/device-tree/chosen/bootloader/boot-mode says the Pi started from.
STARTED_FROM = {1: "sd", 2: "network", 4: "usb", 5: "usb", 6: "nvme", 7: "network"}


def parse_order(value):
    """0xf146 → ["nvme", "usb", "sd"]: the order the bootloader tries."""
    order = []
    for digit in reversed(value.lower().removeprefix("0x")):
        kind = BOOT_MODES.get(digit)
        if kind and kind not in order:
            order.append(kind)
    return order


def boot_order_of(config):
    m = re.search(r"^BOOT_ORDER=(\S+)", config, re.M)
    return m.group(1).lower() if m else ""


def full_off(config):
    """Switched off, it gives no power to its pins any more either."""
    return bool(re.search(r"^POWER_OFF_ON_HALT=1\s*$", config, re.M))


def has_network(config):
    """It starts from the network when no drive has a system."""
    return "2" in boot_order_of(config).removeprefix("0x")


def date_text(timestamp):
    if not timestamp:
        return ""
    d = datetime.fromtimestamp(int(timestamp))
    return QLocale().toString(QDate(d.year, d.month, d.day), QLocale.LongFormat)


class Boot(QObject):
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)
    _loaded = Signal("QVariantMap")      # from the thread that reads the bootloader

    def __init__(self):
        super().__init__()
        self._state = {}
        self._firmware = {"loading": True}
        self._busy = ""
        self._config = {}
        self._loaded.connect(self._got_firmware)
        self.readConfig()
        self.refresh()

    # -- reading -----------------------------------------------------------------
    @Slot()
    def refresh(self):
        self._read_disks()
        self.readConfig()
        self.changed.emit()
        threading.Thread(target=self._read_firmware, daemon=True).start()

    def _read_firmware(self):
        """Slow (a second or two), so in a thread."""
        if not computer()["bootloader"]:
            self._loaded.emit({})
            return
        fake = os.environ.get("LYCHEE_BOOT_FAKE")
        if fake:
            try:
                config = Path(fake).read_text()
            except OSError:
                config = ""
        else:
            config = run("rpi-eeprom-config")
        status = run("rpi-eeprom-update")
        info = {"order": boot_order_of(config)}
        m = re.search(r"CURRENT:.*\((\d+)\)", status)
        info["current"] = m.group(1) if m else ""
        m = re.search(r"LATEST:.*\((\d+)\)", status)
        info["latest"] = m.group(1) if m else ""
        info["available"] = "BOOTLOADER: update available" in status
        bootfs = (run("rpi-eeprom-update", "-b").strip() or "/boot/firmware")
        image = Path(bootfs) / "pieeprom.upd"
        try:
            flag = PENDING_FLAG.read_text()
        except OSError:
            flag = ""
        # A Pi 5 writes the bootloader at once ("immediate"); others leave
        # pieeprom.upd to be installed at the next restart.
        waiting = bool(flag) and image.is_file()
        written = flag.startswith("immediate") and not waiting
        info["pending"] = waiting or written
        info["written"] = written
        if waiting:
            config = run("rpi-eeprom-config", str(image)) or config
            info["pendingOrder"] = boot_order_of(config)
        else:
            try:
                info["pendingOrder"] = WRITTEN_ORDER.read_text().strip().lower() if written else ""
            except OSError:
                info["pendingOrder"] = ""
            try:
                config = WRITTEN_CONFIG.read_text() if written else config
            except OSError:
                pass
        info["fullOff"] = full_off(config)      # as chosen: also when it waits for a restart
        info["network"] = has_network(config)
        info["installScreen"] = bool(re.search(r"^NET_INSTALL_AT_POWER_ON=1\s*$", config, re.M))
        self._loaded.emit(info)

    def _got_firmware(self, info):
        order = info.get("order", "")
        pending = info.get("pendingOrder", "")
        self._firmware = {
            "loading": False,
            "order": order,
            "orderList": [kind_name(k) for k in parse_order(order)],
            "choice": self._choice(order),
            "pending": info.get("pending", False),
            "written": info.get("written", False),
            "pendingOrder": pending if pending != order else "",
            "pendingList": [kind_name(k) for k in parse_order(pending)] if pending != order else [],
            "pendingChoice": self._choice(pending) if pending and pending != order else "",
            "current": date_text(info.get("current")),
            "latest": date_text(info.get("latest")),
            "available": info.get("available", False),
            "fullOff": info.get("fullOff", False),
            "network": info.get("network", False),
            "installScreen": info.get("installScreen", False),
        }
        self.changed.emit()

    @staticmethod
    def _choice(order):
        kinds = parse_order(order)
        if not kinds:
            return ""
        return "sd" if kinds[0] == "sd" else ("usb" if kinds[0] in ("usb", "nvme") else "other")

    def _started_from(self):
        try:
            mode = int.from_bytes(Path("/proc/device-tree/chosen/bootloader/boot-mode").read_bytes()[:4], "big")
        except (OSError, ValueError):
            mode = 0
        return STARTED_FROM.get(mode, "")

    def _read_disks(self):
        runs = next((disk_title(dev) for dev in read_devices() if dev["system"]), "")
        self._state = {"startedFrom": kind_name(self._started_from()),
                       "runsFrom": runs}

    # -- the helper --------------------------------------------------------------
    def _helper(self, key, args, finished):
        """Runs lychee-boot; finished(ok, error)."""
        if self._busy:
            return
        self._busy = key
        self.changed.emit()
        proc = QProcess(self)

        def end(code, _status):
            err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
            proc.deleteLater()
            self._busy = ""
            finished(code == 0, helper_problem(err) or _("no permission"))
            self.changed.emit()

        proc.finished.connect(end)
        proc.start("sudo", ["-n", str(HELPERS / "lychee-boot"), *args])

    def _simple(self, key, args, message):
        def finished(ok, err):
            if ok:
                self.done.emit(message)
            else:
                self.failed.emit(_("That did not work: %s") % err)
            self.refresh()
        self._helper(key, args, finished)

    # -- boot order and bootloader -----------------------------------------------
    @Slot(str)
    def setOrder(self, choice):
        if choice not in ("sd", "usb"):
            return
        self._simple("order", ["order", choice],
                     _("The new order works from the next restart. The other drives stay a fallback."))

    @Slot(bool)
    def setFullOff(self, on):
        self._simple("halt", ["halt", "full" if on else "standby"], _("This works after a restart."))

    # Settings → Advanced
    @Slot(bool)
    def setNetwork(self, on):
        self._simple("network", ["network", "on" if on else "off"], _("This works after a restart."))

    @Slot(bool)
    def setInstallScreen(self, on):
        self._simple("install", ["install-screen", "always" if on else "asked"], _("This works after a restart."))

    @Slot()
    def resetFirmware(self):
        self._simple("reset", ["firmware", "reset"], _("The bootloader has its standard settings from the next restart."))

    @Slot()
    def installFirmware(self):
        self._simple("firmware", ["firmware", "update"],
                     _("The bootloader is updated at the next restart. Do not switch the computer off while it starts."))

    @Slot()
    def cancelFirmware(self):
        self._simple("firmware", ["firmware", "cancel"], _("Nothing changes at the next restart."))

    # -- config.txt and rotation -------------------------------------------------
    @Slot()
    def readConfig(self):
        """What the helper finds in config.txt and cmdline.txt; reading needs no root."""
        try:
            state = json.loads(run(sys.executable, "-B", str(BOOTCONFIG), "show")) if computer()["pi"] else {}
        except ValueError:
            state = {}
        if state:
            state["screens"] = self._connected()
            state["fan"] = any(self._first_line(p) == "pwmfan" for p in Path("/sys/class/hwmon").glob("hwmon*/name"))
        self._config = state
        self.changed.emit()

    @staticmethod
    def _first_line(path):
        try:
            return path.read_text().strip()
        except OSError:
            return ""

    @classmethod
    def _connected(cls):
        """The screens that are connected now, by their kernel name (HDMI-A-1)."""
        found = [p.parent.name.split("-", 1)[1] for p in sorted(Path("/sys/class/drm").glob("card*-*/status"))
                 if cls._first_line(p) == "connected"]
        return [n for n in found if n.startswith(("HDMI-A-", "DSI-", "DPI-", "DP-", "Composite-"))]

    @staticmethod
    def _extra_name(name):
        return {
            "wifi-off": _("Turn off built-in Wi-Fi"),
            "bluetooth-off": _("Turn off built-in Bluetooth"),
            "pcie-gen3": _("Faster SSD connection (PCIe Gen 3)"),
            "infrared": _("Infrared receiver"),
            "power-button": _("Power button on the GPIO pins"),
            "clock-ds3231": _("Clock module (DS3231)"),
            "sound-dac": _("Sound card"), "sound-dacplus": _("Sound card"), "sound-iqaudio": _("Sound card"),
            "i2c": "I²C",
        }.get(name, name)

    def _change_config(self, args):
        if self._busy:
            return
        self._busy = "config"
        self.changed.emit()

        def finished(ok, err):
            self._busy = ""
            if ok:
                self.done.emit(_("This works after a restart."))
            elif err.startswith("clash "):
                self.failed.emit(_("This needs the same pins as: %s. Turn that off first.")
                                 % self._extra_name(err.split(" ", 1)[1]))
            else:
                self.failed.emit(_("That did not work: %s") % err)
            self.readConfig()
        run_helper(self, ["lychee-bootconfig", *args], finished)

    @Slot(str)
    def setOverclock(self, profile):
        self._change_config(["overclock", profile])

    @Slot(str, bool)
    def setExtra(self, name, on):
        self._change_config(["overlay", name, "on" if on else "off"])

    @Slot(str, str)
    def setTurn(self, screen, degrees):
        self._change_config(["rotate", screen, degrees])

    config = Property("QVariantMap", lambda self: self._config, notify=changed)
    state = Property("QVariantMap", lambda self: self._state, notify=changed)
    firmware = Property("QVariantMap", lambda self: self._firmware, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)

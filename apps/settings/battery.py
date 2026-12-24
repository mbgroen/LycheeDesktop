"""The battery for Settings → Power and lock: how full it is and the power
profile, read from UPower and power-profiles-daemon (their commands), like
shell/Battery.qml. For testing without a battery: LYCHEE_BATTERY="<percent>
<charging|discharging|full|plugged> <seconds>" with LYCHEE_COMPUTER=laptop.
"""
import os
import re
import subprocess

from PySide6.QtCore import QObject, Property, QTimer, Signal, Slot

from hardware import computer
from lychee_app import _

PROFILES = ("power-saver", "balanced", "performance")
UNITS = {"second": 1, "seconds": 1, "minute": 60, "minutes": 60, "hour": 3600, "hours": 3600,
         "day": 86400, "days": 86400}
STATES = {"charging": "charging", "fully-charged": "full", "pending-charge": "plugged"}


def _output(*args):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=5,
                              env={**os.environ, "LC_ALL": "C"}).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def parse_upower(text):
    """What `upower -i` says about all batteries together; {} without one."""
    values = dict(re.findall(r"^\s*([a-z -]+):\s+(.+?)\s*$", text, re.M))
    if values.get("present") != "yes" or not values.get("percentage", "").endswith("%"):
        return {}
    state = STATES.get(values.get("state"), "discharging")
    seconds = 0
    length = values.get("time to full" if state == "charging" else "time to empty", "").split()
    if state in ("charging", "discharging") and len(length) == 2 and length[1] in UNITS:
        seconds = float(length[0].replace(",", ".")) * UNITS[length[1]]
    return {"percent": round(float(values["percentage"][:-1].replace(",", "."))), "state": state,
            "seconds": int(seconds)}


def parse_profiles(text):
    """The profiles of `powerprofilesctl list`, and the one in use."""
    found = re.findall(r"^(\*?)\s*(power-saver|balanced|performance):\s*$", text, re.M)
    names = [p for p in PROFILES if any(name == p for _star, name in found)]
    return names, next((name for star, name in found if star), "")


def read():
    if not computer()["battery"]:
        return {}
    pretend = re.fullmatch(r"(\d+) (charging|discharging|full|plugged)(?: (\d+))?", os.environ.get("LYCHEE_BATTERY", ""))
    if pretend:
        return {"percent": int(pretend[1]), "state": pretend[2], "seconds": int(pretend[3] or 0)}
    return parse_upower(_output("upower", "-i", "/org/freedesktop/UPower/devices/DisplayDevice"))


def duration(seconds):
    minutes = max(1, round(seconds / 60))
    return _("%1 min").replace("%1", str(minutes)) if minutes < 60 else \
        _("%1 h %2 min").replace("%1", str(minutes // 60)).replace("%2", str(minutes % 60))


def status(battery):
    state, seconds = battery["state"], battery["seconds"]
    if state == "full":
        return _("Fully charged")
    if state == "plugged":
        return _("Plugged in, not charging")
    if state == "charging":
        return _("Charging · %1 until full").replace("%1", duration(seconds)) if seconds else _("Charging")
    return _("%1 left").replace("%1", duration(seconds)) if seconds else _("On battery")


class Battery(QObject):
    changed = Signal()

    def __init__(self):
        super().__init__()
        self._info = {}
        self._profiles, self._profile = [], ""
        self.refresh()
        self._timer = QTimer(self, interval=10000, timeout=self.refresh)
        if self._info:
            self._timer.start()

    @Slot()
    def refresh(self):
        battery = read()
        self._info = {**battery, "status": status(battery)} if battery else {}
        if battery:
            self._profiles, self._profile = parse_profiles(_output("powerprofilesctl", "list"))
        self.changed.emit()

    @Slot(str)
    def setProfile(self, name):
        if name in self._profiles:
            _output("powerprofilesctl", "set", name)
            self.refresh()

    info = Property("QVariantMap", lambda self: self._info, notify=changed)
    profiles = Property("QVariantList", lambda self: self._profiles, notify=changed)
    profile = Property(str, lambda self: self._profile, notify=changed)

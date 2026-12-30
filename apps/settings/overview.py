"""What the page Overview of Settings needs that no other page reads: this Pi in one line, and
what needs attention (updates, a full disk, too little power, too much heat).

The updates are counted like the top bar does (shell/SoftwareUpdates.qml) and the power as in
Pi health (shell/pi/PiHealth.qml). Both run beside the window, so Settings opens at once.
"""
import re
import shutil
from pathlib import Path

from PySide6.QtCore import QCoreApplication, QLocale, QObject, QProcess, Property, Signal, Slot

from lychee_app import _, forgets_changes
from hardware import computer

GB = 1024 ** 3
LISTS, INSTALLED = Path("/var/lib/apt/lists"), Path("/var/lib/dpkg/status")
COUNT = ("LC_ALL=C apt-get -s -q -o Debug::NoLocking=1 upgrade --with-new-pkgs 2>/dev/null || exit 1; "
         "if [ \"$0\" = true ] && [ ! -e /run/rpi-eeprom-update-pending ] && command -v rpi-eeprom-update >/dev/null; then "
         "rpi-eeprom-update >/dev/null 2>&1; [ $? -eq 1 ] && echo 'Inst bootloader'; fi; exit 0")


def read_updates(text):
    """(how many, whether Lychee is one of them) from what apt-get -s says."""
    names = re.findall(r"^Inst (\S+)", text, re.M)
    return len(names), any(n == "lychee-desktop" for n in names)


def read_power(text):
    """"now", "earlier" or "" for too little power, and whether the Pi slows down by heat."""
    m = re.search(r"throttled=0x([0-9a-fA-F]+)", text)
    bits = int(m.group(1), 16) if m else 0
    low = "now" if bits & 1 else "earlier" if bits >> 16 & 1 else ""
    return low, bool(bits >> 2 & 1) and low != "now"


def nearly_full(free, total):
    return total > 0 and free < total / 10 and free < 5 * GB


class Overview(QObject):
    changed = Signal()

    def __init__(self):
        super().__init__()
        # updates: -1 while they are not known
        self._state = {"about": "", "updates": -1, "lychee": False, "full": False, "space": "", "power": "", "hot": False, "temp": 0}
        self._seen = None          # the lists of software and what is installed, when the updates were counted
        self._running = {}
        QCoreApplication.instance().aboutToQuit.connect(self._stop)

    def _stop(self):
        """The window closes while a command still runs."""
        for proc in self._running.values():
            proc.blockSignals(True)
            proc.kill()
            proc.waitForFinished(500)
        self._running.clear()

    def _set(self, **new):
        state = {**self._state, **new}
        if state != self._state:
            self._state = state
            self.changed.emit()

    @staticmethod
    def _about(version):
        try:
            m = re.search(r"MemTotal:\s+(\d+)", Path("/proc/meminfo").read_text())
        except OSError:
            m = None
        memory = QLocale().formattedDataSize(int(m.group(1)) * 1024, 0, QLocale.DataSizeTraditionalFormat) if m else ""
        return " · ".join(filter(None, (re.sub(r" Rev [\d.]+$", "", computer()["name"]), memory, f"Lychee Desktop {version.split('~')[0]}".strip())))

    def _start(self, name, args, use):
        """Runs a command beside the window; use(text) gets what it says, or None when it failed."""
        if name in self._running:
            return
        proc = self._running[name] = QProcess(self)

        def end(text):
            if self._running.pop(name, None):
                proc.deleteLater()
                use(text)
        proc.finished.connect(lambda code, _status: end(
            bytes(proc.readAllStandardOutput()).decode(errors="replace") if code == 0 else None))
        proc.errorOccurred.connect(lambda _error: end(None))
        proc.start(args[0], args[1:])

    @staticmethod
    def _lists():
        """When the lists of software and the installed packages last changed; None without lists."""
        try:
            times = [p.stat().st_mtime for p in LISTS.glob("*_Packages*")]
            return (max(times), INSTALLED.stat().st_mtime) if times else None
        except OSError:
            return None

    @Slot()
    def refresh(self):
        """The page asks for this when it opens and when you come back to the window."""
        disk = shutil.disk_usage("/")
        size = lambda n: QLocale().formattedDataSize(n, 1, QLocale.DataSizeTraditionalFormat)
        self._set(full=nearly_full(disk.free, disk.total), space=_("%s free of %s") % (size(disk.free), size(disk.total)))
        if not self._state["about"]:
            self._start("version", ["dpkg-query", "-W", "-f", "${Version}", "lychee-desktop"],
                        lambda text: self._set(about=self._about(text or "")))
        if computer()["kind"] == "pi":
            self._start("power", ["vcgencmd", "get_throttled"], self._power)
        seen = self._lists()
        if forgets_changes() or seen is None:       # then updates have to wait, or nothing is known
            self._set(updates=-1, lychee=False)
        elif seen != self._seen:
            self._seen = seen
            self._start("updates", ["sh", "-c", COUNT, str(computer()["bootloader"]).lower()], self._updates)

    def _updates(self, text):
        if text is None:
            self._seen = None
            return self._set(updates=-1, lychee=False)
        count, lychee = read_updates(text)
        self._set(updates=count, lychee=lychee)

    def _power(self, text):
        low, hot = read_power(text or "")
        try:
            temp = round(int(Path(computer()["sensor"]).read_text()) / 1000)
        except (OSError, ValueError):
            temp = 0
        self._set(power=low, hot=hot, temp=temp)

    state = Property("QVariantMap", lambda self: self._state, notify=changed)

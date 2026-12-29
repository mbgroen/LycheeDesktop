"""The page Advanced of Settings: the rest of raspi-config, rarely needed or able to do harm.
Reading needs no root; changes go through the root helper lychee-advanced (the bootloader:
boot.py). One of them has no sudo rule without a password: administrator without a password
asks for yours first, as the page People does.
"""

import subprocess
from pathlib import Path

from PySide6.QtCore import QObject, QProcess, Property, Signal, Slot

from hardware import computer
from lychee_app import HELPERS, _, helper_problem, run_helper
from tweaks import raspi_get

BETA = Path("/etc/apt/sources.list.d/beta.list")          # where raspi-config keeps it


def asks_password():
    """sudo -k: also when it remembers your password."""
    return subprocess.run(["sudo", "-n", "-k", "true"], capture_output=True).returncode != 0


class Advanced(QObject):
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)

    def __init__(self):
        super().__init__()
        self._state = {}
        self._busy = ""

    @Slot()
    def refresh(self):
        """The page asks for this when it opens."""
        if not computer()["pi"]:
            return
        self._state = {
            "serial": raspi_get("serial_cons") == "0",
            "ownNames": raspi_get("net_names") == "0",
            "twoBootloaders": raspi_get("ab_firmware") == "0",
            "composite": raspi_get("composite") == "0",
            "beta": BETA.exists(),
            "asksPassword": asks_password(),
        }
        self.changed.emit()

    def _finished(self, ok, err, message):
        self._busy = ""
        self.refresh()
        if ok:
            self.done.emit(message)
        elif err == "no-password":
            self.failed.emit(_("You have no password yet. Choose one first, in People."))
        else:
            self.failed.emit(_("That did not work: %s") % err)

    def _helper(self, key, args, message):
        if self._busy:
            return
        self._busy = key
        self.changed.emit()
        run_helper(self, ["lychee-advanced", *args], lambda ok, err: self._finished(ok, err, message))

    @Slot(bool)
    def setSerial(self, on):
        self._helper("serial", ["serial-login", "on" if on else "off"], _("This works after a restart."))

    @Slot(bool)
    def setOwnNames(self, on):
        self._helper("names", ["net-names", "own" if on else "classic"], _("This works after a restart."))

    @Slot(bool)
    def setTwoBootloaders(self, on):
        self._helper("two", ["two-bootloaders", "on" if on else "off"], _("This works after a restart."))

    @Slot(bool)
    def setComposite(self, on):
        self._helper("composite", ["composite", "on" if on else "off"], _("This works after a restart."))

    @Slot(bool)
    def setBeta(self, on):
        self._helper("beta", ["beta", "on" if on else "off"],
                     _("The test versions come with the next updates.") if on
                     else _("New updates are the normal ones again. What is installed stays."))

    @Slot()
    def askPassword(self):
        self._helper("admin", ["admin-password", "ask"], _("The system asks for your password again."))

    @Slot(str)
    def neverAskPassword(self, secret):
        """With your password, which goes to sudo only and is not kept."""
        if self._busy or not secret:
            return
        self._busy = "admin"
        self.changed.emit()
        proc = QProcess(self)

        def finished(code, _status):
            err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
            proc.deleteLater()
            if code != 0 and ("try again" in err or "incorrect password" in err):
                self._busy = ""
                self.changed.emit()
                self.failed.emit(_("The password is not right."))
                return
            self._finished(code == 0, helper_problem(err) or _("no permission"),
                           _("The system no longer asks for your password."))
        proc.finished.connect(finished)
        proc.started.connect(lambda: (proc.write((secret + "\n").encode()), proc.closeWriteChannel()))
        proc.start("sudo", ["-k", "-S", "-p", "", "--", str(HELPERS / "lychee-advanced"), "admin-password", "never"])

    state = Property("QVariantMap", lambda self: self._state, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)

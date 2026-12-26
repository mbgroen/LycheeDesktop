"""The firewall for Settings → Access from outside, through the root helper lychee-firewall."""
import json

from PySide6.QtCore import QObject, QProcess, Property, Signal, Slot

from lychee_app import HELPERS, _, run_helper


class Firewall(QObject):
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)

    def __init__(self):
        super().__init__()
        # known: only root can see the rules, so the helper has to answer first
        self._state = {"known": False, "on": False, "failed": False, "other": "", "open": []}
        self._busy = False

    @Slot()
    def refresh(self):
        proc = QProcess(self)

        def finished(code, _status):
            out = bytes(proc.readAllStandardOutput()).decode(errors="replace")
            proc.deleteLater()
            try:
                self._state = dict(json.loads(out), known=True) if code == 0 else dict(self._state, known=False)
            except ValueError:
                self._state = dict(self._state, known=False)
            self.changed.emit()
        proc.finished.connect(finished)
        proc.start("sudo", ["-n", str(HELPERS / "lychee-firewall"), "status"])

    @Slot(bool)
    def turn(self, on):
        if self._busy:
            return
        self._busy = True
        self.changed.emit()

        def finished(ok, error):
            self._busy = False
            self.refresh()
            if ok:
                self.done.emit(_("The firewall is on.") if on else _("The firewall is off."))
            else:
                self.failed.emit(_("That did not work: %s") % error)
        run_helper(self, ["lychee-firewall", "on" if on else "off"], finished)

    state = Property("QVariantMap", lambda self: self._state, notify=changed)
    busy = Property(bool, lambda self: self._busy, notify=changed)

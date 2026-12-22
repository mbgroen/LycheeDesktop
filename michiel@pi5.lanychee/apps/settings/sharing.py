"""Settings → Remote access → Share folders: your folders on a Mac or PC (Samba).
Reading works as you; changes go through the root helper lychee-share, which
checks them again and only shares folders of your own."""

import json
import os
import socket
import subprocess
from pathlib import Path

from PySide6.QtCore import QObject, QProcess, Property, Signal, Slot

from lychee_app import HELPERS, _

STATE = Path("/var/lib/lychee/shares.json")
SMBD = Path("/usr/sbin/smbd")


class Sharing(QObject):
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)

    HELPER = str(HELPERS / "lychee-share")

    def __init__(self):
        super().__init__()
        self._me = os.environ.get("USER") or ""
        self._home = Path.home()
        self._media = Path("/media") / self._me
        self._state = {"installed": False, "on": False, "password": False, "shares": [], "user": self._me, "address": ""}
        self._busy = ""
        self._place = None          # the folder the chooser shows; None: the first list

    # -- reading ------------------------------------------------------------------
    @Slot()
    def refresh(self):
        try:
            saved = json.loads(STATE.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            saved = {}
        try:
            on = subprocess.run(["systemctl", "is-active", "-q", "smbd"], timeout=5).returncode == 0
        except (OSError, subprocess.SubprocessError):
            on = False
        self._state = {
            "installed": SMBD.exists(), "on": on,
            "password": saved.get("people", {}).get(self._me) == os.getuid(),
            "shares": [dict(s, place=self._short(s["path"]), missing=not os.path.isdir(s["path"]))
                       for s in saved.get("shares", []) if s["owner"] == self._me],
            "user": self._me, "address": socket.gethostname().split(".")[0] + ".local",
        }
        self.changed.emit()

    def _short(self, path):
        path = str(path)
        home = str(self._home)
        if path.startswith(home + "/"):
            return path[len(home) + 1:].replace("/", " › ")
        return path.replace(str(self._media) + "/", "", 1).replace("/", " › ")

    # -- choosing a folder ----------------------------------------------------------
    @staticmethod
    def _inside(folder):
        try:
            return sorted((p for p in folder.iterdir() if not p.name.startswith(".") and p.is_dir()
                           and os.access(p, os.R_OK | os.X_OK)), key=lambda p: p.name.lower())
        except OSError:
            return []

    @Slot(str)
    def browse(self, path):
        """Shows the folders in this one; "" is the first list (home folder and drives)."""
        self._place = Path(path) if path else None
        self.changed.emit()

    @Slot()
    def up(self):
        at = self._place
        self.browse("" if at is None or at.parent in (self._home, self._media) else str(at.parent))

    def _folders(self):
        if self._place is not None:
            return [{"path": str(p), "label": p.name, "drive": False} for p in self._inside(self._place)]
        return ([{"path": str(p), "label": p.name, "drive": False} for p in self._inside(self._home)]
                + [{"path": str(p), "label": p.name, "drive": True} for p in self._inside(self._media)
                   if os.path.ismount(p)])

    # -- changing -----------------------------------------------------------------
    def _run(self, key, args, message="", stdin="", then=None):
        if self._busy:
            return
        self._busy = key
        self.changed.emit()
        proc = QProcess(self)

        def finished(code, _status):
            err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
            proc.deleteLater()
            self._busy = ""
            self.refresh()
            if code != 0:
                if "password is required" in err or "not allowed" in err:
                    err = _("Only an administrator can do this.")
                self.failed.emit(_("That did not work: %s") % (err or _("no permission")))
            elif then:
                then()
            elif message:
                self.done.emit(message)
        proc.finished.connect(finished)
        proc.started.connect(lambda: (proc.write(stdin.encode()), proc.closeWriteChannel()))
        proc.start("sudo", ["-n", self.HELPER, *args])

    @Slot()
    def install(self):
        self._run("install", ["install"], _("Sharing is installed."))

    @Slot(bool)
    def turn(self, on):
        self._run("on", ["on" if on else "off"],
                  _("Your folders are shared.") if on else _("Your folders are no longer shared."))

    @Slot(str, str, bool)
    def setPassword(self, secret, again, turn_on):
        if len(secret) < 8:
            self.failed.emit(_("Use at least 8 characters."))
        elif secret != again:
            self.failed.emit(_("The two passwords are not the same."))
        else:
            self._run("password", ["password"], _("The password is changed."), secret + "\n",
                      (lambda: self.turn(True)) if turn_on else None)

    @Slot(str)
    def add(self, path):
        """Shares a folder under its own name; with a number when that name is taken."""
        base = "".join(c if c.isalnum() or c in " ._-" else "-" for c in Path(path).name).strip(" .-")[:50].strip(" .-")
        base = base or _("Folder")
        names = {s["name"].lower() for s in self._state["shares"]}
        name, n = base, 2
        while name.lower() in names:
            name, n = f"{base} {n}", n + 1
        self._run("add", ["add", name, path, "read"], _("%s is shared.") % name)

    @Slot(str, bool)
    def setWrite(self, name, on):
        self._run("access", ["access", name, "write" if on else "read"])

    @Slot(str)
    def remove(self, name):
        self._run("remove", ["remove", name], _("%s is no longer shared. The files are still there.") % name)

    state = Property("QVariantMap", lambda self: self._state, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)
    folders = Property("QVariantList", lambda self: self._folders(), notify=changed)
    place = Property(str, lambda self: str(self._place or ""), notify=changed)
    placeLabel = Property(str, lambda self: self._short(self._place) if self._place else "", notify=changed)

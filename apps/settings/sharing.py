"""Settings → Access from outside → Share folders: your folders on a Mac or PC (Samba).
Reading works as you; changes go through the root helper lychee-share, which
checks them again and only shares folders of your own."""

import json
import os
import socket
import subprocess
import time
from pathlib import Path

from gi.repository import Gio, GLib
from PySide6.QtCore import QObject, QProcess, Property, Signal, Slot

from lychee_app import HELPERS, _

STATE = Path("/var/lib/lychee/shares.json")
SMBD = Path("/usr/sbin/smbd")
PLACES = ("/media", "/mnt", "/srv")     # besides the home folder, as in session/lychee-share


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
        self._signal = 0            # the answer of the folder window we wait for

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
        media = str(self._media) + "/"
        return path[len(media):].replace("/", " › ") if path.startswith(media) else path

    # -- choosing a folder ----------------------------------------------------------
    @Slot()
    def choose(self):
        """Opens the folder window of the system (the file chooser portal), as other
        apps do, and shares the folder that is chosen."""
        if self._busy:
            return
        try:
            # Kept: without someone holding it the connection closes, and the answer never comes
            bus = self._bus = Gio.bus_get_sync(Gio.BusType.SESSION)
            token = "lychee%d" % time.monotonic_ns()
            request = "/org/freedesktop/portal/desktop/request/%s/%s" % (
                bus.get_unique_name()[1:].replace(".", "_"), token)
            options = {"handle_token": GLib.Variant("s", token), "directory": GLib.Variant("b", True),
                       "accept_label": GLib.Variant("s", _("Share")),
                       "current_folder": GLib.Variant("ay", os.fsencode(self._home) + b"\0")}
            self._signal = bus.signal_subscribe("org.freedesktop.portal.Desktop", "org.freedesktop.portal.Request",
                                                "Response", request, None, Gio.DBusSignalFlags.NONE, self._chosen)
            self._busy = "choose"
            self.changed.emit()
            bus.call("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop",
                     "org.freedesktop.portal.FileChooser", "OpenFile",
                     GLib.Variant("(ssa{sv})", ("", _("Choose a folder to share"), options)),
                     None, Gio.DBusCallFlags.NONE, -1, None, self._asked)
        except GLib.Error as e:
            self._chosen_end(bus=None)
            self.failed.emit(_("That did not work: %s") % e.message)

    def _asked(self, bus, result):
        try:
            bus.call_finish(result)
        except GLib.Error as e:
            self._chosen_end(bus)
            self.failed.emit(_("That did not work: %s") % e.message)

    def _chosen_end(self, bus):
        if bus and self._signal:
            bus.signal_unsubscribe(self._signal)
        self._signal = 0
        self._busy = ""
        self.changed.emit()

    def _chosen(self, bus, _sender, _path, _interface, _name, params):
        self._chosen_end(bus)
        code, results = params.unpack()
        uris = results.get("uris") or []
        if code == 0 and uris:
            self.add(Gio.File.new_for_uri(uris[0]).get_path() or "")

    def _refusal(self, path):
        """Why this folder cannot be shared, or "" (the helper checks it again)."""
        real = os.path.realpath(path) if path else ""
        home = os.path.realpath(self._home)
        if real == home:
            return _("Your whole home folder cannot be shared: it also holds your passwords and keys. Choose a folder in it.")
        root = next((r for r in (home, *PLACES) if real.startswith(r + "/")), "")
        if not root:
            return _("System folders cannot be shared. Choose a folder in your home folder or on a drive.")
        if any(part.startswith(".") for part in real[len(root) + 1:].split("/")):
            return _("A hidden folder cannot be shared.")
        if any(s["path"] == real for s in self._state["shares"]):
            return _("This folder is shared already.")
        return ""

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
        refusal = self._refusal(path)
        if refusal:
            self.failed.emit(refusal)
            return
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

"""Accessibility: the choices are kept in ~/.config/lychee/accessibility.json.
The shell (shell/Accessibility.qml) applies high contrast and runs the screen
reader and the on-screen keyboard; lychee-labwc puts the magnifier and sticky
keys in the labwc settings; slow keys are a root helper (lychee-keys)."""

import json
import shutil
from pathlib import Path

from PySide6.QtCore import QFileSystemWatcher, QObject, QProcess, Property, Signal, Slot

from lychee_app import _, run_helper

CONFIG = Path.home() / ".config" / "lychee"
SLOW_KEYS = Path("/etc/lychee/slow-keys")
LABWC = Path(__file__).resolve().parent.parent.parent / "session" / "lychee-labwc"
SWITCHES = ("highContrast", "screenReader", "keyboard", "keyboardTouch", "stickyKeys", "lessMotion")
# What a switch needs: the program, and the packages that bring it
NEEDS = {"screenReader": ("orca", ["orca", "speech-dispatcher", "speech-dispatcher-espeak-ng"]),
         "keyboard": ("wvkbd-mobintl", ["wvkbd"]), "keyboardTouch": ("wvkbd-mobintl", ["wvkbd"])}


class Accessibility(QObject):
    changed = Signal()
    failed = Signal(str)

    def __init__(self):
        super().__init__()
        CONFIG.mkdir(parents=True, exist_ok=True)
        self._file = CONFIG / "accessibility.json"
        self._busy = ""
        # the folder: the shell writes the file too (the keyboard shortcuts)
        self._watch = QFileSystemWatcher([str(CONFIG)], self)
        self._watch.directoryChanged.connect(self._look)
        self._watch.fileChanged.connect(self._look)
        self._look()

    def _look(self):
        if self._file.exists() and str(self._file) not in self._watch.files():
            self._watch.addPath(str(self._file))
        self.changed.emit()

    def _read(self):
        try:
            saved = json.loads(self._file.read_text())
        except (OSError, ValueError):
            return {}
        return saved if isinstance(saved, dict) else {}

    def _write(self, key, value):
        saved = self._read()
        saved[key] = value
        self._file.write_text(json.dumps(saved, indent=2))
        self._look()

    @Slot(str, bool)
    def set(self, key, on):
        if key not in SWITCHES or self._busy:
            return
        program, packages = NEEDS.get(key, ("", []))
        if on and program and not shutil.which(program):
            self._install(key, packages)
            return
        self._write(key, on)
        if key == "stickyKeys":
            self._labwc()

    def _install(self, key, packages):
        """Raspberry Pi OS Lite does not have it: install it, then turn it on."""
        self._set_busy(key)

        def installed(ok, err):
            self._set_busy("")
            if ok:
                self._write(key, True)
            else:
                self.failed.emit(_("That did not work: %s") % err)

        # New lists first: old ones may name versions that are gone. If that
        # fails, installing says what is wrong.
        run_helper(self, ["lychee-packages", "refresh"],
                   lambda _ok, _err: run_helper(self, ["lychee-packages", "install", *packages], installed))

    def _set_busy(self, key):
        self._busy = key
        self.changed.emit()

    def _labwc(self):
        QProcess.startDetached("python3", [str(LABWC), "--apply"])

    @Slot(str)
    def setMagnifier(self, shape):
        if shape in ("lens", "screen"):
            self._write("magnifier", shape)
            self._labwc()

    # -- slow keys: for everybody on this Pi, also on the login screen ----------------
    def _slow_keys(self):
        try:
            return str(int(SLOW_KEYS.read_text().strip()))
        except (OSError, ValueError):
            return "0"

    @Slot(str)
    def setSlowKeys(self, value):
        if value not in ("0", "250", "500", "1000") or self._busy:
            return
        self._set_busy("slowKeys")

        def done(ok, err):
            self._set_busy("")
            if not ok:
                self.failed.emit(_("That did not work: %s") % err)
        run_helper(self, ["lychee-keys", "slow", value], done)

    values = Property("QVariantMap", lambda self: {k: self._read().get(k) is True for k in SWITCHES}, notify=changed)
    magnifier = Property(str, lambda self: "screen" if self._read().get("magnifier") == "screen" else "lens", notify=changed)
    slowKeys = Property(str, _slow_keys, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)

#!/usr/bin/env python3
"""Drives: every disk, USB drive, stick and memory card of this computer with what is on
it; opening, ejecting, naming, checking and formatting those, writing an image to them, that the system does not use itself.
Part of Lychee Desktop.

It shows what lsblk and UDisks tell, and UDisks does the work as the person who is logged
in: no root helper and no sudo rule. apps/common/udisks.py decides which drives may be
touched at all, and looks again right before it changes something.
"""

import os
import subprocess
import sys
import threading
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))

from gi.repository import GLib   # noqa: E402
from PySide6.QtCore import QLocale, QObject, QTimer, Property, Signal, Slot   # noqa: E402

from disks import drive_problem, kind_name, model_name, parts_of, read_devices, size_text   # noqa: E402
from filewindow import FileWindow   # noqa: E402
from images import Image   # noqa: E402
from lychee_app import Computer, Theme, _, load_window, make_app, run_app   # noqa: E402
from udisks import NAMES, SHORTEST, DriveError, UDisks, can_rename   # noqa: E402

SETTINGS = HERE.parent / "settings" / "settings.py"


def usage(size, free):
    return _("%s free of %s") % (size_text(free), size_text(size))


def ends(node):
    """What is on a partition: itself, or what is in it (the system in an encrypted partition)."""
    children = node.get("children") or []
    return [end for child in children for end in ends(child)] if children else [node]


def part_shown(node, whole, volume=None):
    """One partition for the window. node: as lsblk tells it. volume: as udisks.py tells it,
    only on a drive that may be touched."""
    size, used, free = (int(node.get(k) or 0) for k in ("size", "fsused", "fsavail"))
    known = node.get("fsavail") is not None
    label, fstype, mount = node.get("label"), node.get("fstype") or "", node.get("mountpoint") or ""
    if node.get("system"):
        mount = "/"                          # also when an overlay lies over it
    if volume:
        label, fstype, mount = volume["label"], volume["fstype"], volume["mount"]
        known = volume["free"] >= 0
        if known:
            size, free = volume["size"], volume["free"]
            used = size - free
    return {
        "path": volume["path"] if volume else "", "label": label or "",
        "name": label or (_("Encrypted") if fstype == "crypto_LUKS" else _("No name") if fstype else _("Not formatted")),
        "fstype": fstype, "mount": mount, "swap": fstype == "swap",
        "locked": bool(volume and volume["locked"]) or fstype == "crypto_LUKS",
        "canLock": bool(volume and volume.get("inside")),      # an open encrypted one
        "size": size_text(node.get("size")), "usage": usage(size, free) if known else "",
        "fraction": used / max(1, used + free) if known else -1,
        "share": int(node.get("size") or 0) / max(1, whole),
        "bytes": [size, used, free] if known else [0, 0, 0],
        # In the list of the disk itself; the rest (swap, an empty frame) only under Details
        "main": fstype != "swap" and bool(volume or fstype),
        "canRename": bool(volume) and not volume["locked"] and can_rename(fstype),
    }


def health_text(told):
    """What the disk says about itself, in words; "" when it says nothing."""
    if not told:
        return ""
    facts = [_("The disk reports that it may fail soon. Copy your files to another disk now.") if told["bad"]
             else _("Good: the disk reports no problems.")]
    if told["celsius"] is not None:
        facts.append(_("Temperature: %s °C") % told["celsius"])
    if told["hours"]:
        facts.append(_("Hours in use: %s") % QLocale().toString(told["hours"]))
    return "  ·  ".join(facts)


def disk_shown(dev, drive, told):
    """One disk for the window. dev: from lsblk (or None); drive: from udisks.py, or None when
    it may only be looked at."""
    kind = dev["kind"] if dev else "sd" if drive["card"] else "usb"
    size = int((dev or drive)["size"] or 0)
    volumes = {v["device"]: v for v in drive["volumes"]} if drive else {}
    if dev:
        nodes = [end for part in parts_of(dev) for end in ends(part)]
        # Not the little frame around the logical partitions of an old disk
        nodes = [n for n in nodes if n.get("fstype") or int(n.get("size") or 0) > 1024 ** 2]
    else:
        inner = {v.get("inside") for v in drive["volumes"]}
        nodes = [{"path": v["device"], "size": v["size"]} for v in drive["volumes"] if v["path"] not in inner]
    device = (drive or {}).get("device") or dev["path"]
    maker = (model_name(dev) if dev else "") or (drive or {}).get("model", "")
    model = maker or kind_name(kind)
    system = bool(dev and dev["system"])
    parts = [part_shown(n, size, volumes.get(os.path.realpath(n.get("path") or ""))) for n in nodes]
    # The name you gave says most; the disk of the system keeps the name of its maker
    title = (not system and ", ".join(p["label"] for p in parts if p["label"])) or model
    total, used, free = (sum(column) for column in zip(*(p.pop("bytes") for p in parts))) if parts else (0, 0, 0)
    free_text = usage(total, free) if total else ""
    return {
        "device": device, "id": drive["id"] if drive else "", "kind": kind,
        "title": title, "model": model, "size": size_text(size),
        "full": title if title == model else title + ", " + model,
        "free": free_text, "fraction": used / max(1, used + free) if total else -1,
        "note": "  ·  ".join([free_text or size_text(size)] + ([kind_name(kind)] if title != kind_name(kind) else [])),
        "system": system,
        "internal": bool(drive and drive["internal"]),
        "readOnly": bool(drive["readOnly"] if drive else dev.get("ro")),
        "parts": parts,
        "health": health_text(told), "failing": bool(told and told["bad"]),
    }


class Drives(QObject):
    changed = Signal()
    progressed = Signal()
    failed = Signal(str)
    done = Signal(str, str)                  # what was done, and the text to say
    _signal = Signal()                       # UDisks said something
    _far = Signal(str, float)                # how far reading or writing an image is
    _read = Signal("QVariantList", "QVariantList")
    _finished = Signal(str, str, object)     # what, error code ("" when it worked), text or what was found

    def __init__(self):
        super().__init__()
        self._list, self._formats = [], []
        self._ready = self._encrypts = False
        self._busy = {}                      # {"id": drive, "what": "open", "eject", "rename", "check", "repair", "unlock", "lock",
                                             # "read" or "write" (an image) or "format"}
        self._checked = {}                   # what the last check found: {"id": drive, "parts": see check() of udisks.py}
        self._image, self._image_of = None, ""     # the chosen image, and for which drive
        self._progress = {}                  # {"step": "read", "write" or "compare", "part": 0 to 1}
        self._stop = threading.Event()
        self._window = FileWindow(self, self._chosen, lambda text: self.failed.emit(drive_problem("other", text)))
        self._window_of = ""
        self._disks = None
        self._reading = self._again = False
        self._timer = QTimer(self, interval=400, singleShot=True)
        self._timer.timeout.connect(self.refresh)
        self._signal.connect(self._timer.start)
        self._read.connect(self._got)
        self._finished.connect(self._on_finished)
        self._far.connect(self._on_far)
        try:
            self._disks = UDisks()
            self._disks.watch(self._signal.emit)
            self._encrypts = self._disks.can_encrypt()
        except GLib.Error:
            pass                             # no UDisks: the disks can only be looked at

    @Slot()
    def refresh(self):
        if self._reading:                    # once more when this one is ready
            self._again = True
            return
        self._reading = True

        def work():
            shown, formats = [], self._formats
            try:
                shown, formats = self._look()
            finally:                         # never leave the window waiting
                self._read.emit(shown, formats)
        threading.Thread(target=work, daemon=True).start()

    def _look(self):
        drives, health = [], {}
        if self._disks:
            try:
                objects = self._disks.objects()
                drives, health = self._disks.drives(objects), self._disks.health(objects)
            except DriveError:
                pass
        devices = {d["path"]: d for d in read_devices()}
        listed = [disk_shown(devices.pop(d["device"], None), d, health.get(d["device"])) for d in drives]
        mine = [d for d in listed if not d["internal"]]
        fixed = [d for d in listed if d["internal"]]
        fixed += [disk_shown(d, None, health.get(path)) for path, d in devices.items()]
        fixed.sort(key=lambda d: not d["system"])
        return mine + fixed, self._formats or (self._disks.can_format() if self._disks else [])

    def _got(self, disks, formats):
        self._reading = False
        # Only when something is different: the window would lose the place of the keyboard
        if (disks, formats) != (self._list, self._formats) or not self._ready:
            self._list, self._formats, self._ready = disks, formats, True
            if self._checked and not any(d["id"] == self._checked["id"] for d in disks):
                self._checked = {}           # taken out
            if self._image and not any(d["id"] == self._image_of for d in disks):
                self._image = None
            self.changed.emit()
        if self._again:
            self._again = False
            self.refresh()

    # -- doing something, in a thread -------------------------------------------
    def _start(self, what, drive_id, job):
        if self._busy or self._disks is None or not drive_id:
            return
        self._busy = {"id": drive_id, "what": what}
        if what not in ("open", "repair"):   # what was found may not be true any more
            self._checked = {}
        self.changed.emit()
        # Only a built-in disk, and writing an image, asks for a password; refused then means: none was given
        asked = what == "write" or any(d["id"] == drive_id and d["internal"] for d in self._list)

        def work():
            try:
                self._finished.emit(what, "", job() or "")
            except DriveError as e:
                self._finished.emit(what, "cancelled" if asked and e.declined else e.code, e.text)
            except Exception as e:           # never leave the window waiting
                self._finished.emit(what, "other", str(e))
        threading.Thread(target=work, daemon=True).start()

    def _on_finished(self, what, code, text):
        drive_id = self._busy.get("id")
        self._busy = {}
        self._progress = {}
        if what == "read":
            self._image, self._image_of = (None, "") if code else (text, drive_id)
            self.changed.emit()
            if code and code != "stopped":
                self.failed.emit(drive_problem(code))
            return
        if what == "write" and code != "cancelled":
            self._image = None
        if what == "check" and not code:
            self._checked = {"id": drive_id, "parts": text}
            states = [p["state"] for p in text]
            text = (_("The check found errors.") if "errors" in states or "unsure" in states
                    else _("No errors found.") if "good" in states else _("The Pi cannot check this drive."))
        elif what == "repair" and not code:
            path, repaired = text
            self._checked = {**self._checked, "parts": [
                {**p, "state": "repaired" if repaired else "broken", "repair": False} if p["path"] == path else p
                for p in self._checked.get("parts", [])]}
            text = _("The drive is repaired.") if repaired else _("Not everything could be repaired.")
        self.changed.emit()
        if code == "cancelled":              # no password given: nothing to tell
            pass
        elif code:
            self.failed.emit(drive_problem(code, text))
        elif what in ("open", "unlock"):
            self.done.emit(what, "")
            if not text:                     # unlocked, but nothing in it that can be opened
                self.refresh()
                return
            subprocess.Popen(["nemo", text], start_new_session=True,
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        else:
            self.done.emit(what, {"eject": _("You can take the drive out."),
                                  "lock": _("The drive is locked. It opens only with its password."),
                                  "rename": _("The name is changed."),
                                  "write": _("The image is written and compared. You can eject the drive."),
                                  "format": _("The drive is formatted and ready to use.")}.get(what, text))
        self.refresh()

    @Slot(str, str)
    def openVolume(self, drive_id, volume):
        self._start("open", drive_id, lambda: self._disks.mount(volume))

    @Slot(str)
    def eject(self, drive_id):
        self._start("eject", drive_id, lambda: self._disks.eject(drive_id))

    @Slot(str, str, str)
    def rename(self, drive_id, volume, name):
        self._start("rename", drive_id, lambda: self._disks.rename(drive_id, volume, name))

    @Slot(str)
    def check(self, drive_id):
        self._start("check", drive_id, lambda: self._disks.check(drive_id))

    @Slot(str, str)
    def repair(self, drive_id, volume):
        self._start("repair", drive_id, lambda: (volume, self._disks.repair(drive_id, volume)))

    @Slot(str, str, str)
    def unlock(self, drive_id, volume, passphrase):
        self._start("unlock", drive_id, lambda: self._disks.unlock(drive_id, volume, passphrase))

    @Slot(str, str)
    def lock(self, drive_id, volume):
        self._start("lock", drive_id, lambda: self._disks.lock(drive_id, volume))

    @Slot(str, str, str)
    def format(self, drive_id, fstype, name):
        self._start("format", drive_id, lambda: self._disks.format_drive(drive_id, fstype, name))

    @Slot(str, str, str)
    def formatEncrypted(self, drive_id, name, passphrase):
        self._start("format", drive_id, lambda: self._disks.format_drive(drive_id, "ext4", name, passphrase))

    # -- an image ---------------------------------------------------------------
    @Slot(str)
    def chooseImage(self, drive_id):
        if self._busy:
            return
        self._window_of = drive_id
        downloads = GLib.get_user_special_dir(GLib.UserDirectory.DIRECTORY_DOWNLOAD)
        self._window.open(_("Choose an image"), _("Open"), None, downloads if downloads and os.path.isdir(downloads) else None)

    def _chosen(self, path):
        """Looks whether it is one that fits, before anything is asked."""
        drive_id = self._window_of
        self._image = None
        self._stop.clear()

        def job():
            drive = self._disks.find(drive_id)
            image = Image(path)
            if image.on_drive(drive):
                raise DriveError("ondrive")
            return image.prepare(drive["size"], lambda part: self._tell("read", part), self._stop.is_set)
        self._start("read", drive_id, job)

    @Slot(str)
    def writeImage(self, drive_id):
        image = self._image
        if image and self._image_of == drive_id:
            self._stop.clear()
            self._start("write", drive_id, lambda: self._disks.write_image(drive_id, image, self._tell, self._stop.is_set))

    @Slot()
    def forgetImage(self):
        if not self._busy:
            self._image = None
            self.changed.emit()

    @Slot()
    def stop(self):
        self._stop.set()

    def _tell(self, step, part):
        """From the thread; only when there is something new to see."""
        if self._told != (step, int(part * 100)):
            self._told = (step, int(part * 100))
            self._far.emit(step, part)

    _told = None

    def _on_far(self, step, part):
        if self._busy:
            self._progress = {"step": step, "part": part}
            self.progressed.emit()

    def _shown_image(self):
        return {"id": self._image_of, "name": self._image.name, "size": size_text(self._image.size)} if self._image else {}

    @Slot(str, result=int)
    def longestName(self, fstype):
        return NAMES[fstype][0] if fstype in NAMES else 11

    @Slot()
    def openSettings(self):
        """What happens when a drive is plugged in: Settings → Default apps."""
        subprocess.Popen([sys.executable, str(SETTINGS), "--defaults", "--plugged"], start_new_session=True,
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    disks = Property("QVariantList", lambda self: self._list, notify=changed)
    formats = Property("QVariantList", lambda self: self._formats, notify=changed)
    image = Property("QVariantMap", _shown_image, notify=changed)
    progress = Property("QVariantMap", lambda self: self._progress, notify=progressed)
    canEncrypt = Property(bool, lambda self: self._encrypts and "ext4" in self._formats, notify=changed)
    shortest = Property(int, lambda self: SHORTEST, constant=True)      # password of a new encrypted drive
    ready = Property(bool, lambda self: self._ready, notify=changed)
    checked = Property("QVariantMap", lambda self: self._checked, notify=changed)
    busy = Property("QVariantMap", lambda self: self._busy, notify=changed)


def main():
    app = make_app("Drives", "lychee-drives", HERE / "drives.svg")
    drives = Drives()
    drives.refresh()
    engine = load_window(app, HERE / "qml" / "Main.qml", {"theme": Theme(), "computer": Computer(), "drives": drives})
    return run_app(app, engine)


if __name__ == "__main__":
    sys.exit(main())

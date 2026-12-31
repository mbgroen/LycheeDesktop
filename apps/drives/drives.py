#!/usr/bin/env python3
"""Drives: every disk, USB drive, stick and memory card of this computer with what is on
it; opening, ejecting, naming, checking and formatting those, writing an image to them and changing their partitions, that the system does not use itself.
Part of Lychee Desktop.

It shows what lsblk and UDisks tell, and UDisks does the work as the person who is logged
in, without root. Only connecting an ejected drive again needs a root helper (lychee-usb). apps/common/udisks.py decides which drives may be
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

import ejected   # noqa: E402
from disks import drive_problem, kind_name, model_name, parts_of, read_devices, size_text   # noqa: E402
from filewindow import FileWindow   # noqa: E402
from images import Image   # noqa: E402
from lychee_app import HELPERS, Computer, Theme, _, load_window, make_app, run_app   # noqa: E402
from udisks import NAMES, RESIZES, SHORTEST, SMALLEST, DriveError, UDisks, can_rename   # noqa: E402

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


def layout_shown(drive, parts):
    """How the drive is divided, from its beginning to its end: its partitions and its empty space."""
    layout = drive["layout"]
    pieces = [{**f, "key": "", "path": ""} for f in layout["free"]] + layout["parts"]
    shown = []
    for piece in sorted(pieces, key=lambda p: p["offset"]):
        on_it = [v for v in drive["volumes"] if piece["path"] and piece["path"] in (v["path"], v["inside"])]
        paths = [v["path"] for v in on_it]
        part = next((p for p in parts if p["path"] in paths), None)
        free = not piece["path"]
        shown.append({
            "key": piece["key"], "free": free, "offset": float(piece["offset"]), "bytes": float(piece["size"]),
            "name": _("Empty space") if free else part["name"] if part else _("Not formatted"),
            "size": size_text(piece["size"]), "share": piece["size"] / max(1, drive["size"]),
            "fstype": "" if not on_it else "crypto_LUKS" if len(on_it) > 1 or on_it[0]["locked"] else on_it[0]["fstype"],
            "part": part["path"] if part else "",        # its line in the list of the drive
            "canAdd": free and piece["size"] >= SMALLEST and not layout["full"],
            "canResize": len(on_it) == 1 and on_it[0]["fstype"] in RESIZES})
    # The crumbs between partitions say nothing
    shown = [p for p in shown if not p["free"] or p["bytes"] >= SMALLEST]
    return {"why": layout["why"], "full": layout["full"], "pieces": shown}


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
        "layout": layout_shown(drive, parts) if drive else {"why": "", "full": False, "pieces": []},
        "health": health_text(told), "failing": bool(told and told["bad"]),
    }


def ejected_shown(entry, taken):
    """An ejected drive for the window, in the same form. taken: the devices that are there."""
    kind = kind_name("usb")
    title, size = entry["name"] or entry["model"] or kind, size_text(entry["size"])
    # It keeps its device, so it stays the chosen one, also when it comes back
    device = entry["device"] if entry["device"] not in taken else entry["port"]
    return {"device": device, "id": "", "port": entry["port"], "ejected": True, "kind": "usb",
            "title": title, "model": entry["model"] or kind, "size": size, "full": title, "free": "", "fraction": -1,
            "note": size + "  ·  " + _("Ejected"), "system": False, "internal": False, "readOnly": False, "parts": [],
            "layout": {"why": "", "full": False, "pieces": []}, "health": "", "failing": False}


def connect_again(port):
    """Turns its USB port off and on, with the root helper."""
    try:
        done = subprocess.run(["sudo", "-n", str(HELPERS / "lychee-usb"), "again", port],
                              capture_output=True, text=True, timeout=60)
    except (OSError, subprocess.TimeoutExpired) as e:
        raise DriveError("other", str(e)) from None
    if done.returncode == 3:
        raise DriveError("gone")
    if done.returncode:
        raise DriveError("denied")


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
                                             # "read" or "write" (an image), "again" (an ejected drive: the id is its port), "look", "add", "remove", "resize" (partitions)
                                             # or "format"}
        self._checked = {}                   # what the last check found: {"id": drive, "parts": see check() of udisks.py}
        self._image, self._image_of = None, ""     # the chosen image, and for which drive
        self._progress = {}                  # {"step": "read", "write" or "compare", "part": 0 to 1}
        self._limits = {}                    # how small and big the partition that was looked at can be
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
        drives, health, gone = [], {}, []
        if self._disks:
            try:
                objects = self._disks.objects()
                drives, health = self._disks.drives(objects), self._disks.health(objects)
                gone = ejected.ejected(drives)
            except DriveError:
                pass
        devices = {d["path"]: d for d in read_devices()}
        listed = [disk_shown(devices.pop(d["device"], None), d, health.get(d["device"])) for d in drives]
        mine = [d for d in listed if not d["internal"]]
        fixed = [d for d in listed if d["internal"]]
        fixed += [disk_shown(d, None, health.get(path)) for path, d in devices.items()]
        fixed.sort(key=lambda d: not d["system"])
        taken = {d["device"] for d in mine + fixed}
        mine += [ejected_shown(entry, taken) for entry in gone]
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
        if what == "look":
            self._limits = {} if code else text
            text = ""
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
                                  "again": _("The drive is connected again."),
                                  "lock": _("The drive is locked. It opens only with its password."),
                                  "rename": _("The name is changed."),
                                  "add": _("The partition is ready to use."),
                                  "remove": _("The partition is removed."),
                                  "resize": _("The size is changed."),
                                  "write": _("The image is written and compared. You can eject the drive."),
                                  "format": _("The drive is formatted and ready to use.")}.get(what, text))
        self.refresh()

    @Slot(str, str)
    def openVolume(self, drive_id, volume):
        self._start("open", drive_id, lambda: self._disks.mount(volume))

    @Slot(str)
    def eject(self, drive_id):
        self._start("eject", drive_id, lambda: self._disks.eject(drive_id))

    @Slot(str)
    def connectAgain(self, port):
        def job():
            entry = next((e for e in ejected.ejected(self._disks.drives()) if e["port"] == port), None)
            if entry is None:
                raise DriveError("changed")
            try:
                connect_again(port)
                if not self._disks.came_back(entry):
                    raise DriveError("gone")
            except DriveError as e:
                if e.code == "gone":         # probably taken out: do not keep offering it
                    ejected.forget(port)
                raise
            ejected.forget(port)
        self._start("again", port, job)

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

    # -- partitions ------------------------------------------------------------
    @Slot(str, str)
    def lookPartition(self, drive_id, key):
        """How small and how big can it be? The answer is in `limits`."""
        self._limits = {}
        self._start("look", drive_id, lambda: {"key": key, **{k: float(v) for k, v in self._disks.limits(drive_id, key).items()}})

    @Slot(str, float, float, str, str)
    def addPartition(self, drive_id, offset, size, fstype, name):
        self._start("add", drive_id, lambda: self._disks.add_partition(drive_id, int(offset), int(size), fstype, name) and "")

    @Slot(str, str)
    def removePartition(self, drive_id, key):
        self._start("remove", drive_id, lambda: self._disks.remove_partition(drive_id, key))

    @Slot(str, str, float)
    def resizePartition(self, drive_id, key, size):
        self._start("resize", drive_id, lambda: self._disks.resize_partition(drive_id, key, int(size)))

    @Slot(float, result=str)
    def sizeText(self, size):
        return size_text(size)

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
    limits = Property("QVariantMap", lambda self: self._limits, notify=changed)
    smallest = Property(float, lambda self: float(SMALLEST), constant=True)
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

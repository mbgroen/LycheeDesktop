#!/usr/bin/env python3
"""Backup: a copy of your home folder on another drive and back, and a copy of the whole
system on another disk that the computer can start from. Part of Lychee Desktop.

    backup.py            the page My files
    backup.py --system   the page The whole computer

It shows what lsblk and UDisks tell; the work is done by the root helpers lychee-backup
and lychee-copy (in session/), which check everything themselves.
"""

import json
import sys
import threading
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))

from gi.repository import GLib   # noqa: E402
from PySide6.QtCore import QDate, QLocale, QObject, QProcess, QTime, QTimer, Property, Signal, Slot   # noqa: E402

from disks import INTERNAL, drive_problem, disk_title, family, kind_name, model_name, parts_of, read_devices, run, size_text   # noqa: E402
from lychee_app import HELPERS, Computer, Theme, _, helper_problem, load_window, make_app, run_app   # noqa: E402
from udisks import DriveError, UDisks, belongs_to_system, formatting_flag   # noqa: E402

SAVED = Path.home() / ".config" / "lychee" / "backup.json"
COPY = HERE.parents[1] / "session" / "lychee-copy"       # only to ask what can be copied
PAGES = ("home", "system")
FILE_SYSTEMS = ("ext4", "ext3", "ext2", "btrfs", "xfs", "f2fs", "vfat", "exfat", "ntfs", "ntfs3")


def time_text(value):
    """A time as lychee-backup writes it, in words; "" when there is none."""
    try:
        t = datetime.fromisoformat(value).astimezone()
    except (TypeError, ValueError):
        return ""
    loc = QLocale()
    return loc.toString(QDate(t.year, t.month, t.day), QLocale.LongFormat) + ", " + loc.toString(QTime(t.hour, t.minute), QLocale.ShortFormat)


def can_copy():
    """What lychee-copy says about this system: {"problem": "", "need": bytes}."""
    try:
        return json.loads(run(sys.executable, "-B", str(COPY), "check", timeout=60))
    except ValueError:
        return {"problem": "layout", "need": 0}


class Tasks(QObject):
    """One thing at a time: both pages wait for it."""
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)

    def __init__(self):
        super().__init__()
        self.busy, self.progress = "", 0

    def start(self, what):
        if self.busy:
            return False
        self.busy, self.progress = what, 0
        self.changed.emit()
        return True

    def end(self):
        self.busy, self.progress = "", 0
        self.changed.emit()

    def read(self, proc, other):
        """Reads what a helper prints: "progress 42" is for the bar, other(line) gets the rest."""
        rest = [b""]

        def lines():
            *whole, rest[0] = (rest[0] + bytes(proc.readAllStandardOutput())).split(b"\n")
            for line in whole:
                word, _space, value = line.decode(errors="replace").partition(" ")
                if word == "progress" and value.isdigit():
                    self.progress = int(value)
                else:
                    other(line.decode(errors="replace"))
            self.changed.emit()
        proc.readyReadStandardOutput.connect(lines)
        return lines

    what = Property(str, lambda self: self.busy, notify=changed)
    percent = Property(int, lambda self: self.progress, notify=changed)


class Disks(QObject):
    """The disks that are connected, kept up to date."""
    changed = Signal()
    _signal = Signal()
    _ejected = Signal(str)                   # "" when it worked, else the problem

    def __init__(self, tasks):
        super().__init__()
        self.tasks = tasks
        self.devices = []
        self._udisks = None
        self._timer = QTimer(self, interval=400, singleShot=True)
        self._timer.timeout.connect(self.refresh)
        self._signal.connect(self._timer.start)
        self._ejected.connect(self._on_ejected)
        try:
            self._udisks = UDisks()
            self._udisks.watch(self._signal.emit)
        except GLib.Error:
            pass                             # no UDisks: only no news and no Eject

    @Slot()
    def refresh(self):
        self.devices = read_devices()
        self.changed.emit()

    def eject(self, device):
        if not self._udisks or not self.tasks.start("eject"):
            return

        def work():
            try:
                drive = next((d for d in self._udisks.drives() if d["device"] == device), None)
                if not drive:
                    raise DriveError("changed")
                self._udisks.eject(drive["id"])
                self._ejected.emit("")
            except DriveError as e:
                self._ejected.emit(drive_problem(e.code, e.text))
            except Exception as e:           # never leave the window waiting
                self._ejected.emit(drive_problem("other", str(e)))
        threading.Thread(target=work, daemon=True).start()

    def _on_ejected(self, problem):
        self.tasks.end()
        if problem:
            self.tasks.failed.emit(problem)
        else:
            self.tasks.done.emit(_("You can take the drive out."))
        self.refresh()


class HomeFolder(QObject):
    """Your home folder to another drive, and back (session/lychee-backup)."""
    changed = Signal()

    def __init__(self, tasks, disks):
        super().__init__()
        self._tasks, self._disks = tasks, disks
        self._drives = []
        self._info = {}                      # what the helper told about the chosen drive
        self._asked = ""                     # the drive it was asked about
        try:
            self._saved = json.loads(SAVED.read_text())
        except (OSError, ValueError):
            self._saved = {}
        disks.changed.connect(self._read)

    def _save(self, **values):
        self._saved.update(values)
        SAVED.parent.mkdir(parents=True, exist_ok=True)
        SAVED.write_text(json.dumps(self._saved, indent=2))

    def _read(self):
        # A disk in /etc/fstab belongs to the system, as for lychee-backup and lychee-copy
        fstab = set(run("findmnt", "--fstab", "--evaluate", "-nr", "-o", "SOURCE").split())
        self._drives = [
            {"value": p.get("uuid") or p["path"], "path": p["path"], "disk": dev["path"],
             "internal": dev["kind"] in INTERNAL,
             "title": p.get("label") or model_name(dev) or p.get("name"),
             "kind": dev["kind"],
             "note": "  ·  ".join([kind_name(dev["kind"]), size_text(p.get("size"))] + ([_("built in")] if dev["kind"] in INTERNAL else [])),
             "label": f"{p.get('label') or model_name(dev) or p.get('name')} ("
                      + (_("%s, built in") % size_text(p.get('size')) if dev["kind"] in INTERNAL else size_text(p.get('size'))) + ")"}
            for dev in self._disks.devices
            if dev["kind"] in ("usb", "sd", *INTERNAL) and not dev["system"] and not belongs_to_system(dev)
            and not any(d.get("path") in fstab for d in family(dev))
            for p in parts_of(dev) if p.get("fstype") in FILE_SYSTEMS]
        # The helper is asked about a drive once: asking opens it for a moment, which counts
        # as a change too, so asking each time would never stop
        drive = self._chosen()
        if not drive:
            self._info, self._asked = {}, ""
        self.changed.emit()
        if drive and self._asked != drive["value"]:
            self._ask()

    def _chosen(self):
        """The chosen drive, if it is connected now."""
        return next((d for d in self._drives if d["value"] == self._saved.get("drive")), None)

    def _helper(self, what, finished):
        """Runs lychee-backup for the chosen drive; finished(ok, output, error)."""
        drive = self._chosen()
        if not drive or not self._tasks.start(what):
            return
        proc, out = QProcess(self), []
        lines = self._tasks.read(proc, out.append)

        def end(code, _status):
            lines()
            err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
            proc.deleteLater()
            self._tasks.end()
            finished(code == 0, "\n".join(out), helper_problem(err) or _("no permission"))
            self.changed.emit()
        proc.finished.connect(end)
        proc.start("sudo", ["-n", str(HELPERS / "lychee-backup"), what, drive["path"]])

    def _ask(self):
        """Free space on the chosen drive and the last backup on it."""
        def finished(ok, out, _err):
            try:
                self._info = json.loads(out) if ok else {}
            except ValueError:
                self._info = {}
            if self._info.get("last"):
                self._save(last=self._info["last"])
        if not self._tasks.busy:
            self._asked = self._chosen()["value"]
            self._helper("drive", finished)

    @Slot(str)
    def choose(self, value):
        drive = next((d for d in self._drives if d["value"] == value), None)
        if drive:
            self._save(drive=value, label=drive["label"])
            self._info = {}
            self.changed.emit()
            self._ask()

    @Slot()
    def backUp(self):
        drive_is_internal = bool((self._chosen() or {}).get("internal"))
        def finished(ok, _out, err):
            if ok:
                self._save(last=datetime.now().astimezone().isoformat(timespec="seconds"))
                self._tasks.done.emit(_("Your files are backed up.") if drive_is_internal
                                      else _("Your files are backed up. Eject the drive before you take it out."))
            else:
                self._tasks.failed.emit(_("The backup did not work: %s") % err)
            self._asked = ""                 # its free space has changed
            self._disks.refresh()
        self._helper("backup", finished)

    @Slot()
    def restore(self):
        drive_is_internal = bool((self._chosen() or {}).get("internal"))
        def finished(ok, _out, err):
            if ok:
                self._tasks.done.emit(_("Your files are back.") if drive_is_internal
                                      else _("Your files are back. Eject the drive before you take it out."))
            else:
                self._tasks.failed.emit(_("Restoring did not work: %s") % err)
            self._disks.refresh()
        self._helper("restore", finished)

    @Slot()
    def eject(self):
        if drive := self._chosen():
            self._disks.eject(drive["disk"])

    def _state(self):
        info = self._info
        return {
            "drive": self._saved.get("drive", ""),
            "label": self._saved.get("label", ""),
            "connected": self._chosen() is not None,
            "internal": bool((self._chosen() or {}).get("internal")),
            "last": time_text(self._saved.get("last")),
            "free": (_("%s free of %s") % (size_text(info["free"]), size_text(info["size"]))) if "free" in info else "",
            "fraction": 1 - info["free"] / info["size"] if info.get("size") and "free" in info else -1,
            "hasBackup": bool(info.get("last")),
        }

    drives = Property("QVariantList", lambda self: self._drives, notify=changed)
    state = Property("QVariantMap", _state, notify=changed)


class WholeSystem(QObject):
    """The system on another disk (session/lychee-copy). That erases a disk, so it has no sudo
    rule without a password: sudo checks yours first, and it is not kept."""
    changed = Signal()
    _checked = Signal("QVariantMap")

    def __init__(self, tasks, disks, computer):
        super().__init__()
        self._tasks, self._disks = tasks, disks
        self._pi = computer["kind"] == "pi"
        # The kinds lychee-copy accepts: a PC also has disks built in
        self._kinds = ("usb", "nvme", "sd") if self._pi else ("usb", "nvme", "sd", "ssd", "hdd", "disk")
        self._system = {"loading": True, "problem": "", "need": ""}
        self._need = 0
        self._targets = []
        self._stage = ""
        self._ready = ""                     # the kind of the disk that holds the copy now
        self._copier = None                  # lychee-copy, while it runs
        disks.changed.connect(self._read)
        self._checked.connect(self._got)
        threading.Thread(target=lambda: self._checked.emit(can_copy()), daemon=True).start()

    def _got(self, answer):
        self._need = int(answer.get("need") or 0)
        self._system = {"loading": False, "problem": self._why_not(answer.get("problem")),
                        "need": size_text(self._need) if self._need else ""}
        self._read()

    @staticmethod
    def _why_not(problem):
        """Why this system cannot be copied."""
        return problem and {
            "overlay": helper_problem("overlay"),
            "bios": _("This computer starts with an old BIOS or in its legacy mode. Only a computer that starts with UEFI can be copied."),
            "encrypted": _("The disk of this system is encrypted. Such a system cannot be copied yet."),
            "lvm": _("The disk of this system is divided with LVM. Such a system cannot be copied yet."),
            "divided": _("Part of this system, such as the home folders, is on a partition of its own. Such a system cannot be copied yet."),
            "others": _("The disk of this system also has other partitions, perhaps of another system such as Windows. Only a system that has its disk to itself can be copied."),
        }.get(problem, _("This system is set up in a way that cannot be copied."))

    @staticmethod
    def _part_text(part):
        size = size_text(part.get("size"))
        return f"{part.get('label')} ({size})" if part.get("label") else f"{part.get('fstype') or '?'} ({size})"

    def _read(self):
        self._targets = [
            {"value": f"{dev['path']} {dev.get('disk-seq')}", "kind": dev["kind"],
             "title": model_name(dev) or kind_name(dev["kind"]), "full": disk_title(dev),
             "note": "  ·  ".join([kind_name(dev["kind"]), size_text(dev.get("size"))]
                                  + ([_("built in")] if dev["kind"] in INTERNAL else [])),
             "size": size_text(dev.get("size")),
             "holds": ", ".join(map(self._part_text, parts_of(dev))),
             "small": int(dev.get("size") or 0) < self._need}
            for dev in self._disks.devices
            if dev["kind"] in self._kinds and dev.get("size") and not dev["system"] and not dev.get("ro") and not belongs_to_system(dev)]
        self.changed.emit()

    @Slot(str, bool, str)
    def copy(self, target, second, secret):
        disk = next((t for t in self._targets if t["value"] == target and not t["small"]), None)
        if not disk or self._system["problem"] or not self._tasks.start("copy"):
            return
        self._stage = self._ready = ""
        self.changed.emit()
        proc = QProcess(self)

        def checked(code, _status):
            proc.deleteLater()
            if code == 0:
                self._start(disk, second, secret)
            else:
                self._tasks.end()
                self._tasks.failed.emit(_("The password is not right."))
        proc.finished.connect(checked)
        proc.started.connect(lambda: (proc.write((secret + "\n").encode()), proc.closeWriteChannel()))
        proc.start("sudo", ["-k", "-S", "-p", "", "-v"])

    def _start(self, disk, second, secret):
        proc = self._copier = QProcess(self)
        # The watcher of plugged in drives leaves the new partitions alone
        flag = formatting_flag()

        def line(text):
            word, _space, value = text.partition(" ")
            if word == "stage":
                self._stage = value
                self.changed.emit()

        def keep_flag():
            try:
                flag.touch()
            except OSError:
                pass

        def end(code, _status):
            err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
            proc.deleteLater()
            self._copier = None
            erased = self._stage not in ("", "prepare")
            self._stage = ""
            self._ready = disk["kind"] if code == 0 else ""
            flag.unlink(missing_ok=True)
            self._tasks.end()
            if code == 0:
                self._tasks.done.emit(_("The copy is ready."))
            else:
                text = self._copy_problem(err.splitlines()[-1] if err else "")
                self._tasks.failed.emit(text + (" " + _("The other disk cannot be used to start from now.") if erased else ""))
            self._disks.refresh()
        self._tasks.read(proc, line)
        proc.readyReadStandardOutput.connect(keep_flag)
        proc.finished.connect(end)
        # Your password first (sudo reads that one line). Then stdin stays open: closing it
        # stops the copy, also when this app goes away.
        proc.started.connect(lambda: proc.write((secret + "\n").encode()))
        keep_flag()
        proc.start("sudo", ["-k", "-S", "-p", "", "--", str(HELPERS / "lychee-copy"), *disk["value"].split(" "),
                            *(["second"] if second else [])])

    def _copy_problem(self, err):
        if err in ("overlay", "bios", "encrypted", "lvm", "divided", "others", "layout"):
            return self._why_not(err)
        return {
            "stopped": _("The copy is stopped."),
            "changed": _("This disk was taken out or changed. Choose it again."),
            "in use": _("The system uses this disk, so it cannot be erased."),
            "busy": _("A file or folder on this disk is still open."),
            "small": _("This disk is too small for your system."),
            "full": _("This disk is too small for your system."),
        }.get(err) or _("The copy did not work: %s") % (err or _("no permission"))

    @Slot()
    def stop(self):
        if self._copier:
            self._copier.closeWriteChannel()

    system = Property("QVariantMap", lambda self: self._system, notify=changed)
    targets = Property("QVariantList", lambda self: self._targets, notify=changed)
    stage = Property(str, lambda self: self._stage, notify=changed)
    ready = Property(str, lambda self: self._ready, notify=changed)


def main():
    app = make_app("Backup", "lychee-backup", HERE / "backup.svg")
    start = next((a[2:] for a in sys.argv[1:] if a.startswith("--") and a[2:] in PAGES), "home")
    computer, tasks = Computer(), Tasks()
    disks = Disks(tasks)
    home, system = HomeFolder(tasks, disks), WholeSystem(tasks, disks, computer.has)
    disks.refresh()
    engine = load_window(app, HERE / "qml" / "Main.qml", {
        "theme": Theme(), "computer": computer, "tasks": tasks, "disks": disks, "home": home, "system": system, "startPage": start,
    })
    return run_app(app, engine)


if __name__ == "__main__":
    sys.exit(main())

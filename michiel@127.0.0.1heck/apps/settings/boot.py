"""The pages Startup and Backup of Settings, and the Pi's own drives on the page
Drives: what the Pi starts from, the bootloader (EEPROM) and its updates, speed
profiles and extras (config.txt), the disks, a backup of your home folder to a
USB drive, and a copy of the whole system on another disk. Reading needs no root;
changes go through the root helpers lychee-backup and, on a Raspberry Pi, lychee-boot,
lychee-bootconfig and lychee-copy (in session/), which check every value.

For a test without installing, LYCHEE_BOOT_HELPER can hold the command to
run the helper with, for example
    "sudo -n env LYCHEE_BACKUP_TEST=1 LYCHEE_BACKUP_TEST_HOME=/tmp/home /path/session/lychee-backup"
and LYCHEE_BOOT_FAKE can point to a file with a pretend bootloader config.
"""

import json
import os
import re
import shlex
import subprocess
import sys
import threading
from datetime import datetime
from pathlib import Path

from PySide6.QtCore import QDate, QLocale, QObject, QTime, QProcess, Property, Signal, Slot

from hardware import computer
from lychee_app import HELPERS, _, forgets_changes, helper_problem, run_helper
from udisks import belongs_to_system, formatting_flag

CONFIG = Path.home() / ".config" / "lychee"
BOOTCONFIG = Path(__file__).resolve().parents[2] / "session" / "lychee-bootconfig"   # only to read
PENDING_FLAG = Path("/run/rpi-eeprom-update-pending")
WRITTEN_ORDER = Path("/run/lychee-boot-order")   # see session/lychee-boot

# The digits of BOOT_ORDER, read from right to left.
BOOT_MODES = {"1": "sd", "2": "network", "4": "usb", "5": "usb", "6": "nvme", "7": "network"}
# What /proc/device-tree/chosen/bootloader/boot-mode says the Pi started from.
STARTED_FROM = {1: "sd", 2: "network", 4: "usb", 5: "usb", 6: "nvme", 7: "network"}


def run(*args, timeout=10):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=timeout).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def kind_name(kind):
    return {"sd": _("SD card"), "usb": _("USB drive"), "nvme": _("NVMe SSD"),
            "network": _("Network"),
            "ssd": _("SSD"), "hdd": _("Hard disk"), "disk": _("Disk"), "live": _("USB stick or DVD")}.get(kind, kind)


def parse_order(value):
    """0xf146 → ["nvme", "usb", "sd"]: the order the bootloader tries."""
    order = []
    for digit in reversed(value.lower().removeprefix("0x")):
        kind = BOOT_MODES.get(digit)
        if kind and kind not in order:
            order.append(kind)
    return order


def boot_order_of(config):
    m = re.search(r"^BOOT_ORDER=(\S+)", config, re.M)
    return m.group(1).lower() if m else ""


def size_text(n):
    return QLocale().formattedDataSize(int(n or 0), 1, QLocale.DataSizeTraditionalFormat)


def date_text(timestamp):
    if not timestamp:
        return ""
    d = datetime.fromtimestamp(int(timestamp))
    return QLocale().toString(QDate(d.year, d.month, d.day), QLocale.LongFormat)


def disk_kind(dev):
    name, tran = dev.get("name", ""), dev.get("tran") or ""
    if name.startswith("mmcblk") or tran == "mmc":
        return "sd"
    if name.startswith("nvme") or tran == "nvme":
        return "nvme"
    if tran == "usb":
        return "usb"
    if name.startswith("loop"):
        return "loop"
    if name.startswith("vd") or tran == "virtio":        # of a virtual machine, that cannot tell more
        return "disk"
    if tran in ("sata", "ata", "sas", "scsi") or name.startswith("sd"):
        return "hdd" if str(dev.get("rota")) in ("1", "True", "true") else "ssd"
    return "other"


def family(dev):
    """A disk or a partition with everything on it: an encrypted disk has its system one deeper."""
    return [dev] + [d for child in dev.get("children") or [] for d in family(child)]


class Boot(QObject):
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)
    _loaded = Signal("QVariantMap")      # from the thread that reads the bootloader

    def __init__(self):
        super().__init__()
        self._state = {}
        self._firmware = {"loading": True}
        self._disks = []
        self._drives = []
        self._targets = []
        self._busy = ""
        self._progress = 0
        self._backup = self._read_backup()
        self._drive_info = {}
        self._asked = ""                 # the backup drive the helper was asked about
        self._config = {}
        self._copy = {"stage": "", "result": ""}
        self._copier = None              # lychee-copy, while it runs
        self._loaded.connect(self._got_firmware)
        self.readConfig()
        self.refresh()

    # -- reading -----------------------------------------------------------------
    @Slot()
    def refresh(self):
        self._read_disks()
        self.readConfig()
        self.changed.emit()
        threading.Thread(target=self._read_firmware, daemon=True).start()
        self.checkDrive()

    @Slot()
    def refreshDrives(self):
        """Only the drives: quick, for when one is plugged in or taken out. The helper
        is asked about the backup drive once: asking opens the drive for a moment,
        which counts as a change too, so asking each time would never stop."""
        self._read_disks()
        if not self._chosen():
            self._drive_info, self._asked = {}, ""
        self.changed.emit()
        if self._chosen() and self._asked != self._chosen()["value"]:
            self.checkDrive()

    def _read_firmware(self):
        """Slow (a second or two), so in a thread."""
        if not computer()["bootloader"]:
            self._loaded.emit({})
            return
        fake = os.environ.get("LYCHEE_BOOT_FAKE")
        if fake:
            try:
                config = Path(fake).read_text()
            except OSError:
                config = ""
        else:
            config = run("rpi-eeprom-config")
        status = run("rpi-eeprom-update")
        info = {"order": boot_order_of(config)}
        m = re.search(r"CURRENT:.*\((\d+)\)", status)
        info["current"] = m.group(1) if m else ""
        m = re.search(r"LATEST:.*\((\d+)\)", status)
        info["latest"] = m.group(1) if m else ""
        info["available"] = "BOOTLOADER: update available" in status
        bootfs = (run("rpi-eeprom-update", "-b").strip() or "/boot/firmware")
        image = Path(bootfs) / "pieeprom.upd"
        try:
            flag = PENDING_FLAG.read_text()
        except OSError:
            flag = ""
        # A Pi 5 writes the bootloader at once ("immediate"); others leave
        # pieeprom.upd to be installed at the next restart.
        waiting = bool(flag) and image.is_file()
        written = flag.startswith("immediate") and not waiting
        info["pending"] = waiting or written
        info["written"] = written
        if waiting:
            info["pendingOrder"] = boot_order_of(run("rpi-eeprom-config", str(image)))
        else:
            try:
                info["pendingOrder"] = WRITTEN_ORDER.read_text().strip().lower() if written else ""
            except OSError:
                info["pendingOrder"] = ""
        self._loaded.emit(info)

    def _got_firmware(self, info):
        order = info.get("order", "")
        pending = info.get("pendingOrder", "")
        self._firmware = {
            "loading": False,
            "order": order,
            "orderList": [kind_name(k) for k in parse_order(order)],
            "choice": self._choice(order),
            "pending": info.get("pending", False),
            "written": info.get("written", False),
            "pendingOrder": pending if pending != order else "",
            "pendingList": [kind_name(k) for k in parse_order(pending)] if pending != order else [],
            "pendingChoice": self._choice(pending) if pending and pending != order else "",
            "current": date_text(info.get("current")),
            "latest": date_text(info.get("latest")),
            "available": info.get("available", False),
        }
        self.changed.emit()

    @staticmethod
    def _choice(order):
        kinds = parse_order(order)
        if not kinds:
            return ""
        return "sd" if kinds[0] == "sd" else ("usb" if kinds[0] in ("usb", "nvme") else "other")

    def _started_from(self):
        try:
            mode = int.from_bytes(Path("/proc/device-tree/chosen/bootloader/boot-mode").read_bytes()[:4], "big")
        except (OSError, ValueError):
            mode = 0
        return STARTED_FROM.get(mode, "")

    def _read_disks(self):
        try:
            data = json.loads(run("lsblk", "-J", "-b", "-o",
                                  "NAME,PATH,PKNAME,TYPE,TRAN,FSTYPE,SIZE,FSUSED,FSAVAIL,LABEL,UUID,MOUNTPOINT,"
                                  "MOUNTPOINTS,MODEL,DISK-SEQ,RO,ROTA"))
            devices = data["blockdevices"]
        except (ValueError, KeyError):
            devices = []
        # Under an overlay (Settings → Performance) the real system is at /media/root-ro
        root = run("findmnt", "-no", "SOURCE", "/media/root-ro" if forgets_changes() else "/").strip()
        test = bool(os.environ.get("LYCHEE_BOOT_HELPER"))
        disks, drives, targets = [], [], []
        for dev in devices:
            if dev.get("type") != "disk" and not (test and dev.get("type") == "loop"):
                continue
            kind = disk_kind(dev)
            if kind == "other" or (kind == "loop" and not test):
                continue
            parts = dev.get("children") or ([dev] if dev.get("fstype") else [])
            system = any(p.get("path") == root for p in family(dev))
            rows = []
            for p in parts:
                used, free = p.get("fsused"), p.get("fsavail")
                rows.append({
                    "name": p.get("label") or p.get("name"),
                    "fstype": p.get("fstype") or "",
                    "size": size_text(p.get("size")),
                    "mount": "/" if any(d.get("path") == root for d in family(p)) else p.get("mountpoint") or "",
                    "usage": _("%s free of %s") % (size_text(free), size_text(p.get("size"))) if free is not None else "",
                    "fraction": (int(used) / max(1, int(used) + int(free))) if used is not None and free is not None else -1,
                    "system": any(d.get("path") == root for d in family(p)),
                })
            if kind != "loop":
                disks.append({
                    "kind": kind,
                    "device": dev.get("path"),
                    "title": kind_name(kind) + (" · " + dev["model"].strip() if dev.get("model") else ""),
                    "size": size_text(dev.get("size")),
                    "system": system,
                    "parts": rows,
                })
            # Where the whole system can be copied to (lychee-copy checks it again)
            if kind in ("usb", "nvme") and not system and not dev.get("ro") and not belongs_to_system(dev):
                names = [p.get("label") or p.get("name") for p in parts]
                targets.append({"value": f"{dev.get('path')} {dev.get('disk-seq')}",
                                "label": f"{(dev.get('model') or '').strip() or kind_name(kind)} ({size_text(dev.get('size'))})",
                                "holds": ", ".join(names)})
            if (kind in ("usb", "loop")) and not system:
                for p in parts:
                    if p.get("fstype") in ("ext4", "ext3", "ext2", "btrfs", "xfs", "f2fs",
                                           "vfat", "exfat", "ntfs", "ntfs3"):
                        label = p.get("label") or (dev.get("model") or "").strip() or p.get("name")
                        drives.append({"value": p.get("uuid") or p.get("path"), "path": p["path"], "disk": dev.get("path"),
                                       "label": f"{label} ({size_text(p.get('size'))})"})
        order = {"sd": 0, "nvme": 1, "usb": 2}
        disks.sort(key=lambda d: (not d["system"], order.get(d["kind"], 3)))
        self._disks, self._drives, self._targets = disks, drives, targets
        self._state = {"startedFrom": kind_name(self._started_from()),
                       "runsFrom": next((d["title"] for d in disks if d["system"]), "")
                       or (kind_name("live") if Path("/run/live/medium").is_dir() else "")}

    # -- the helper --------------------------------------------------------------
    def _command(self, args):
        prefix = os.environ.get("LYCHEE_BOOT_HELPER")
        if prefix:
            parts = shlex.split(prefix)
            return parts[0], parts[1:] + args
        helper = "lychee-boot" if args[0] in ("order", "firmware") else "lychee-backup"
        return "sudo", ["-n", str(HELPERS / helper), *args]

    def _helper(self, key, args, finished):
        """Runs lychee-boot or lychee-backup; reads "progress N" lines; finished(ok, output, error)."""
        if self._busy:
            return
        self._busy, self._progress = key, 0
        self.changed.emit()
        proc = QProcess(self)
        out = []

        def read():
            for line in bytes(proc.readAllStandardOutput()).decode(errors="replace").splitlines():
                parts = line.split()
                if len(parts) == 2 and parts[0] == "progress" and parts[1].isdigit():
                    self._progress = int(parts[1])
                    self.changed.emit()
                else:
                    out.append(line)

        def end(code, _status):
            read()
            err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
            proc.deleteLater()
            self._busy, self._progress = "", 0
            finished(code == 0, "\n".join(out), helper_problem(err) or _("no permission"))
            self.changed.emit()

        proc.readyReadStandardOutput.connect(read)
        proc.finished.connect(end)
        program, arguments = self._command(args)
        proc.start(program, arguments)

    def _simple(self, key, args, message):
        def finished(ok, _out, err):
            if ok:
                self.done.emit(message)
            else:
                self.failed.emit(_("That did not work: %s") % err)
            self.refresh()
        self._helper(key, args, finished)

    # -- boot order and bootloader -----------------------------------------------
    @Slot(str)
    def setOrder(self, choice):
        if choice not in ("sd", "usb"):
            return
        self._simple("order", ["order", choice],
                     _("The new order works from the next restart. The other drives stay a fallback."))

    @Slot()
    def installFirmware(self):
        self._simple("firmware", ["firmware", "update"],
                     _("The bootloader is updated at the next restart. Do not switch the computer off while it starts."))

    @Slot()
    def cancelFirmware(self):
        self._simple("firmware", ["firmware", "cancel"], _("Nothing changes at the next restart."))

    # -- backup ------------------------------------------------------------------
    def _read_backup(self):
        try:
            return json.loads((CONFIG / "backup.json").read_text())
        except (OSError, ValueError):
            return {}

    def _write_backup(self):
        CONFIG.mkdir(parents=True, exist_ok=True)
        (CONFIG / "backup.json").write_text(json.dumps(self._backup, indent=2))

    def _chosen(self):
        """The chosen drive, if it is connected now."""
        value = self._backup.get("drive", "")
        return next((d for d in self._drives if d["value"] == value), None)

    @Slot(str)
    def chooseDrive(self, value):
        drive = next((d for d in self._drives if d["value"] == value), None)
        if drive:
            self._backup["drive"], self._backup["label"] = value, drive["label"]
            self._write_backup()
            self._drive_info = {}
            self.changed.emit()
            self.checkDrive()

    @Slot()
    def checkDrive(self):
        """Asks the helper about the chosen drive: free space and the last backup on it."""
        drive = self._chosen()
        if not drive or self._busy:
            return
        self._asked = drive["value"]

        def finished(ok, out, _err):
            try:
                info = json.loads(out) if ok else {}
            except ValueError:
                info = {}
            self._drive_info = info
            if info.get("last"):
                self._backup["last"] = info["last"]
                self._write_backup()
        self._helper("drive", ["drive", drive["path"]], finished)

    @Slot()
    def backUp(self):
        drive = self._chosen()
        if not drive:
            return

        def finished(ok, _out, err):
            if ok:
                self._backup["last"] = datetime.now().astimezone().isoformat(timespec="seconds")
                self._write_backup()
                self.done.emit(_("Your home folder is backed up. Eject the drive before you take it out."))
            else:
                self.failed.emit(_("The backup did not work: %s") % err)
            self.refresh()
        self._helper("backup", ["backup", drive["path"]], finished)

    @Slot()
    def restore(self):
        drive = self._chosen()
        if not drive:
            return

        def finished(ok, _out, err):
            if ok:
                self.done.emit(_("Your files are back. Eject the drive before you take it out."))
            else:
                self.failed.emit(_("Restoring did not work: %s") % err)
            self.refresh()
        self._helper("restore", ["restore", drive["path"]], finished)

    def _backup_state(self):
        drive = self._chosen()
        last = self._backup.get("last", "")
        when = ""
        try:
            if last:
                t = datetime.fromisoformat(last).astimezone()
                loc = QLocale()
                when = (loc.toString(QDate(t.year, t.month, t.day), QLocale.LongFormat) + ", "
                        + loc.toString(QTime(t.hour, t.minute), QLocale.ShortFormat))
        except ValueError:
            pass
        info = self._drive_info
        return {
            "drive": self._backup.get("drive", ""),
            "label": self._backup.get("label", ""),
            "connected": drive is not None,
            "disk": drive["disk"] if drive else "",
            "last": when,
            "free": (_("%s free of %s") % (size_text(info["free"]), size_text(info["size"]))) if "free" in info else "",
            "hasBackup": bool(info.get("last")),
        }

    # -- the whole system to another disk ----------------------------------------
    # lychee-copy erases a disk, so it has no sudo rule without a password: sudo
    # checks yours first, and it is not kept.
    @Slot(str, str)
    def copySystem(self, target, secret):
        if self._busy or not any(t["value"] == target for t in self._targets):
            return
        self._busy, self._progress = "copy", 0
        self._copy = {"stage": "", "result": ""}
        self.changed.emit()
        proc = QProcess(self)

        def checked(code, _status):
            proc.deleteLater()
            if code == 0:
                self._start_copy(target, secret)
            else:
                self._busy = ""
                self.changed.emit()
                self.failed.emit(_("The password is not right."))
        proc.finished.connect(checked)
        proc.started.connect(lambda: (proc.write((secret + "\n").encode()), proc.closeWriteChannel()))
        proc.start("sudo", ["-k", "-S", "-p", "", "-v"])

    def _start_copy(self, target, secret):
        proc = self._copier = QProcess(self)
        rest = [b""]
        # The watcher of plugged in drives leaves the new partitions alone
        flag = formatting_flag()

        def read():
            *lines, rest[0] = (rest[0] + bytes(proc.readAllStandardOutput())).split(b"\n")
            for line in lines:
                word, _space, value = line.decode(errors="replace").partition(" ")
                if word == "progress" and value.isdigit():
                    self._progress = int(value)
                elif word == "stage":
                    self._copy = {"stage": value, "result": ""}
            try:
                flag.touch()
            except OSError:
                pass
            self.changed.emit()

        def end(code, _status):
            err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
            proc.deleteLater()
            self._copier = None
            self._busy, self._progress = "", 0
            erased = self._copy["stage"] not in ("", "prepare")
            self._copy = {"stage": "", "result": "done" if code == 0 else ""}
            flag.unlink(missing_ok=True)
            if code == 0:
                self.done.emit(_("The copy is ready."))
            else:
                text = self._copy_problem(err.splitlines()[-1] if err else "")
                self.failed.emit(text + (" " + _("The other disk cannot be used to start from now.") if erased else ""))
            self.refresh()
        proc.readyReadStandardOutput.connect(read)
        proc.finished.connect(end)
        # Your password first (sudo reads that one line). Then stdin stays open:
        # closing it stops the copy, also when Settings goes away.
        proc.started.connect(lambda: proc.write((secret + "\n").encode()))
        path, seq = target.split(" ")
        proc.start("sudo", ["-k", "-S", "-p", "", "--", str(HELPERS / "lychee-copy"), path, seq])

    @staticmethod
    def _copy_problem(err):
        return {
            "overlay": helper_problem("overlay"),
            "stopped": _("The copy is stopped."),
            "changed": _("This disk was taken out or changed. Choose it again."),
            "in use": _("The system uses this disk, so it cannot be erased."),
            "busy": _("A file or folder on this disk is still open."),
            "small": _("This disk is too small for your system."),
            "full": _("This disk is too small for your system."),
            "layout": _("This system is set up in a way that cannot be copied."),
        }.get(err) or _("The copy did not work: %s") % (err or _("no permission"))

    @Slot()
    def stopCopy(self):
        if self._copier:
            self._copier.closeWriteChannel()

    # -- config.txt and rotation -------------------------------------------------
    @Slot()
    def readConfig(self):
        """What the helper finds in config.txt and cmdline.txt; reading needs no root."""
        try:
            state = json.loads(run(sys.executable, "-B", str(BOOTCONFIG), "show")) if computer()["pi"] else {}
        except ValueError:
            state = {}
        if state:
            state["screens"] = self._connected()
            state["fan"] = any(self._first_line(p) == "pwmfan" for p in Path("/sys/class/hwmon").glob("hwmon*/name"))
        self._config = state
        self.changed.emit()

    @staticmethod
    def _first_line(path):
        try:
            return path.read_text().strip()
        except OSError:
            return ""

    @classmethod
    def _connected(cls):
        """The screens that are connected now, by their kernel name (HDMI-A-1)."""
        found = [p.parent.name.split("-", 1)[1] for p in sorted(Path("/sys/class/drm").glob("card*-*/status"))
                 if cls._first_line(p) == "connected"]
        return [n for n in found if n.startswith(("HDMI-A-", "DSI-", "DPI-", "DP-", "Composite-"))]

    @staticmethod
    def _extra_name(name):
        return {
            "wifi-off": _("Turn off built-in Wi-Fi"),
            "bluetooth-off": _("Turn off built-in Bluetooth"),
            "pcie-gen3": _("Faster SSD connection (PCIe Gen 3)"),
            "infrared": _("Infrared receiver"),
            "power-button": _("Power button on the GPIO pins"),
            "clock-ds3231": _("Clock module (DS3231)"),
            "sound-dac": _("Sound card"), "sound-dacplus": _("Sound card"), "sound-iqaudio": _("Sound card"),
            "i2c": "I²C",
        }.get(name, name)

    def _change_config(self, args):
        if self._busy:
            return
        self._busy = "config"
        self.changed.emit()

        def finished(ok, err):
            self._busy = ""
            if ok:
                self.done.emit(_("This works after a restart."))
            elif err.startswith("clash "):
                self.failed.emit(_("This needs the same pins as: %s. Turn that off first.")
                                 % self._extra_name(err.split(" ", 1)[1]))
            else:
                self.failed.emit(_("That did not work: %s") % err)
            self.readConfig()
        run_helper(self, ["lychee-bootconfig", *args], finished)

    @Slot(str)
    def setOverclock(self, profile):
        self._change_config(["overclock", profile])

    @Slot(str, bool)
    def setExtra(self, name, on):
        self._change_config(["overlay", name, "on" if on else "off"])

    @Slot(str, str)
    def setTurn(self, screen, degrees):
        self._change_config(["rotate", screen, degrees])

    config = Property("QVariantMap", lambda self: self._config, notify=changed)
    targets = Property("QVariantList", lambda self: self._targets, notify=changed)
    copying = Property("QVariantMap", lambda self: self._copy, notify=changed)
    state = Property("QVariantMap", lambda self: self._state, notify=changed)
    firmware = Property("QVariantMap", lambda self: self._firmware, notify=changed)
    disks = Property("QVariantList", lambda self: self._disks, notify=changed)
    drives = Property("QVariantList", lambda self: self._drives, notify=changed)
    backup = Property("QVariantMap", _backup_state, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)
    progress = Property(int, lambda self: self._progress, notify=changed)

"""USB drives, sticks and memory cards through UDisks2, the system service that
mounts, ejects, names and formats them. Used by the apps Drives and Backup and by
the watcher of the shell (session/lychee-drives).

Everything is asked of UDisks as the person who is logged in, so there is no
root helper and no sudo rule: polkit decides, as it does for Files. What we add
ourselves is which drives may be touched at all. A disk that is built in but
not used by the system is listed too ("internal"): polkit then asks for the
password of an administrator. A drive that is part of the
running system is never listed, and format_drive() checks that again right
before it erases something. When in doubt a drive counts as "system".

For a test without a spare drive, LYCHEE_DRIVES_TEST=/dev/loop7 makes that one
loop device count as a drive (see tools/drives-test.sh).
"""

import hashlib
import json
import os
import re
import shutil
import subprocess
import time
from pathlib import Path

from gi.repository import Gio, GLib

import ejected

NAME = "org.freedesktop.UDisks2"
ROOT = "/org/freedesktop/UDisks2"
BLOCK, DRIVE = NAME + ".Block", NAME + ".Drive"
FILESYSTEM, ENCRYPTED = NAME + ".Filesystem", NAME + ".Encrypted"
TABLE, PARTITION = NAME + ".PartitionTable", NAME + ".Partition"
ATA, NVME = NAME + ".Drive.Ata", NAME + ".NVMe.Controller"
PROPERTIES = "org.freedesktop.DBus.Properties"

# Drives mounted here were plugged in; anything mounted elsewhere belongs to the system.
# /run/lychee-backup: the backup helper mounts a drive there for a moment
REMOVABLE_PLACES = ("/media/", "/run/media/", "/run/lychee-backup/")
# But overlayroot (Settings → Startup and speed: forget changes) puts the system itself there.
SYSTEM_PLACES = ("/media/root-ro", "/media/root-rw")
FOREVER = 2 ** 31 - 1                     # formatting and writing the last data can take long
MBR_LIMIT = 2 * 1000 ** 4                 # a bigger drive needs GPT

# type: (MBR partition type, GPT partition type)
MICROSOFT = "ebd0a0a2-b9e5-4433-87c0-68b6b72699c7"
LINUX = "0fc63daf-8483-4772-8e79-3d69d8477de4"
FORMATS = {
    "exfat": ("0x07", MICROSOFT),
    "vfat": ("0x0c", MICROSOFT),
    "ext4": ("0x83", LINUX),
}
# Whose name can be changed: the longest name (in bytes; exFAT and NTFS count characters), and the program UDisks needs for it
NAMES = {
    "exfat": (11, "tune.exfat"), "vfat": (11, "fatlabel"), "ntfs": (32, "ntfslabel"),
    "ext2": (16, "tune2fs"), "ext3": (16, "tune2fs"), "ext4": (16, "tune2fs"),
    "btrfs": (255, "btrfs"), "xfs": (12, "xfs_admin"),
}

# What the Pi can really check, and whether it can repair it too. Not NTFS: the program for that only
# looks at the beginning, so "no errors" would say nothing. Not repairing Btrfs: its makers warn against it.
CHECKS = {"exfat": True, "vfat": True, "ext2": True, "ext3": True, "ext4": True, "xfs": True, "btrfs": False}
MB = 1024 ** 2
SMALLEST = 64 * MB                       # of a new partition
RESIZES = ("ext2", "ext3", "ext4")        # keep their files; UDisks cannot do exFAT, and FAT32 needs a program we do not have
SHORTEST = 8                              # characters of the password of a new encrypted drive
NOTHING = GLib.Variant("(a{sv})", ({},))


class DriveError(Exception):
    """code: busy, changed, system, name, readonly, password, weak, denied, cancelled or other;
    and with an image nofile, notimage, damaged, toobig, ondrive, stopped or unequal;
    and with a partition errors, small or full;
    text: what UDisks said."""
    def __init__(self, code, text=""):
        super().__init__(text or code)
        # Not allowed after all. After a password window this is also what Cancel
        # gives: the window of lxpolkit does not say "dismissed".
        self.declined = False
        self.code, self.text = code, text


def formatting_flag():
    """Exists while a drive is formatted or renamed, so the watcher leaves it alone."""
    return Path(os.environ.get("XDG_RUNTIME_DIR") or "/tmp") / "lychee-formatting"


def _text(value):
    """A path or name in UDisks: bytes that end with a zero."""
    return bytes(value or []).rstrip(b"\0").decode(errors="replace")


def _removable_place(path):
    return path.startswith(REMOVABLE_PLACES) and not path.startswith(SYSTEM_PLACES)


def belongs_to_system(node):
    """One disk of `lsblk -J` with everything on it: is something of it in use by
    the system? (mounted outside /media, swap, or part of a RAID or LVM set)"""
    for mount in node.get("mountpoints") or []:
        if mount and not _removable_place(mount):
            return True
    if node.get("type") not in ("disk", "part", "crypt", "loop", "rom"):
        return True
    if node.get("fstype") in ("LVM2_member", "linux_raid_member", "zfs_member", "bcache"):
        return True
    return any(belongs_to_system(child) for child in node.get("children") or [])


def free_disks():
    """The paths of the disks the system does not use. Empty when we cannot tell."""
    try:
        # NAME must be there: without it lsblk gives a flat list, and a disk
        # would no longer show what is on its partitions
        out = subprocess.run(["lsblk", "-J", "-o", "NAME,PATH,TYPE,FSTYPE,MOUNTPOINTS"],
                             capture_output=True, text=True, timeout=10, check=True).stdout
        disks = json.loads(out)["blockdevices"]
        if any(d["type"] == "part" for d in disks):      # not a tree after all
            return set()
        return {d["path"] for d in disks if not belongs_to_system(d)}
    except (OSError, subprocess.SubprocessError, ValueError, KeyError):
        return set()


def check_name(fstype, name):
    """The name for a file system, or DriveError("name")."""
    name = name.strip()
    if fstype not in NAMES:
        raise DriveError("other", "unknown file system")
    length = len(name.encode("utf-16-le")) // 2 if fstype in ("exfat", "ntfs") else len(name.encode())
    if length > NAMES[fstype][0] or any(ord(c) < 32 or ord(c) == 127 for c in name):
        raise DriveError("name")
    if fstype in ("vfat", "exfat", "ntfs") and re.search(r'[*?.,;:/\\|+=<>\[\]"]', name):
        raise DriveError("name")
    if fstype == "vfat":
        if not name.isascii():
            raise DriveError("name")
        name = name.upper()              # Windows expects capitals here
    return name


def can_rename(fstype):
    return fstype in NAMES and shutil.which(NAMES[fstype][1], path="/usr/sbin:/usr/bin:/sbin:/bin") is not None


def check_passphrase(passphrase):
    """The password for a new encrypted drive, or DriveError("weak")."""
    if len(passphrase) < SHORTEST or len(passphrase.encode()) > 512 or any(ord(c) < 32 or ord(c) == 127 for c in passphrase):
        raise DriveError("weak")
    return passphrase


class UDisks:
    def __init__(self):
        self.bus = Gio.bus_get_sync(Gio.BusType.SYSTEM, None)

    def call(self, path, interface, method, args=None, timeout=10000):
        try:
            return self.bus.call_sync(NAME, path, interface, method, args, None,
                                      Gio.DBusCallFlags.NONE, timeout, None).unpack()
        except GLib.Error as e:
            raise self._problem(e) from None

    @staticmethod
    def _problem(e):
        kind = Gio.DBusError.get_remote_error(e) or ""
        text = e.message.split(": ", 1)[-1].strip()
        code = ("cancelled" if kind.endswith(".NotAuthorizedDismissed")   # no password given
                else "busy" if kind.endswith(".DeviceBusy") or "target is busy" in text or "resource busy" in text
                else "denied" if ".NotAuthorized" in kind else "other")
        error = DriveError(code, text)
        error.declined = kind.endswith(".NotAuthorized")
        return error

    def watch(self, changed):
        """Calls changed() for every signal of UDisks (needs a GLib main loop, which Qt has)."""
        return self.bus.signal_subscribe(NAME, None, None, None, None, Gio.DBusSignalFlags.NONE,
                                         lambda *_args: changed())

    def objects(self):
        return self.call(ROOT, "org.freedesktop.DBus.ObjectManager", "GetManagedObjects")[0]

    # -- reading -----------------------------------------------------------------
    def drives(self, objects=None):
        """The drives that are not in use by the system: the ones that can be taken
        out, and the built-in ones ("internal")."""
        objects = objects or self.objects()
        free = free_disks()
        blocks = {p: i[BLOCK] for p, i in objects.items() if BLOCK in i}
        wholes = {}                       # drive object → its disk (not the partitions)
        for path, block in blocks.items():
            if PARTITION in objects[path] or not block.get("Size"):
                continue
            drive = block.get("Drive", "/")
            test = os.environ.get("LYCHEE_DRIVES_TEST")
            if test and test.startswith("/dev/loop") and _text(block.get("Device")) == test:
                drive = path
            if drive != "/":
                wholes.setdefault(drive, path)
        found = []
        for drive_path, whole in wholes.items():
            info = objects.get(drive_path, {}).get(DRIVE, {})
            block = blocks[whole]
            device = _text(block["Device"])
            mine = [whole] + sorted((p for p, i in objects.items()
                                     if i.get(PARTITION, {}).get("Table") == whole),
                                    key=lambda p: objects[p][PARTITION].get("Number", 0))
            opened = [p for p, b in blocks.items() if b.get("CryptoBackingDevice", "/") in mine]
            everything = mine + opened
            if device not in free or info.get("Optical") or re.search(r"mmcblk\d+(boot\d+|rpmb)", device):
                continue
            internal = drive_path != whole and any(blocks[p].get("HintSystem") for p in everything)
            if any(blocks[p].get("Configuration") for p in everything):   # in fstab or crypttab
                continue
            mounts = [_text(m) for p in everything
                      for m in objects[p].get(FILESYSTEM, {}).get("MountPoints", [])]
            if not all(map(_removable_place, mounts)):
                continue
            media = info.get("Media") or ""
            found.append({
                # changes when the drive is taken out and put back, or another one takes its place
                "id": f"{drive_path}|{whole}|{block['Size']}|{info.get('TimeMediaDetected', 0)}",
                "drive": drive_path, "block": whole, "device": device, "internal": internal,
                "model": " ".join(filter(None, (info.get("Vendor", "").strip(), info.get("Model", "").strip()))),
                "card": media.startswith("flash") or device.startswith("/dev/mmcblk"),
                "size": int(block["Size"]),
                "readOnly": bool(block.get("ReadOnly")),
                "detected": int(info.get("TimeMediaDetected", 0)),
                "ejectable": bool(info.get("Ejectable")),
                "canPowerOff": bool(info.get("CanPowerOff")),
                "encrypted": [p for p in mine if ENCRYPTED in objects[p]],
                "opened": opened,
                "volumes": [self._volume(p, objects[p]) for p in everything
                            if FILESYSTEM in objects[p] or ENCRYPTED in objects[p]],
                "layout": self._layout(whole, mine[1:], objects),
            })
        return sorted(found, key=lambda d: d["device"])

    @staticmethod
    def _layout(whole, paths, objects):
        """How a drive is divided: {"why", "full", "parts", "free"}. why: "" when its partitions can be
        changed, "none" (no partition table) or "old" (partitions inside another one). A part is
        {"path", "key", "offset", "size"}, and its key is another one as soon as it is another partition."""
        size, table = int(objects[whole][BLOCK]["Size"]), objects[whole].get(TABLE, {}).get("Type", "")
        infos = [(p, objects[p][PARTITION]) for p in paths]
        parts = sorted(({"path": p, "key": f"{p}|{i['Offset']}|{i['Size']}|{i.get('UUID', '')}",
                         "offset": int(i["Offset"]), "size": int(i["Size"])} for p, i in infos), key=lambda p: p["offset"])
        out = {"why": "", "full": table == "dos" and len(parts) >= 4, "parts": parts, "free": []}
        if table not in ("gpt", "dos"):
            return {**out, "why": "none"}
        if any(i.get("IsContainer") or i.get("IsContained") for _p, i in infos):
            return {**out, "why": "old"}
        # The table is at the beginning, and of GPT also at the end; MBR cannot count past 2 TB
        end = size - MB if table == "gpt" else min(size, 2 ** 32 * 512 - MB)
        at = MB
        for start, after in [(p["offset"], p["offset"] + p["size"]) for p in parts] + [(end, end)]:
            room = (start // MB) * MB - at
            if room >= MB:
                out["free"].append({"offset": at, "size": room})
            at = max(at, -(-after // MB) * MB)
        return out

    @staticmethod
    def _volume(path, interfaces):
        block = interfaces[BLOCK]
        mounts = [_text(m) for m in interfaces.get(FILESYSTEM, {}).get("MountPoints", [])]
        inside = block.get("CryptoBackingDevice", "/")       # of an open encrypted volume: the volume it is in
        volume = {"path": path, "inside": inside if inside != "/" else "", "device": _text(block.get("Device")), "label": block.get("IdLabel", ""), "fstype": block.get("IdType", ""),
                  "size": int(block.get("Size", 0)), "mount": mounts[0] if mounts else "",
                  "mounts": len(mounts), "locked": ENCRYPTED in interfaces, "free": -1}
        if mounts:
            try:
                usage = shutil.disk_usage(mounts[0])
                volume["size"], volume["free"] = usage.total, usage.free
            except OSError:
                pass
        return volume

    def health(self, objects=None):
        """What disks tell about their own health (SMART): {"/dev/sda": {"bad", "celsius", "hours"}}.
        UDisks reads it now and then by itself; a disk that has told nothing is not in it."""
        objects = objects or self.objects()
        found = {}
        for path, interfaces in objects.items():
            if BLOCK not in interfaces or PARTITION in interfaces:
                continue
            drive = objects.get(interfaces[BLOCK].get("Drive", "/"), {})
            ata, nvme = drive.get(ATA, {}), drive.get(NVME, {})
            told = ata if ata.get("SmartEnabled") else nvme
            if not told.get("SmartUpdated"):
                continue
            kelvin = told.get("SmartTemperature") or 0
            found[_text(interfaces[BLOCK]["Device"])] = {
                "bad": bool(told.get("SmartFailing") or told.get("SmartCriticalWarning")),
                "celsius": round(kelvin - 273.15) if kelvin > 0 else None,
                "hours": int(told.get("SmartPowerOnSeconds") or 0) // 3600 or int(told.get("SmartPowerOnHours") or 0),
            }
        return found

    def find(self, drive_id):
        """The drive, only when it is still the same one and still not the system's."""
        for drive in self.drives():
            if drive["id"] == drive_id:
                return drive
        raise DriveError("changed")

    # -- encrypted drives --------------------------------------------------------
    # The password only goes over D-Bus to UDisks: never on a command line, in a file or in a log.
    def _opened_in(self, locked_path):
        """The open volume inside an encrypted one, or ""."""
        return next((p for p, i in self.objects().items()
                     if i.get(BLOCK, {}).get("CryptoBackingDevice") == locked_path), "")

    def unlock(self, drive_id, volume_path, passphrase):
        """Opens an encrypted volume with its password, and mounts what is in it. Returns the folder,
        or "" when that has no file system that can be opened."""
        volume = next((v for v in self.find(drive_id)["volumes"] if v["path"] == volume_path), None)
        if not volume or not volume["locked"]:
            raise DriveError("changed")
        flag = formatting_flag()             # the watcher would mount it at the same time
        flag.write_text(str(os.getpid()))
        try:
            opened = self._opened_in(volume_path)
            if not opened:
                try:
                    opened = self.call(volume_path, ENCRYPTED, "Unlock",
                                       GLib.Variant("(sa{sv})", (passphrase, {})), FOREVER)[0]
                except DriveError as e:
                    # The second is what an empty one gives
                    if "passphrase" in e.text.lower() or "no key available" in e.text.lower():
                        raise DriveError("password") from None
                    raise
            for _n in range(25):             # UDisks still has to look what is in it
                if FILESYSTEM in self.objects().get(opened, {}):
                    return self.mount(opened)
                time.sleep(0.2)
            return ""
        finally:
            flag.unlink(missing_ok=True)

    def lock(self, drive_id, volume_path):
        """Closes an open encrypted volume, so the password is needed again."""
        volume = next((v for v in self.find(drive_id)["volumes"] if v["path"] == volume_path), None)
        if not volume or not volume["inside"]:
            raise DriveError("changed")
        for _n in range(volume["mounts"]):   # never by force
            self.call(volume_path, FILESYSTEM, "Unmount", NOTHING, FOREVER)
        self.call(volume["inside"], ENCRYPTED, "Lock", NOTHING, 60000)

    # -- mounting and ejecting ---------------------------------------------------
    def mount(self, volume_path):
        """Mounts a file system of one of the listed drives; returns the folder."""
        volume = next((v for d in self.drives() for v in d["volumes"] if v["path"] == volume_path), None)
        if not volume or volume["locked"]:
            raise DriveError("changed")
        return volume["mount"] or self.call(volume_path, FILESYSTEM, "Mount",
                                            GLib.Variant("(a{sv})", ({},)), FOREVER)[0]     # a password may be asked

    def _release(self, drive):
        """Unmounts everything on a drive (never by force) and locks what was unlocked."""
        for volume in drive["volumes"]:
            for _n in range(volume["mounts"]):
                self.call(volume["path"], FILESYSTEM, "Unmount", GLib.Variant("(a{sv})", ({},)), FOREVER)
        if drive["opened"]:
            for path in drive["encrypted"]:
                try:
                    self.call(path, ENCRYPTED, "Lock", GLib.Variant("(a{sv})", ({},)), 60000)
                except DriveError as e:
                    if e.code != "other":        # "other": it was locked already
                        raise

    def eject(self, drive_id):
        """Makes a drive safe to take out."""
        drive = self.find(drive_id)
        if drive["internal"]:
            raise DriveError("changed")      # a built-in disk cannot be taken out
        port = ejected.port_of(drive["device"])
        self._release(drive)
        # A card reader stays on: only the card goes out
        if drive["canPowerOff"] and not drive["card"]:
            self.call(drive["drive"], DRIVE, "PowerOff", GLib.Variant("(a{sv})", ({},)), 60000)
            if port:
                ejected.remember(drive, port)     # so Drives can connect it again
        elif drive["ejectable"]:
            self.call(drive["drive"], DRIVE, "Eject", GLib.Variant("(a{sv})", ({},)), 60000)

    def came_back(self, entry, patience=15):
        """Waits until an ejected drive is there again; a disk needs a few seconds to start turning."""
        end = time.monotonic() + patience
        while time.monotonic() < end:
            if any(d["drive"] == entry["drive"] for d in self.drives()):
                return True
            time.sleep(0.3)
        return False

    # -- the name ----------------------------------------------------------------
    def rename(self, drive_id, volume_path, name):
        """Gives one file system of a drive another name; what is on it stays. It is unmounted
        meanwhile (never by force), because its folder is called after its name."""
        volume = next((v for v in self.find(drive_id)["volumes"] if v["path"] == volume_path), None)
        if not volume or volume["locked"]:
            raise DriveError("changed")
        name = check_name(volume["fstype"], name)
        if self.find(drive_id)["readOnly"]:
            raise DriveError("readonly")
        if name == volume["label"]:
            return
        flag = formatting_flag()
        flag.write_text(str(os.getpid()))
        nothing = GLib.Variant("(a{sv})", ({},))
        try:
            for _n in range(volume["mounts"]):
                self.call(volume_path, FILESYSTEM, "Unmount", nothing, FOREVER)
            try:
                self.call(volume_path, FILESYSTEM, "SetLabel", GLib.Variant("(sa{sv})", (name, {})), FOREVER)
            finally:
                if volume["mounts"]:
                    self.call(volume_path, FILESYSTEM, "Mount", nothing, FOREVER)
        finally:
            flag.unlink(missing_ok=True)

    # -- checking and repairing --------------------------------------------------
    def _can(self, method, fstype):
        try:
            return self.call(ROOT + "/Manager", NAME + ".Manager", method, GLib.Variant("(s)", (fstype,)))[0][0]
        except DriveError:
            return False

    def _closed(self, drive_id, volume_path, job):
        """Does job() while one file system is not mounted, and then opens it again when it was open.
        UDisks 2.10 crashes when it repairs one that is mounted: so look again right before."""
        def now():
            volume = next((v for v in self.find(drive_id)["volumes"] if v["path"] == volume_path), None)
            if not volume or volume["locked"]:
                raise DriveError("changed")
            return volume

        mounts = now()["mounts"]
        flag = formatting_flag()
        flag.write_text(str(os.getpid()))
        try:
            for _n in range(mounts):         # never by force
                self.call(volume_path, FILESYSTEM, "Unmount", NOTHING, FOREVER)
            try:
                if now()["mounts"]:
                    raise DriveError("busy")
                return job()
            finally:
                if mounts:
                    try:
                        self.call(volume_path, FILESYSTEM, "Mount", NOTHING, FOREVER)
                    except DriveError:       # too damaged to open, or no password given: it stays closed
                        pass
        finally:
            flag.unlink(missing_ok=True)

    def _state(self, volume_path):
        """good, errors, or unsure: the check itself stopped, which great damage does too."""
        try:
            return "good" if self.call(volume_path, FILESYSTEM, "Check", NOTHING, FOREVER)[0] else "errors"
        except DriveError as e:
            if e.code != "other":
                raise
            return "unsure"

    def check(self, drive_id):
        """Looks for errors in every file system of a drive, without changing anything on it.
        Returns [{"path", "state", "repair"}]; state: good, errors, unsure, locked, or unknown
        (a kind that cannot be checked here)."""
        found = []
        for volume in self.find(drive_id)["volumes"]:
            path, fstype = volume["path"], volume["fstype"]
            if volume["locked"]:
                # What is in it has a line of its own when it is open
                if not self._opened_in(path):
                    found.append({"path": path, "state": "locked", "repair": False})
                continue
            if fstype not in CHECKS or not self._can("CanCheck", fstype):
                found.append({"path": path, "state": "unknown", "repair": False})
                continue
            state = self._closed(drive_id, path, lambda p=path: self._state(p))
            found.append({"path": path, "state": state,
                          "repair": state != "good" and CHECKS[fstype] and self._can("CanRepair", fstype)})
        return found

    def repair(self, drive_id, volume_path):
        """Repairs one file system, and checks it again: True when no errors are left."""
        drive = self.find(drive_id)
        volume = next((v for v in drive["volumes"] if v["path"] == volume_path), None)
        if not volume or volume["locked"]:
            raise DriveError("changed")
        if drive["readOnly"]:
            raise DriveError("readonly")
        if not CHECKS.get(volume["fstype"]) or not self._can("CanRepair", volume["fstype"]):
            raise DriveError("other", "this file system cannot be repaired")

        def job():
            try:
                self.call(volume_path, FILESYSTEM, "Repair", NOTHING, FOREVER)
            except DriveError as e:
                if e.code != "other":
                    raise
            return self._state(volume_path) == "good"
        return self._closed(drive_id, volume_path, job)

    # -- formatting --------------------------------------------------------------
    def can_format(self):
        """The kinds of file system this Pi can make."""
        out = []
        for fstype in FORMATS:
            try:
                if self.call(ROOT + "/Manager", NAME + ".Manager", "CanFormat",
                             GLib.Variant("(s)", (fstype,)))[0][0]:
                    out.append(fstype)
            except DriveError:
                pass
        return out

    def can_encrypt(self):
        try:
            return "luks2" in self.call(ROOT + "/Manager", PROPERTIES, "Get", GLib.Variant(
                "(ss)", (NAME + ".Manager", "SupportedEncryptionTypes")))[0]
        except DriveError:
            return False

    def format_drive(self, drive_id, fstype, name, passphrase=None):
        """Erases the whole drive and makes one file system on it, encrypted when there is a
        passphrase. Returns its folder."""
        if fstype not in FORMATS:
            raise DriveError("other", "unknown file system")
        if passphrase is not None:
            check_passphrase(passphrase)
            if fstype != "ext4":             # nothing but Linux opens it: the others would promise too much
                raise DriveError("other", "only ext4 can be encrypted")
        name = check_name(fstype, name)
        if self.find(drive_id)["readOnly"]:
            raise DriveError("readonly")
        flag = formatting_flag()
        flag.write_text(str(os.getpid()))
        try:
            self._release(self.find(drive_id))
            drive = self.find(drive_id)              # looked up again: nothing may have changed
            if any(v["mount"] for v in drive["volumes"]):
                raise DriveError("busy")
            table = "gpt" if drive["size"] > MBR_LIMIT else "dos"
            mbr, gpt = FORMATS[fstype]
            whole = drive["block"]
            self.call(whole, BLOCK, "Format", GLib.Variant("(sa{sv})", (table, {})), FOREVER)
            self._wait_for(whole, TABLE)
            options = {"label": GLib.Variant("s", name)}
            if fstype == "ext4":
                options["take-ownership"] = GLib.Variant("b", True)   # otherwise only root can write
            if passphrase is not None:
                options["encrypt.passphrase"] = GLib.Variant("s", passphrase)
                options["encrypt.type"] = GLib.Variant("s", "luks2")
            made = self.call(whole, TABLE, "CreatePartitionAndFormat",
                             GLib.Variant("(ttssa{sv}sa{sv})", (0, 0, gpt if table == "gpt" else mbr, "", {},
                                                                fstype, options)), FOREVER)[0]
            if passphrase is not None:
                self._wait_for(made, ENCRYPTED)
                for _n in range(50):         # it stays open after making it
                    if self._opened_in(made):
                        break
                    time.sleep(0.2)
                made = self._opened_in(made)
            self._wait_for(made, FILESYSTEM)
            try:
                return self.call(made, FILESYSTEM, "Mount", GLib.Variant("(a{sv})", ({},)), FOREVER)[0]
            except DriveError as e:
                if e.code != "cancelled" and not e.declined:   # it is formatted; only not opened
                    raise
                return ""
        finally:
            flag.unlink(missing_ok=True)

    # -- partitions --------------------------------------------------------------
    # UDisks itself protects little here: it removes a partition that is open, and makes one smaller
    # than the files in it. So everything is looked at again right before.
    def _part(self, drive_id, key):
        """The drive, one of its partitions, and what is on that one; only when nothing changed."""
        drive = self.find(drive_id)
        part = next((p for p in drive["layout"]["parts"] if p["key"] == key), None)
        if not part or drive["layout"]["why"]:
            raise DriveError("changed")
        if drive["readOnly"]:
            raise DriveError("readonly")
        return drive, part, [v for v in drive["volumes"] if part["path"] in (v["path"], v["inside"])]

    def add_partition(self, drive_id, offset, size, fstype, name):
        """Makes a partition with a file system in empty space. Returns its folder."""
        if fstype not in FORMATS:
            raise DriveError("other", "unknown file system")
        name = check_name(fstype, name)
        drive = self.find(drive_id)
        if drive["readOnly"]:
            raise DriveError("readonly")
        layout = drive["layout"]
        if layout["why"] or not any(f["offset"] == offset and SMALLEST <= size <= f["size"] for f in layout["free"]):
            raise DriveError("changed")
        if layout["full"]:
            raise DriveError("full")
        size = size // MB * MB
        flag = formatting_flag()
        flag.write_text(str(os.getpid()))
        try:
            gpt = self.objects()[drive["block"]][TABLE]["Type"] == "gpt"
            options = {"label": GLib.Variant("s", name)}
            if fstype == "ext4":
                options["take-ownership"] = GLib.Variant("b", True)   # otherwise only root can write
            # Else UDisks puts the fourth inside another one
            plain = {} if gpt else {"partition-type": GLib.Variant("s", "primary")}
            made = self.call(drive["block"], TABLE, "CreatePartitionAndFormat",
                             GLib.Variant("(ttssa{sv}sa{sv})", (offset, size, FORMATS[fstype][gpt], "", plain, fstype, options)),
                             FOREVER)[0]
            self._wait_for(made, FILESYSTEM)
            try:
                return self.call(made, FILESYSTEM, "Mount", NOTHING, FOREVER)[0]
            except DriveError as e:
                if e.code != "cancelled" and not e.declined:   # it is made; only not opened
                    raise
                return ""
        finally:
            flag.unlink(missing_ok=True)

    def _close_part(self, drive_id, key):
        """Closes everything on one partition (never by force), and looks again whether it is closed."""
        _drive, part, volumes = self._part(drive_id, key)
        for volume in volumes:
            for _n in range(volume["mounts"]):
                self.call(volume["path"], FILESYSTEM, "Unmount", NOTHING, FOREVER)
        if any(v["inside"] for v in volumes):
            self.call(part["path"], ENCRYPTED, "Lock", NOTHING, 60000)
        _drive, part, volumes = self._part(drive_id, key)
        if any(v["mounts"] or v["inside"] for v in volumes):
            raise DriveError("busy")
        return part

    def remove_partition(self, drive_id, key):
        """Removes one partition with everything on it; the others stay."""
        flag = formatting_flag()
        flag.write_text(str(os.getpid()))
        try:
            part = self._close_part(drive_id, key)
            self.call(part["path"], PARTITION, "Delete", NOTHING, FOREVER)
            for _n in range(50):             # until UDisks tells it too
                if part["path"] not in self.objects():
                    break
                time.sleep(0.1)
        finally:
            flag.unlink(missing_ok=True)

    def _resizable(self, drive_id, key):
        drive, part, volumes = self._part(drive_id, key)
        if len(volumes) != 1 or volumes[0]["locked"] or volumes[0]["fstype"] not in RESIZES:
            raise DriveError("other", "this file system cannot be made bigger or smaller")
        behind = next((f["size"] for f in drive["layout"]["free"]
                       if 0 <= f["offset"] - part["offset"] - part["size"] < MB), 0)
        return part, volumes[0], (part["size"] + behind) // MB * MB

    def limits(self, drive_id, key):
        """How small and how big one partition can become with its files: {"min", "max", "now"}.
        It is opened for that when it was closed."""
        part, volume, most = self._resizable(drive_id, key)
        flag = formatting_flag()
        flag.write_text(str(os.getpid()))
        try:
            folder = volume["mount"] or self.mount(volume["path"])
            try:
                told = os.statvfs(folder)
            finally:
                if not volume["mounts"]:
                    self.call(volume["path"], FILESYSTEM, "Unmount", NOTHING, FOREVER)
        finally:
            flag.unlink(missing_ok=True)
        used = (told.f_blocks - told.f_bfree) * told.f_frsize
        around = max(0, part["size"] - told.f_blocks * told.f_frsize)      # what the file system needs itself
        least = -(-int(around + used * 1.1 + 32 * MB) // MB) * MB          # some room, or nothing can be written any more
        return {"min": min(max(least, SMALLEST), part["size"]), "max": max(most, part["size"]), "now": part["size"]}

    def _holds(self, path):
        """The size of the file system itself, which can be smaller than its partition."""
        return int(self.objects().get(path, {}).get(FILESYSTEM, {}).get("Size", 0))

    def resize_partition(self, drive_id, key, size):
        """Makes an ext4 partition bigger, into the empty space right behind it, or smaller. Its files stay."""
        size = size // MB * MB
        part, volume, most = self._resizable(drive_id, key)
        path, now = part["path"], part["size"]
        if not SMALLEST <= size <= max(most, now):
            raise DriveError("changed")
        if size == now // MB * MB:
            return
        flag = formatting_flag()
        flag.write_text(str(os.getpid()))
        sized = lambda n: GLib.Variant("(ta{sv})", (n, {}))
        try:
            self._close_part(drive_id, key)
            try:
                # Never with errors on it. The repair after a good check changes nothing, but without it
                # resize2fs refuses: only that one is noted on the drive.
                if self._state(path) != "good" or not self.call(path, FILESYSTEM, "Repair", NOTHING, FOREVER)[0]:
                    raise DriveError("errors")
                self._resizable(drive_id, key)       # still the same, and still closed?
                if self._part(drive_id, key)[2][0]["mounts"]:
                    raise DriveError("busy")
                if size > now:
                    self.call(path, PARTITION, "Resize", sized(size), FOREVER)
                    self._wait_for(path, FILESYSTEM)
                    self.call(path, FILESYSTEM, "Resize", sized(0), FOREVER)
                else:
                    try:
                        self.call(path, FILESYSTEM, "Resize", sized(size), FOREVER)
                    except DriveError as e:
                        raise DriveError("small", e.text) if "smaller than minimum" in e.text else e from None
                    # The partition only follows when the file system really is smaller now
                    for _n in range(50):
                        if 0 < self._holds(path) <= size:
                            break
                        time.sleep(0.1)
                    else:
                        raise DriveError("other", "the file system did not become smaller")
                    try:
                        self.call(path, PARTITION, "Resize", sized(size), FOREVER)
                    finally:                 # and fills it, also when the partition stayed as it was
                        self._wait_for(path, FILESYSTEM)
                        self.call(path, FILESYSTEM, "Resize", sized(0), FOREVER)
            finally:
                if volume["mounts"]:
                    try:
                        self._wait_for(path, FILESYSTEM)
                        self.call(path, FILESYSTEM, "Mount", NOTHING, FOREVER)
                    except DriveError:       # no password given: it stays closed
                        pass
        finally:
            flag.unlink(missing_ok=True)

    # -- writing an image --------------------------------------------------------
    def _open_device(self, path):
        """The whole drive, to read and write. polkit asks for the password of an administrator. O_EXCL:
        the kernel refuses it when anything of the drive is mounted, and nothing can be mounted meanwhile."""
        options = {"flags": GLib.Variant("i", os.O_EXCL | os.O_CLOEXEC)}
        try:
            handles, fds = self.bus.call_with_unix_fd_list_sync(
                NAME, path, BLOCK, "OpenDevice", GLib.Variant("(sa{sv})", ("rw", options)), None,
                Gio.DBusCallFlags.NONE, FOREVER, None, None)
        except GLib.Error as e:
            raise self._problem(e) from None
        return fds.get(handles.unpack()[0])

    def write_image(self, drive_id, image, progress=lambda _step, _part: None, stopped=lambda: False):
        """Writes an image (images.py, prepared) over a whole drive that can be taken out, and reads it
        again to compare. The beginning goes last, so a drive that is not finished never looks like one
        that starts."""
        def look():
            drive = self.find(drive_id)
            if drive["internal"]:
                raise DriveError("changed")
            if drive["readOnly"]:
                raise DriveError("readonly")
            if image.on_drive(drive):
                raise DriveError("ondrive")
            if not 0 < image.size <= drive["size"]:
                raise DriveError("toobig")
            return drive

        look()
        flag = formatting_flag()
        flag.write_text(str(os.getpid()))
        fd, block = -1, ""
        try:
            self._release(look())
            drive = look()
            if any(v["mount"] for v in drive["volumes"]):
                raise DriveError("busy")
            block = drive["block"]
            fd = self._open_device(block)
            look()                           # typing the password took a while
            if os.fstat(fd).st_rdev != self.objects().get(block, {}).get(BLOCK, {}).get("DeviceNumber"):
                raise DriveError("changed")
            self._write(fd, image, progress, stopped, flag)
        except OSError as e:                 # taken out, or worn out
            raise DriveError("other", e.strerror) from None
        finally:
            if fd >= 0:
                os.close(fd)
                try:
                    self.call(block, BLOCK, "Rescan", NOTHING, 60000)
                except DriveError:
                    pass
            flag.unlink(missing_ok=True)

    @staticmethod
    def _write(fd, image, progress, stopped, flag):
        def all_of(data, at):
            data = memoryview(data)
            while data:
                n = os.pwrite(fd, data, at)
                data, at = data[n:], at + n

        def settle():
            """Really on the drive, and not only in memory: that also keeps the progress honest."""
            os.fsync(fd)
            os.posix_fadvise(fd, 0, 0, os.POSIX_FADV_DONTNEED)
            flag.touch()

        digest, done, start = hashlib.sha256(), 0, b""
        for chunk in image.chunks():
            if stopped():
                raise DriveError("stopped")
            if done + len(chunk) > image.size:
                raise DriveError("damaged")
            digest.update(chunk)
            if not done:
                start = chunk
                all_of(bytes(len(chunk)), 0)
                settle()
            else:
                all_of(chunk, done)
            done += len(chunk)
            if done % (32 * 1024 ** 2) < len(chunk):
                settle()
            progress("write", done / image.size)
        if done != image.size or image.digest and image.digest != digest.hexdigest():
            raise DriveError("damaged")
        all_of(start, 0)
        settle()
        again, there = hashlib.sha256(), 0
        while there < done:
            if stopped():                    # not compared, so it may not look ready
                all_of(bytes(len(start)), 0)
                settle()
                raise DriveError("stopped")
            part = os.pread(fd, min(4 * 1024 ** 2, done - there), there)
            if not part:
                break
            again.update(part)
            there += len(part)
            progress("compare", there / done)
        if again.digest() != digest.digest():
            all_of(bytes(len(start)), 0)
            settle()
            raise DriveError("unequal")

    def _wait_for(self, path, interface):
        for _n in range(50):
            if interface in self.objects().get(path, {}):
                return
            time.sleep(0.2)
        raise DriveError("other", "the drive did not answer in time")

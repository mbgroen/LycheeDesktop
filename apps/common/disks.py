"""What Lychee tells about the disks of this computer: their kind, size and what is on
them, in words. Used by Drives, Backup and Settings (Startup). Only reading, from
lsblk, without root; the drives that can be ejected or formatted come from udisks.py.
"""

import json
import os
import re
import subprocess

from PySide6.QtCore import QLocale

from lychee_app import _, forgets_changes


def run(*args, timeout=10):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=timeout).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def size_text(n):
    return QLocale().formattedDataSize(int(n or 0), 1, QLocale.DataSizeTraditionalFormat)


def kind_name(kind):
    return {"sd": _("SD card"), "usb": _("USB drive"), "nvme": _("NVMe SSD"),
            "network": _("Network"),
            "ssd": _("SSD"), "hdd": _("Hard disk"), "disk": _("Disk")}.get(kind, kind)


def disk_kind(dev):
    """How a disk of lsblk is connected: sd, nvme, usb, ssd, hdd, disk; or other."""
    name, tran = dev.get("name", ""), dev.get("tran") or ""
    if re.search(r"mmcblk\d+(boot\d+|rpmb)", name):      # small parts of a built-in memory chip
        return "other"
    if name.startswith("mmcblk") or tran == "mmc":
        return "sd"
    if name.startswith("nvme") or tran == "nvme":
        return "nvme"
    if tran == "usb":
        return "usb"
    if name.startswith("vd") or tran == "virtio":        # of a virtual machine, that cannot tell more
        return "disk"
    if tran in ("sata", "ata", "sas", "scsi") or name.startswith("sd"):
        return "hdd" if str(dev.get("rota")) in ("1", "True", "true") else "ssd"
    return "other"


INTERNAL = ("nvme", "ssd", "hdd", "disk")      # kinds of disk that are built into the computer


def family(dev):
    """A disk or a partition with everything on it: an encrypted disk has its system one deeper."""
    return [dev] + [d for child in dev.get("children") or [] for d in family(child)]


def model_name(dev):
    """The maker and the model of a disk: "Samsung Portable SSD T5"; "" when it does not tell."""
    maker, model = ((dev.get(k) or "").replace("_", " ").strip() for k in ("vendor", "model"))
    if maker in ("ATA", "0x1af4") or model.lower().startswith(maker.lower()):
        return model
    return f"{maker} {model}".strip()


def disk_title(dev):
    name = model_name(dev)
    return kind_name(disk_kind(dev)) + (" · " + name if name else "")


def read_devices():
    """The disks as lsblk gives them, each with "kind" and "system" (this computer runs from it)."""
    try:
        devices = json.loads(run("lsblk", "-J", "-b", "-o",
                                 "NAME,PATH,PKNAME,TYPE,TRAN,FSTYPE,SIZE,FSUSED,FSAVAIL,LABEL,UUID,MOUNTPOINT,"
                                 "MOUNTPOINTS,VENDOR,MODEL,DISK-SEQ,RO,ROTA"))["blockdevices"]
    except (ValueError, KeyError):
        return []
    # Under an overlay (Settings → Startup and speed) the real system is at /media/root-ro
    root = os.path.realpath(run("findmnt", "-no", "SOURCE", "/media/root-ro" if forgets_changes() else "/").strip() or "/")
    found = []
    for dev in devices:
        kind = disk_kind(dev)
        if kind == "other" or dev.get("type") != "disk":
            continue
        for part in family(dev):
            part["system"] = any(os.path.realpath(d.get("path") or "") == root for d in family(part))
        found.append({**dev, "kind": kind})
    return found


def parts_of(dev):
    """The partitions of a disk, or the disk itself when it has a file system without them."""
    return dev.get("children") or ([dev] if dev.get("fstype") else [])


def drive_problem(code, text=""):
    """A DriveError of udisks.py in words."""
    return {
        "busy": _("A file or folder on the drive is still open. Close it and try again."),
        "changed": _("This drive has changed or is not there any more. Nothing was done."),
        "name": _("This name cannot be used on the drive. Use a shorter one, without special characters."),
        "readonly": _("This drive cannot be written to. Some memory cards have a lock switch."),
        "password": _("That password is not right."),
        "weak": _("Use a password of at least 8 characters."),
        "nofile": _("The file could not be opened."),
        "notimage": _("This file is not an image of a card or a drive."),
        "damaged": _("The file is damaged, or it changed meanwhile. Download it again."),
        "toobig": _("The image is bigger than this drive."),
        "ondrive": _("The image is on this drive itself. Copy it to another place first."),
        "stopped": _("Stopped. The drive cannot be used now: write the image again, or format it."),
        "errors": _("There are errors on it, so its size was not changed. Check the drive first."),
        "small": _("Its files do not fit in that size. Nothing was changed."),
        "full": _("This drive cannot have more than four partitions."),
        "unequal": _("The drive does not keep what is written to it. It is probably worn out: use another one."),
        "gone": _("The Pi does not find the drive. Take the plug out and put it in again."),
        "denied": _("You have no permission to do this."),
    }.get(code) or _("That did not work: %s") % text

"""Tests what session/lychee-copy refuses on a PC, with pretend answers of lsblk and findmnt,
and what it writes in fstab. On this Mac; run by tools/copy-test.sh refuse.
"""
import os
import sys
from importlib.machinery import SourceFileLoader
from importlib.util import module_from_spec, spec_from_loader
from pathlib import Path

os.environ.update(LYCHEE_COPY_TEST="1", LYCHEE_COPY_AS="pc")
sys.dont_write_bytecode = True
loader = SourceFileLoader("lychee_copy", str(Path(__file__).resolve().parents[2] / "session/lychee-copy"))
c = module_from_spec(spec_from_loader("lychee_copy", loader))
loader.exec_module(c)
GB = 1024 ** 3
ESP, LINUX, WINDOWS = c.ESP, "0fc63daf-8483-4772-8e79-3d69d8477de4", "ebd0a0a2-b9e5-4433-87c0-68b6b72699c7"
FSTAB = "UUID=r / ext4 noatime 0 1\nUUID=E-F /boot/efi vfat umask=0077 0 2\n"
bad = 0


def check(what, got, wanted):
    global bad
    bad += got != wanted
    print(("ok   " if got == wanted else "FAIL ") + what + ("" if got == wanted else f": {got!r}, not {wanted!r}"))


def part(n, kind, fstype, mount=None, children=(), type="part"):
    return {"name": f"sda{n}", "path": f"/dev/sda{n}", "type": type, "parttype": kind, "fstype": fstype,
            "mountpoints": [mount], "children": list(children)}


def disk(*parts, name="sda", tran="sata", **more):
    return {"name": name, "path": "/dev/" + name, "type": "disk", "tran": tran, "fstype": None, "size": 100 * GB, "ro": False,
            "disk-seq": 5, "mountpoints": [None], "children": list(parts), **more}


NORMAL = [part(1, ESP, "vfat", "/boot/efi"), part(2, LINUX, "ext4", "/"), part(3, LINUX, "swap", "[SWAP]")]


def source(disks, fstab=FSTAB, crypttab="# <target name>\n", efi=True, root="/dev/sda2", fs="ext4"):
    """What check says about a computer with these disks."""
    answers = {("SOURCE", "/"): root, ("FSTYPE", "/"): fs, ("FSTYPE", "/boot/efi"): "vfat"}
    c.run = lambda *a, **k: answers.get((a[2], a[3]), "") if a[0] == "findmnt" else ""
    c.lsblk = lambda path=None: disks
    c.read = lambda path: {"/etc/fstab": fstab, "/etc/crypttab": crypttab}[path]
    c.used, c.total = lambda p: 10 * GB, lambda p: GB
    c.os.path.isdir = lambda p: efi if "firmware" in p else True
    c.os.path.realpath = lambda p: p
    # Found only where root looks, as on a real Debian: "check" runs as a person
    c.shutil.which = lambda p, path="": p if "/usr/sbin" in path.split(":") else None
    return c.check()["problem"]


check("an ordinary system can be copied", source([disk(*NORMAL)]), "")
check("and it tells how much room that needs", c.check()["need"] // GB, 11)
check("a BIOS is refused", source([disk(*NORMAL)], efi=False), "bios")
crypt = part(9, None, "ext4", "/", type="crypt")
check("encryption is refused", source([disk(NORMAL[0], part(2, LINUX, "crypto_LUKS", None, [crypt]))], root="/dev/sda9"), "encrypted")
check("encrypted swap space too", source([disk(*NORMAL)], crypttab="swap /dev/sda3 /dev/urandom swap\n"), "encrypted")
lvm = part(9, None, "ext4", "/", type="lvm")
check("LVM is refused", source([disk(NORMAL[0], part(2, LINUX, "LVM2_member", None, [lvm]))], root="/dev/sda9"), "lvm")
raid = part(9, None, "ext4", "/", type="raid1")
check("RAID is refused", source([disk(NORMAL[0], part(2, LINUX, "linux_raid_member", None, [raid]))], root="/dev/sda9"), "layout")
check("Windows on the same disk is refused", source([disk(*NORMAL, part(4, WINDOWS, "ntfs"))]), "others")
check("an unknown partition too", source([disk(*NORMAL, part(4, LINUX, None))]), "others")
check("another disk with Windows is no problem", source([disk(*NORMAL), disk(part(4, WINDOWS, "ntfs"), name="sdb")]), "")
check("a home folder of its own is refused", source([disk(*NORMAL)], FSTAB + "UUID=h /home ext4 defaults 0 2\n"), "divided")
check("/boot of its own too", source([disk(*NORMAL)], FSTAB + "/dev/sda5 /boot ext4 defaults 0 2\n"), "divided")
check("another file system is refused", source([disk(*NORMAL)], fs="btrfs"), "layout")
check("the USB stick and the overlay are refused", source([disk(*NORMAL)], fs="overlay"), "overlay")
check("an fstab without the EFI partition is refused", source([disk(*NORMAL)], FSTAB.splitlines()[0] + "\n"), "layout")


def target(d, path=None, seq="5", pc=True, fstab=""):
    """What it says about a disk to copy to."""
    c.CONNECTED = {"usb", "nvme", "mmc"} | ({"sata", "ata", "virtio"} if pc else set())
    c.run = lambda *a, **k: fstab
    c.lsblk = lambda path=None: [d]
    try:
        c.check_disk(path or d["path"], seq)
        return ""
    except c.Problem as e:
        return str(e)


PHOTOS = part(1, WINDOWS, "ntfs", "/media/anna/Photos")
check("a USB drive is accepted", target(disk(PHOTOS, tran="usb")), "")
check("a disk built in is accepted on a PC", target(disk(PHOTOS)), "")
check("but not on a Pi", target(disk(PHOTOS), pc=False), "not this disk")
check("a memory card in the reader of a Pi", target(disk(PHOTOS, name="mmcblk0", tran="mmc"), pc=False), "")
check("also when lsblk does not say how it is connected", target(disk(PHOTOS, name="mmcblk0", tran=None), pc=False), "")
check("but not when the Pi runs from it", target(disk(part(2, LINUX, "ext4", "/"), name="mmcblk0", tran="mmc"), pc=False), "in use")
check("nor the small parts of a memory chip", target(disk(name="mmcblk0boot0", tran="mmc")), "not this disk")
check("nor a disk with an unknown connection", target(disk(PHOTOS, tran=None)), "not this disk")
check("the disk of a virtual machine", target(disk(PHOTOS, name="vdb", tran="virtio")), "")
check("another disk in its place is refused", target(disk(PHOTOS, tran="usb"), seq="6"), "changed")
check("a partition is refused", target(disk(PHOTOS), path="/dev/sda1"), "not this disk")
check("a disk that can only be read is refused", target(disk(PHOTOS, tran="usb", ro=True)), "this disk can only be read")
for what, p in (("mounted by the system", part(1, LINUX, "ext4", "/srv")), ("with swap space in use", NORMAL[2]),
                ("of LVM", part(1, LINUX, "LVM2_member")), ("of RAID", part(1, LINUX, "linux_raid_member")),
                ("with an opened encrypted part", part(1, LINUX, "crypto_LUKS", None, [part(9, None, "ext4", "/media/x", type="crypt")])),
                ("with the system under an overlay", part(1, LINUX, "ext4", "/media/root-ro"))):
    check("a disk " + what + " is refused", target(disk(p, tran="usb")), "in use")
check("a disk in fstab is refused", target(disk(PHOTOS, tran="usb"), fstab="/dev/sda1\n/dev/sdc1"), "in use")

check("resume= goes, the rest stays", c.without_resume('A="quiet resume=UUID=1-2 splash"\nB="resume=/dev/sda3 resume_offset=12"\nC="noresume"\n'),
      'A="quiet splash"\nB=""\nC="noresume"\n')
print("All good." if not bad else f"{bad} failed.")
sys.exit(bool(bad))

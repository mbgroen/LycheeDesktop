"""Starts Backup with pretend disks, for the pictures in the documentation. Used on the Pi by tools/docs-shots.sh:

    python3 docs-backup.py <lychee folder> home|system|choose|none

choose: no disk chosen yet; none: no disk connected (both only for tools/look.sh).
"""
import json
import os
import sys

code, page = sys.argv[1:3]
sys.path[:0] = [code + "/apps/backup", code + "/apps/common"]
sys.argv = [code + "/apps/backup/backup.py", "--" + ("system" if page == "system" else "home")]
GB = 1024 ** 3
saved = os.environ["HOME"] + "/.config/lychee/backup.json"
os.makedirs(os.path.dirname(saved), exist_ok=True)
with open(saved, "w") as f:
    json.dump({} if page == "choose" else {"drive": "sdb1", "label": "Backup (500.0 GB)", "last": "2026-12-20T20:00:00+01:00"}, f)


def disk(name, tran, maker, model, size, label, fstype, mount=None):
    return {"name": name, "path": "/dev/" + name, "type": "disk", "tran": tran, "vendor": maker, "model": model, "disk-seq": 1,
            "size": size, "ro": False, "mountpoints": [None], "children": [
                {"name": name + "1", "path": f"/dev/{name}1", "type": "part", "label": label, "fstype": fstype, "size": size,
                 "uuid": name + "1", "mountpoint": mount, "mountpoints": [mount]}]}


LSBLK = json.dumps({"blockdevices": [
    disk("mmcblk0", "mmc", None, None, 64 * GB, "rootfs", "ext4", "/"),
    disk("sdb", "usb", "Example", "Portable SSD", 500 * GB, "Backup", "ext4", "/media/pi/Backup"),
    disk("sda", "usb", "Example", "USB stick", 32 * GB, "HOLIDAY", "exfat", "/media/pi/HOLIDAY"),
    disk("sdc", "usb", "Example", "Little stick", 8 * GB, "MUSIC", "vfat")][:1 if page == "none" else None]})

import disks     # noqa: E402
import backup    # noqa: E402
disks.run = lambda *a, **k: LSBLK if a[0] == "lsblk" else "/dev/mmcblk01" if a[0] == "findmnt" else ""
backup.can_copy = lambda: {"problem": "", "need": 18 * GB}


class PretendHome(backup.HomeFolder):
    def _ask(self):
        self._asked, self._info = "sdb1", {"free": 364 * GB, "size": 500 * GB, "last": "2026-12-20T20:00:00+01:00"}
        self.changed.emit()


backup.HomeFolder = PretendHome
if page == "system":         # with the first disk chosen
    from PySide6.QtCore import QObject, QTimer
    load = backup.load_window

    def load_and_choose(*args):
        engine = load(*args)

        def choose():
            page = engine.rootObjects()[0].findChild(QObject, "loader").property("item")
            page.setProperty("target", "/dev/sdb 1")
        QTimer.singleShot(1500, choose)
        return engine

    backup.load_window = load_and_choose
backup.main()

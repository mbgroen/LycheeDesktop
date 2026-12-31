"""Starts the app Drives with pretend disks: for the pictures in the documentation
(tools/docs-shots.sh) and for tools/drives-pages-test.sh. Nothing real is touched.

    python3 pretend.py <lychee folder> [device to show, such as /dev/sda [format|details|check|encrypt|locked|ejected|image|writing|parts|add|resize|remove]]
"""
import json
import sys
import time

code = sys.argv[1]
sys.path[:0] = [code + "/apps/drives", code + "/apps/common"]
show = sys.argv[2] if len(sys.argv) > 2 else "/dev/sdb"
form = {"format", "encrypt"} & set(sys.argv[3:])      # with the form to format it open
encrypt = "encrypt" in sys.argv[3:]  # to be made with a password
locked = "locked" in sys.argv[3:]    # the drive is an encrypted one
details = "details" in sys.argv[3:]
checked = "check" in sys.argv[3:]    # after a check that found errors
asked_for = sys.argv[3:]
sys.argv = [code + "/apps/drives/drives.py"]     # its help is next to it
import disks      # noqa: E402
import drives     # noqa: E402
import ejected    # noqa: E402
import udisks     # noqa: E402

GB = 1024 ** 3


def part(name, label, fstype, size, used=None, mount=None):
    return {"name": name, "path": "/dev/" + name, "label": label, "fstype": fstype, "size": size, "uuid": name, "type": "part",
            "fsused": used, "fsavail": None if used is None else size - used, "mountpoint": mount, "mountpoints": [mount]}


def disk(name, tran, maker, model, size, *parts):
    return {"name": name, "path": "/dev/" + name, "type": "disk", "tran": tran, "vendor": maker, "model": model, "disk-seq": 1,
            "size": size, "ro": False, "rota": False, "mountpoints": [None], "children": list(parts)}


DISKS = [
    disk("mmcblk0", "mmc", None, None, 64 * GB, part("mmcblk0p1", "bootfs", "vfat", GB // 2, GB // 12, "/boot/firmware"),
         part("mmcblk0p2", "rootfs", "ext4", 63 * GB, 14 * GB, "/")),
    disk("sda", "usb", "Example", "USB stick", 32 * GB, part("sda1", "HOLIDAY", "exfat", 32 * GB, 13 * GB, "/media/pi/HOLIDAY")),
    disk("sdb", "usb", "Example", "Portable SSD", 500 * GB, part("sdb1", "Backup", "ext4", 380 * GB, 136 * GB, "/media/pi/Backup"),
         part("sdb2", "Photos", "exfat", 120 * GB, 81 * GB, "/media/pi/Photos")),
    disk("nvme0n1", "nvme", None, "Example NVMe 1TB", 1000 * GB, part("nvme0n1p1", None, "vfat", GB // 4),
         part("nvme0n1p2", "Data", "ext4", 980 * GB), part("nvme0n1p3", None, "swap", 19 * GB)),
    disk("sdc", "sata", "ATA", "Example SSD 250GB", 250 * GB, part("sdc1", "Archive", "ext4", 250 * GB))]


class Pretend:
    slow = 0             # seconds that eject, rename and format take
    problem = ""         # the DriveError the next action gives
    free = ["/dev/sda", "/dev/sdb", "/dev/sdc"]     # sdc is built in
    log = []
    states = {}          # what a check finds: {"/sda1": "errors"}; the others are good
    secret = "lychee123"     # opens the encrypted drives
    pace = 0             # seconds for each step of writing an image
    mends = True         # repairing works

    def objects(self):
        return {}

    def watch(self, changed):
        Pretend.changed = changed

    def can_format(self):
        return ["exfat", "vfat", "ext4"]

    def can_encrypt(self):
        return True

    def find(self, drive_id):
        return next(d for d in self.drives() if d["id"] == drive_id)

    def write_image(self, drive_id, image, progress, stopped):
        dev = self._do("write", drive_id, image.name)
        for step in ("write", "compare"):
            for n in range(1, 11):
                progress(step, n / 10)
                time.sleep(self.pace)
                if stopped():
                    raise udisks.DriveError("stopped")
        dev["children"] = [part(dev["name"] + "1", "bootfs", "vfat", GB // 2), part(dev["name"] + "2", "rootfs", "ext4", 3 * GB)]

    def health(self, _objects=None):
        return {"/dev/sdb": {"bad": False, "celsius": 34, "hours": 1240}, "/dev/nvme0n1": {"bad": True, "celsius": 51, "hours": 40210}}

    def drives(self, _objects=None):
        return [{"id": d["path"] + "|1", "drive": d["path"], "device": d["path"], "model": d["model"], "card": False, "internal": d["name"] == "sdc", "size": d["size"], "readOnly": False, "layout": self.layout(d),
                 "volumes": [{"inside": "/outer" if p.get("secret") and p["fstype"] != "crypto_LUKS" else "", "path": "/" + p["name"], "device": p["path"], "label": p["label"] or "", "fstype": p["fstype"],
                              "size": p["size"], "free": p["fsavail"] if p["fsavail"] is not None else -1,
                              "mount": p["mountpoint"] or "", "mounts": 1, "locked": p["fstype"] == "crypto_LUKS"} for p in d["children"]]}
                for d in DISKS if d["path"] in self.free]

    old = ""             # why the partitions cannot be changed

    @staticmethod
    def layout(dev):
        """Its partitions one after another, unless one says where it is"""
        at, parts, free = 0, [], []
        for p in sorted(dev["children"], key=lambda p: p.get("offset", -1)):
            p.setdefault("offset", at)
            if p["offset"] > at:
                free.append({"offset": at, "size": p["offset"] - at})
            parts.append({"path": "/" + p["name"], "key": f"/{p['name']}|{p['offset']}|{p['size']}", "offset": p["offset"], "size": p["size"]})
            at = p["offset"] + p["size"]
        if dev["size"] > at:
            free.append({"offset": at, "size": dev["size"] - at})
        return {"why": Pretend.old, "full": len(parts) >= 4, "parts": parts, "free": free}

    def _piece(self, drive_id, key):
        dev = next(d for d in DISKS if d["path"] + "|1" == drive_id)
        return dev, next(p for p in dev["children"] if f"/{p['name']}|{p['offset']}|{p['size']}" == key)

    def limits(self, drive_id, key):
        self._do("look", drive_id, key)
        dev, p = self._piece(drive_id, key)
        behind = next((f["size"] for f in self.layout(dev)["free"] if f["offset"] == p["offset"] + p["size"]), 0)
        return {"min": min(p["size"], (p["fsused"] or 0) + GB), "max": p["size"] + behind, "now": p["size"]}

    def add_partition(self, drive_id, offset, size, fstype, name):
        name = udisks.check_name(fstype, name)
        dev = self._do("add", drive_id, offset, size, fstype, name)
        dev["children"].append({**part(f"{dev['name']}{len(dev['children']) + 5}", name, fstype, size, 0, "/media/pi/" + name), "offset": offset})
        return "/media/pi/" + name

    def remove_partition(self, drive_id, key):
        dev, p = self._piece(drive_id, key)
        self._do("remove", drive_id, key)
        dev["children"].remove(p)

    def resize_partition(self, drive_id, key, size):
        _dev, p = self._piece(drive_id, key)
        self._do("resize", drive_id, key, size)
        p.update(size=size, fsavail=size - (p["fsused"] or 0))

    def _do(self, *what):
        time.sleep(self.slow)
        if self.problem:
            code, Pretend.problem = self.problem, ""
            raise udisks.DriveError(code)
        self.log.append(what)
        return next(d for d in DISKS if d["path"] + "|1" == what[1])

    def mount(self, volume):
        return next(p["mountpoint"] for d in DISKS for p in d["children"] if "/" + p["name"] == volume)

    def eject(self, drive_id):
        dev = self._do("eject", drive_id)
        ejected.remember(self.find(drive_id), "usb3-port1")
        DISKS.remove(dev)
        Pretend.out = dev

    out = None           # the drive that was ejected; None: somebody took it out

    def came_back(self, _entry):
        return True

    @staticmethod
    def again(port):
        Pretend.log.append(("again", port))
        time.sleep(Pretend.slow)
        if Pretend.out is None:
            raise udisks.DriveError("gone")
        DISKS.insert(1, Pretend.out)
        Pretend.out = None

    def rename(self, drive_id, volume, name):
        found = next(p for d in DISKS for p in d["children"] if "/" + p["name"] == volume)
        name = udisks.check_name(found["fstype"], name)
        self._do("rename", drive_id, volume, name)
        found["label"] = name

    def check(self, drive_id):
        return [{"path": "/" + p["name"], "state": self.states.get("/" + p["name"], "good"),
                 "repair": self.states.get("/" + p["name"]) in ("errors", "unsure") and p["fstype"] != "btrfs"}
                for p in self._do("check", drive_id)["children"]]

    def repair(self, drive_id, volume):
        self._do("repair", drive_id, volume)
        return self.mends

    def unlock(self, drive_id, volume, secret):
        dev = self._do("unlock", drive_id, volume)
        if secret != self.secret:
            raise udisks.DriveError("password")
        found = next(p for p in dev["children"] if "/" + p["name"] == volume)
        found.update(part(found["name"], "Diary", "ext4", found["size"], found["size"] // 5, "/media/pi/Diary"), secret=True)
        return found["mountpoint"]

    def lock(self, drive_id, volume):
        found = next(p for p in self._do("lock", drive_id, volume)["children"] if "/" + p["name"] == volume)
        found.update(part(found["name"], None, "crypto_LUKS", found["size"]), secret=True)

    def format_drive(self, drive_id, fstype, name, passphrase=None):
        name = udisks.check_name(fstype, name)
        dev = self._do("format", drive_id, fstype, name, *([passphrase] if passphrase else []))
        dev["children"] = [part(dev["name"] + "1", name, fstype, dev["size"], 0, "/media/pi/" + name)]
        dev["children"][0]["secret"] = bool(passphrase)


class PretendImage:
    """What the file window chose: its name says what is wrong with it."""
    pace = 0

    def __init__(self, path):
        self.name, self.size = path.split("/")[-1], 3 * GB
        if self.name in ("notimage", "toobig", "damaged"):
            raise udisks.DriveError(self.name)

    def on_drive(self, _drive):
        return self.name == "ondrive"

    def prepare(self, _limit, progress, stopped):
        for n in range(1, 11):
            progress(n / 10)
            time.sleep(self.pace)
            if stopped():
                raise udisks.DriveError("stopped")
        return self


drives.Image = PretendImage
drives.UDisks = Pretend
drives.connect_again = Pretend.again
ejected._empty = lambda _port: True
drives.can_rename = lambda fstype: fstype in udisks.NAMES
disks.run = lambda *a, **k: json.dumps({"blockdevices": DISKS}) if a[0] == "lsblk" else "/dev/mmcblk0p2" if a[0] == "findmnt" else ""

if __name__ == "__main__":
    from PySide6.QtCore import QObject, QTimer
    if {"parts", "add", "resize", "remove"} & set(asked_for):
        next(d for d in DISKS if d["path"] == show)["children"][-1].update(size=80 * GB, fsused=51 * GB, fsavail=29 * GB)     # some empty space
    load = drives.load_window

    def load_and_choose(*args):
        engine = load(*args)
        engine.rootObjects()[0].setProperty("device", show)
        if locked:
            next(d for d in DISKS if d["path"] == show)["children"][0].update(label=None, fstype="crypto_LUKS", fsused=None, fsavail=None, mountpoint=None)
        if encrypt:
            QTimer.singleShot(2000, lambda: engine.rootObjects()[0].findChild(QObject, "page").setProperty("encrypting", True))
        for name, asked in (("formatting", form), ("details", details)):
            if asked:
                QTimer.singleShot(1500, lambda n=name: engine.rootObjects()[0].findChild(QObject, "page").setProperty(n, True))
        if {"image", "writing"} & set(asked_for):
            model = engine._context["drives"]
            model._window_of, Pretend.pace = show + "|1", 0.6
            QTimer.singleShot(1500, lambda: model._chosen("/home/pi/Downloads/lychee-desktop-arm64.img.zst"))
            if "writing" in asked_for:
                QTimer.singleShot(2500, lambda: model.writeImage(show + "|1"))
        if {"parts", "add", "resize", "remove"} & set(asked_for):
            what = asked_for[0]
            def ask():
                card = next(c for c in engine.rootObjects()[0].findChildren(QObject) if c.metaObject().className().startswith("PartitionsCard"))
                piece = next(p for p in engine._context["drives"].property("disks") if p["device"] == show)["layout"]["pieces"][-1 if what == "add" else 0]
                card.setProperty("where", piece["offset"])
                if what == "resize":
                    engine._context["drives"].lookPartition(show + "|1", piece["key"])
                elif what != "parts":
                    card.setProperty("what", what)
            QTimer.singleShot(1500, lambda: engine.rootObjects()[0].findChild(QObject, "page").setProperty("parting", True))
            QTimer.singleShot(2000, ask)
        if "ejected" in asked_for:
            QTimer.singleShot(1500, lambda: engine._context["drives"].eject(show + "|1"))
        if checked:
            Pretend.states = {"/sda1": "errors", "/sdb2": "errors"}
            QTimer.singleShot(1500, lambda: engine._context["drives"].check(show + "|1"))
        return engine

    drives.load_window = load_and_choose
    sys.exit(drives.main())

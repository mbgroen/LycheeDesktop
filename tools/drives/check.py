"""Run as root by tools/drives-test.sh: python3 check.py <folder with udisks.py>
Checking and repairing file systems, also really damaged ones."""
import hashlib, os, subprocess, sys, tempfile, time
os.environ["XDG_RUNTIME_DIR"] = tempfile.mkdtemp()
sys.path.insert(0, sys.argv[1])
import udisks
from udisks import DriveError, UDisks

bad = 0
def check(what, ok):
    global bad
    bad += not ok
    print("ok  " if ok else "FAIL", what, flush=True)
def refused(code, job):
    try:
        print("     got:", job())
    except DriveError as e:
        return e.code == code or print("     got:", e.code, e.text)
    return False
def sh(*a, **k):
    return subprocess.run(a, capture_output=True, text=True, check=True, **k).stdout.strip()

asked = []
class Listening(UDisks):
    """Remembers what was asked of UDisks, and can do something right after it."""
    after = {}
    def call(self, path, interface, method, *rest):
        asked.append(method)
        try:
            return super().call(path, interface, method, *rest)
        finally:
            if method in self.after:
                self.after.pop(method)()

u = Listening()
image = tempfile.NamedTemporaryFile(dir="/var/tmp", suffix=".img")
image.truncate(400 * 1000 ** 2)
loop = sh("losetup", "-P", "-f", "--show", image.name)
os.environ["LYCHEE_DRIVES_TEST"] = loop
one = loop + "p1"
mine = lambda: next((d for d in u.drives() if d["device"] == loop), None)
volume = lambda: mine()["volumes"][0]
found = lambda: [(p["state"], p["repair"]) for p in u.check(mine()["id"])]
def contents():
    return hashlib.sha256(open(one, "rb").read()).hexdigest()
def damage(fstype):
    if fstype == "ext4":
        sh("debugfs", "-w", "-R", "freeb 2000 50", one)          # in use, but marked as free
    elif fstype == "vfat":
        with open(one, "r+b") as f:                               # one of the two tables differs
            f.seek(int.from_bytes(open(one, "rb").read(16)[14:16], "little") * 512 + 400)
            f.write(os.urandom(64))
    elif fstype == "exfat":                                       # the list of used clusters says: all free
        with open(one, "r+b") as f:
            boot = f.read(512)
            f.seek(int.from_bytes(boot[88:92], "little") * 512)
            f.write(bytes(64))
    sh("sync")

for _n in range(50):                 # UDisks has to notice it first
    if mine():
        break
    time.sleep(0.1)
try:
    sh("udevadm", "settle")
    for fstype in ("exfat", "vfat", "ext4"):
        folder = u.format_drive(mine()["id"], fstype, "Test")
        with open(folder + "/file", "w") as f:
            f.write("hello")
            f.flush()
            check(f"{fstype}: not checked while a file is open", refused("busy", lambda: u.check(mine()["id"])))
            check(f"{fstype}: not repaired while a file is open", refused("busy", lambda: u.repair(mine()["id"], volume()["path"])))
        check(f"{fstype}: no errors, and open again with the file on it",
              found() == [("good", False)] and open(volume()["mount"] + "/file").read() == "hello")
        u._release(mine())
        before = contents()
        check(f"{fstype}: a check of a closed drive changes nothing, and it stays closed",
              found() == [("good", False)] and contents() == before and volume()["mount"] == "")
        damage(fstype)
        before = contents()
        check(f"{fstype}: damage is found, and still nothing changed", found() in ([("errors", True)], [("unsure", True)]) and contents() == before)
        check(f"{fstype}: repaired", u.repair(mine()["id"], volume()["path"]) is True)
        check(f"{fstype}: and then without errors", found() == [("good", False)])
        check(f"{fstype}: the file is still there", open(u.mount(volume()["path"]) + "/file").read() == "hello")

    # what must never happen (ext4 is on it, and open)
    v = volume()["path"]
    check("another drive in its place: not checked", refused("changed", lambda: u.check(mine()["id"] + "0")))
    check("another drive in its place: not repaired", refused("changed", lambda: u.repair(mine()["id"] + "0", v)))
    check("a partition of another disk: not repaired",
          refused("changed", lambda: u.repair(mine()["id"], "/org/freedesktop/UDisks2/block_devices/sda1")))
    for method, job in (("Check", lambda: u.check(mine()["id"])), ("Repair", lambda: u.repair(mine()["id"], v))):
        asked.clear()
        u.after["Unmount"] = lambda: UDisks().call(v, udisks.FILESYSTEM, "Mount", udisks.NOTHING)
        check(f"opened by another program at the last moment: no {method}", refused("busy", job) and method not in asked)
    spot, old = tempfile.mkdtemp(), mine()["id"]
    u._release(mine())
    sh("mount", one, spot)
    asked.clear()
    check("mounted by the system: not checked", refused("changed", lambda: u.check(old)))
    check("mounted by the system: not repaired", refused("changed", lambda: u.repair(old, v)))
    check("and UDisks was not even asked", not {"Check", "Repair", "Unmount"} & set(asked))
    sh("umount", spot)
    u.after["Unmount"] = lambda: sh("mount", one, spot)
    u.mount(v)
    asked.clear()
    check("mounted by the system at the last moment: not repaired", refused("changed", lambda: u.repair(mine()["id"], v)) and "Repair" not in asked)
    sh("umount", spot)

    sh("blockdev", "--setro", loop, one)
    sh("udevadm", "trigger", "--settle", loop, one)
    time.sleep(0.5)
    check("a drive that cannot be written to: checked, not repaired",
          mine()["readOnly"] and found()[0][0] == "good" and refused("readonly", lambda: u.repair(mine()["id"], v)))
    sh("blockdev", "--setrw", loop, one)
    sh("udevadm", "trigger", "--settle", loop, one)
    time.sleep(0.5)

    for fstype, make, wanted in (("ntfs", ["mkfs.ntfs", "-Fq"], "unknown"), ("btrfs", ["mkfs.btrfs", "-qf"], "good"), ("xfs", ["mkfs.xfs", "-fq"], "good")):
        sh(*make, one)
        sh("udevadm", "trigger", "--settle", one)
        time.sleep(0.5)
        check(f"{fstype}: {wanted}", volume()["fstype"] == fstype and found() == [(wanted, False)])
        if fstype != "xfs":
            asked.clear()
            check(f"{fstype}: never repaired", refused("other", lambda: u.repair(mine()["id"], volume()["path"])) and "Repair" not in asked)
    check("no flag left behind", not udisks.formatting_flag().exists())
finally:
    subprocess.run(f"umount {one}; losetup -d {loop}", shell=True, stderr=subprocess.DEVNULL)
print("All good." if not bad else f"{bad} failed.")
sys.exit(bool(bad))

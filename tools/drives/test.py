"""Run as root by tools/drives-test.sh: python3 test.py <folder with udisks.py>"""
import os, subprocess, sys, tempfile, time
os.environ["XDG_RUNTIME_DIR"] = tempfile.mkdtemp()
sys.path.insert(0, sys.argv[1])
import udisks
from udisks import DriveError, UDisks, can_rename

bad = 0
def check(what, ok):
    global bad
    bad += not ok
    print("ok  " if ok else "FAIL", what)
def refused(code, job):
    try:
        job()
    except DriveError as e:
        return e.code == code or print("     got:", e.code, e.text)
    return False
def sh(*a):
    return subprocess.run(a, capture_output=True, text=True, check=True).stdout.strip()

u = UDisks()
root = sh("findmnt", "-no", "SOURCE", "/")
if root.startswith("/dev/"):      # not in a container
    disk = "/dev/" + (sh("lsblk", "-no", "PKNAME", root) or os.path.basename(root))
    check("the system drive " + disk + " is not listed", disk not in [d["device"] for d in u.drives()])
    check("the system drive is known as in use", disk not in udisks.free_disks() and root not in udisks.free_disks())

image = tempfile.NamedTemporaryFile(dir="/var/tmp", suffix=".img")
image.truncate(300 * 1000 ** 2)
loop = sh("losetup", "-P", "-f", "--show", image.name)
os.environ["LYCHEE_DRIVES_TEST"] = loop
mine = lambda: next((d for d in u.drives() if d["device"] == loop), None)
for _n in range(50):                 # UDisks has to notice it first
    if mine():
        break
    time.sleep(0.1)
try:
    sh("udevadm", "settle")
    check("the empty test drive is listed", mine() is not None)
    for fstype, name, label in (("exfat", "Test één", "Test één"), ("vfat", "stick", "STICK"), ("ext4", "Backup", "Backup")):
        folder = u.format_drive(mine()["id"], fstype, name)
        v = mine()["volumes"]
        check(f"{fstype}: one volume, {label}, in {folder}",
              len(v) == 1 and (v[0]["fstype"], v[0]["label"], v[0]["mount"]) == (fstype, label, folder))
        check(f"{fstype}: its name can be changed", can_rename(fstype))
        with open(folder + "/file", "w") as f:
            f.write("hello")
            f.flush()
            check(f"{fstype}: not ejected while a file is open", refused("busy", lambda: u.eject(mine()["id"])))
            check(f"{fstype}: no other name while a file is open", refused("busy", lambda: u.rename(mine()["id"], v[0]["path"], "x")))
            check(f"{fstype}: not formatted while a file is open", refused("busy", lambda: u.format_drive(mine()["id"], fstype, "x")))
        check(f"{fstype}: the file is still there", open(folder + "/file").read() == "hello")
        new = {"exfat": "Vakantie éé", "vfat": "foto", "ext4": "Films 2026"}[fstype]
        u.rename(mine()["id"], v[0]["path"], new)
        w = mine()["volumes"][0]
        check(f"{fstype}: renamed, in {w['mount']}, with the file still on it",
              w["label"] == (new.upper() if fstype == "vfat" else new) and w["mount"].endswith("/" + w["label"])
              and open(w["mount"] + "/file").read() == "hello")
        folder = w["mount"]
        u.eject(mine()["id"])
        check(f"{fstype}: ejected", not os.path.ismount(folder) and not mine()["volumes"][0]["mount"])
        u.rename(mine()["id"], v[0]["path"], "x")
        check(f"{fstype}: renamed while closed: stays closed", (mine()["volumes"][0]["label"].lower(), mine()["volumes"][0]["mount"]) == ("x", ""))
    check("another drive in its place is refused", refused("changed", lambda: u.format_drive(mine()["id"] + "0", "ext4", "x")))
    check("a wrong name is refused", refused("name", lambda: u.format_drive(mine()["id"], "vfat", "a/b")))
    check("exFAT: a name that is too long is refused before anything is erased",
          refused("name", lambda: u.format_drive(mine()["id"], "exfat", "x" * 12)) and mine()["volumes"][0]["label"] == "x")
    check("a name that is too long is refused", refused("name", lambda: u.rename(mine()["id"], v[0]["path"], "x" * 17)))
    check("no other name for another drive in its place", refused("changed", lambda: u.rename(mine()["id"] + "0", v[0]["path"], "x")))
    check("no other name for a partition of another disk", refused("changed", lambda: u.rename(mine()["id"], "/org/freedesktop/UDisks2/block_devices/sda1", "x")))
    old, spot = mine()["id"], tempfile.mkdtemp()
    sh("mount", loop + "p1", spot)
    check("mounted by the system: not listed", mine() is None)
    check("mounted by the system: no other name", refused("changed", lambda: u.rename(old, v[0]["path"], "x")))
    check("mounted by the system: not formatted", refused("changed", lambda: u.format_drive(old, "ext4", "x")))
    sh("umount", spot)
    check("no flag left behind", not udisks.formatting_flag().exists())
finally:
    subprocess.run("umount " + loop + "p1; losetup -d " + loop, shell=True, stderr=subprocess.DEVNULL)
print("All good." if not bad else f"{bad} failed.")
sys.exit(bool(bad))

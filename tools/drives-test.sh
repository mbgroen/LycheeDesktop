#!/usr/bin/env bash
# Tests ejecting and formatting (apps/common/udisks.py) on the test Pi, on a file
# of 300 MB that acts as a drive: no real drive is touched. Uses ~/lychee on the
# Pi, so run tools/to-pi.sh first. Making such a drive needs root, so sudo asks
# for your password on the Pi: run it in a terminal.
#
#   tools/drives-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"

cat > "${TMPDIR:-/tmp}/lychee-drives-inner.py" <<'EOF2'
import os, subprocess, sys, tempfile
os.environ["XDG_RUNTIME_DIR"] = tempfile.mkdtemp()
sys.path.insert(0, sys.argv[1])
import udisks
from udisks import DriveError, UDisks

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

root = sh("findmnt", "-no", "SOURCE", "/")
disk = "/dev/" + (sh("lsblk", "-no", "PKNAME", root) or os.path.basename(root))
u = UDisks()
check("the system drive " + disk + " is not listed", disk not in [d["device"] for d in u.drives()])

check("the system drive is known as in use", disk not in udisks.free_disks() and root not in udisks.free_disks())

image = tempfile.NamedTemporaryFile(dir="/var/tmp", suffix=".img")
image.truncate(300 * 1000 ** 2)
loop = sh("losetup", "-P", "-f", "--show", image.name)
os.environ["LYCHEE_DRIVES_TEST"] = loop
mine = lambda: next((d for d in u.drives() if d["device"] == loop), None)
try:
    sh("udevadm", "settle")
    check("the empty test drive is listed", mine() is not None)
    for fstype, name, label in (("exfat", "Test één", "Test één"), ("vfat", "stick", "STICK"), ("ext4", "Backup", "Backup")):
        folder = u.format_drive(mine()["id"], fstype, name)
        v = mine()["volumes"]
        check(f"{fstype}: one volume, {label}, in {folder}",
              len(v) == 1 and (v[0]["fstype"], v[0]["label"], v[0]["mount"]) == (fstype, label, folder))
        with open(folder + "/file", "w") as f:
            f.write("hello")
            f.flush()
            check(f"{fstype}: not ejected while a file is open", refused("busy", lambda: u.eject(mine()["id"])))
            check(f"{fstype}: not formatted while a file is open", refused("busy", lambda: u.format_drive(mine()["id"], fstype, "x")))
        check(f"{fstype}: the file is still there", open(folder + "/file").read() == "hello")
        u.eject(mine()["id"])
        check(f"{fstype}: ejected", not os.path.ismount(folder) and not mine()["volumes"][0]["mount"])
    check("another drive in its place is refused", refused("changed", lambda: u.format_drive(mine()["id"] + "0", "ext4", "x")))
    check("a wrong name is refused", refused("name", lambda: u.format_drive(mine()["id"], "vfat", "a/b")))
    old, spot = mine()["id"], tempfile.mkdtemp()
    sh("mount", loop + "p1", spot)
    check("mounted by the system: not listed", mine() is None)
    check("mounted by the system: not formatted", refused("changed", lambda: u.format_drive(old, "ext4", "x")))
    sh("umount", spot)
    check("no flag left behind", not udisks.formatting_flag().exists())
finally:
    subprocess.run("umount " + loop + "p1; losetup -d " + loop, shell=True, stderr=subprocess.DEVNULL)
print("All good." if not bad else f"{bad} failed.")
sys.exit(bool(bad))
EOF2
scp -q "${SSH_OPTS[@]}" "${TMPDIR:-/tmp}/lychee-drives-inner.py" "$PI:/tmp/lychee-drives-inner.py"
ssh -t "${SSH_OPTS[@]}" "$PI" 'sudo python3 -B /tmp/lychee-drives-inner.py "$HOME/lychee/apps/common"; code=$?; rm -f /tmp/lychee-drives-inner.py; exit $code'

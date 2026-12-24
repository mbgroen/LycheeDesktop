"""Run as root by tools/drives-test.sh disk: python3 disk.py <folder with udisks.py> <model> <size in GB>

Really formats and renames one empty USB disk. It stops before touching anything when the
model or size differ, when more than one disk fits, or when there is a file on it."""
import os, subprocess, sys, time

# The formatting flag must be where the desktop of the user looks, or it opens the disk meanwhile
os.environ["XDG_RUNTIME_DIR"] = "/run/user/" + os.environ["SUDO_UID"]
folder, model, size = sys.argv[1], sys.argv[2], float(sys.argv[3])
sys.path.insert(0, folder)
from udisks import DriveError, UDisks

u = UDisks()
bad = 0


def check(what, ok):
    global bad
    bad += not ok
    print("ok  " if ok else "FAIL", what, flush=True)


def sh(*command):
    return subprocess.run(command, capture_output=True, text=True, check=True).stdout.strip()


def the_disk():
    """The one disk that is meant; looked up and compared again before every action."""
    fits = [d for d in u.drives() if d["model"].split()[-1:] == [model] and abs(d["size"] / 1000 ** 3 - size) < 1]
    if len(fits) != 1:
        sys.exit(f"Stopped: {len(fits)} disks are a {model} of {size:g} GB.")
    disk = fits[0]
    if sh("lsblk", "-dno", "TRAN,MODEL", disk["device"]).split() != ["usb", model]:
        sys.exit("Stopped: lsblk does not call it a USB disk of this model.")
    return disk


def files(disk):
    """Everything on it, so nothing unexpected is erased."""
    found = []
    for volume in disk["volumes"]:
        if volume["locked"]:
            sys.exit("Stopped: a part of it is locked, so what is on it is unknown.")
        place = u.mount(volume["path"])
        found += [os.path.join(place, name) for name in os.listdir(place) if name != "lost+found"]
    return found


disk = the_disk()
parts = [p for p in sh("lsblk", "-nro", "PATH,TYPE", disk["device"]).splitlines() if p.endswith(" part")]
if len(parts) != len(disk["volumes"]):
    sys.exit("Stopped: it has a part whose contents cannot be read.")
there = files(disk)
if there:
    sys.exit("Stopped: it is not empty: " + ", ".join(there[:10]))
print(f"     {disk['model']}, {disk['size'] / 1000 ** 3:.0f} GB, {disk['device']}: empty", flush=True)
print("     health:", u.health().get(disk["device"], "not told"), flush=True)

# The last one leaves it as it was: exFAT, called "Externe HDD"
for fstype, name, new in (("ext4", "Backup", "Films 2026"), ("vfat", "stick", "FOTO"), ("exfat", "Test één", "Externe HDD")):
    started = time.monotonic()
    try:
        place = u.format_drive(the_disk()["id"], fstype, name)
        took = time.monotonic() - started
        volumes = the_disk()["volumes"]
        check(f"{fstype}: formatted in {took:.0f} seconds, one part, {volumes[0]['label']}, "
              f"{volumes[0]['size'] / 1000 ** 3:.0f} GB",
              len(volumes) == 1 and volumes[0]["fstype"] == fstype and volumes[0]["mount"] == place
              and volumes[0]["label"].lower() == name.lower() and volumes[0]["size"] > disk["size"] * 0.9)
        data = os.urandom(20 * 1000 ** 2)
        with open(place + "/file", "wb") as f:
            f.write(data)
        u.rename(the_disk()["id"], volumes[0]["path"], new)
        volume = the_disk()["volumes"][0]
        with open(volume["mount"] + "/file", "rb") as f:
            check(f"{fstype}: renamed to {volume['label']}, the file is still the same",
                  volume["label"] == new and f.read() == data)
        os.remove(volume["mount"] + "/file")
    except DriveError as e:
        check(f"{fstype}: {e.code} {e.text}", False)
        break
try:
    u._release(the_disk())            # closed, not ejected: that would switch the disk off
except DriveError as e:
    check(f"closed: {e.code} {e.text}", False)
print("All good." if not bad else f"{bad} wrong.")
sys.exit(bool(bad))

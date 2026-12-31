"""Run as root by tools/drives-test.sh: python3 crypt.py <folder with udisks.py>
Encrypted drives: making, opening and locking them, and where the password does not go."""
import os, subprocess, sys, tempfile, threading, time
os.environ["XDG_RUNTIME_DIR"] = tempfile.mkdtemp()
sys.path.insert(0, sys.argv[1])
import udisks
from udisks import DriveError, UDisks

SECRET, WRONG = "lychee één geheim", "niet het goede wachtwoord"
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
def sh(*a):
    return subprocess.run(a, capture_output=True, text=True, check=True).stdout.strip()

# Looks at every command line and environment all the time
seen, looking = set(), True
def look():
    while looking:
        for p in filter(str.isdigit, os.listdir("/proc")):
            for what in ("cmdline", "environ"):
                try:
                    with open(f"/proc/{p}/{what}", "rb") as f:
                        if any(s.encode() in f.read() for s in (SECRET, WRONG)):
                            seen.add((p, what))
                except OSError:
                    pass
watcher = threading.Thread(target=look)
watcher.start()

u = UDisks()
image = tempfile.NamedTemporaryFile(dir="/var/tmp", suffix=".img")
image.truncate(300 * 1000 ** 2)
loop = sh("losetup", "-P", "-f", "--show", image.name)
os.environ["LYCHEE_DRIVES_TEST"] = loop
mine = lambda: next((d for d in u.drives() if d["device"] == loop), None)
locked = lambda: next(v for v in mine()["volumes"] if v["locked"])
inner = lambda: next((v for v in mine()["volumes"] if v["inside"]), None)
unlock = lambda secret: u.unlock(mine()["id"], locked()["path"], secret)
lock = lambda: u.lock(mine()["id"], inner()["path"])
for _n in range(50):                 # UDisks has to notice it first
    if mine():
        break
    time.sleep(0.1)
try:
    sh("udevadm", "settle")
    check("this UDisks can encrypt", u.can_encrypt())
    plain = u.format_drive(mine()["id"], "ext4", "Before")
    open(plain + "/file", "w").close()
    for what, code, fstype, secret in (("a short password", "weak", "ext4", "1234567"), ("no password", "weak", "ext4", ""),
                                       ("a line end in it", "weak", "ext4", "12345678\n"), ("exFAT", "other", "exfat", SECRET)):
        check(f"{what}: refused before anything is erased",
              refused(code, lambda: u.format_drive(mine()["id"], fstype, "x", secret)) and os.path.exists(plain + "/file"))
    check("a drive that is not encrypted: no password and no lock", refused("changed", lambda: u.unlock(mine()["id"], mine()["volumes"][0]["path"], SECRET))
          and refused("changed", lambda: u.lock(mine()["id"], mine()["volumes"][0]["path"])))

    folder = u.format_drive(mine()["id"], "ext4", "Geheim", SECRET)
    check("made, and open", os.path.ismount(folder) and folder.endswith("/Geheim") and sh("lsblk", "-no", "TYPE", inner()["device"]) == "crypt")
    header = sh("cryptsetup", "luksDump", loop + "p1")
    check("LUKS2, with argon2id, that makes guessing slow", "Version:       \t2" in header and "argon2id" in header)
    text = "what nobody may read " * 200
    with open(folder + "/file", "w") as f:
        f.write(text)
        f.flush()
        check("not locked while a file is open", refused("busy", lock) and inner() is not None)
        check("not formatted while a file is open", refused("busy", lambda: u.format_drive(mine()["id"], "exfat", "x")))
    check("checked while it is unlocked", [p["state"] for p in u.check(mine()["id"])] == ["good"])
    u.rename(mine()["id"], inner()["path"], "Dagboek")
    check("another name while it is unlocked", inner()["label"] == "Dagboek")
    lock()
    check("locked: nothing of it to see", inner() is None and not os.path.ismount(folder) and [v["fstype"] for v in mine()["volumes"]] == ["crypto_LUKS"])
    sh("sync")
    with open(loop, "rb") as f:
        raw = f.read()
    check("the text and the name cannot be found on the drive", b"nobody may read" not in raw and b"Dagboek" not in raw)
    del raw
    check("locked: not mounted, checked or renamed", refused("changed", lambda: u.mount(locked()["path"]))
          and [p["state"] for p in u.check(mine()["id"])] == ["locked"] and refused("changed", lambda: u.rename(mine()["id"], locked()["path"], "x")))
    check("a wrong password", refused("password", lambda: unlock(WRONG)) and inner() is None)
    check("an empty password", refused("password", lambda: unlock("")) and inner() is None)
    check("another drive in its place", refused("changed", lambda: u.unlock(mine()["id"] + "0", locked()["path"], SECRET)))
    folder = unlock(SECRET)
    check("the right password: open, with the file on it", folder.endswith("/Dagboek") and open(folder + "/file").read() == text)
    check("asked again while it is open: the same folder", unlock(SECRET) == folder)
    u.eject(mine()["id"])
    check("ejecting locks it", inner() is None and not os.path.ismount(folder))

    # in use by the system: neither the drive nor what is in it may be touched
    unlock(SECRET)
    old, outer, path, device = mine()["id"], locked()["path"], inner()["path"], inner()["device"]
    u.call(path, udisks.FILESYSTEM, "Unmount", udisks.NOTHING)
    spot = tempfile.mkdtemp()
    sh("mount", device, spot)
    check("mounted by the system: not listed", mine() is None)
    check("mounted by the system: not locked, opened or formatted", all(refused("changed", job) for job in (
        lambda: u.lock(old, path), lambda: u.unlock(old, outer, SECRET), lambda: u.format_drive(old, "ext4", "x", SECRET))) and os.path.ismount(spot))
    sh("umount", spot)
    u.format_drive(mine()["id"], "exfat", "Again")
    check("formatted without a password again", [(v["fstype"], v["locked"]) for v in mine()["volumes"]] == [("exfat", False)])
    u._release(mine())
    check("no flag left behind", not udisks.formatting_flag().exists())
finally:
    looking = False
    watcher.join()
    subprocess.run(f"umount {loop}p1; for m in $(lsblk -nro NAME,TYPE {loop} | awk '$2==\"crypt\"{{print $1}}'); do umount /dev/mapper/$m; cryptsetup close $m; done; losetup -d {loop}",
                   shell=True, stderr=subprocess.DEVNULL)
with open("/tmp/udisks.log") as f:
    log = f.read()
check("the password was on no command line and in no environment", not seen)
check("and not in the log of UDisks", len(log) > 0 and SECRET not in log and WRONG not in log)
print("All good." if not bad else f"{bad} failed.")
sys.exit(bool(bad))

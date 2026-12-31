"""Run as root by tools/drives-test.sh: python3 parts.py <folder with udisks.py>
Making, removing and resizing partitions, and everything that must be refused."""
import hashlib, os, subprocess, sys, tempfile, time
os.environ["XDG_RUNTIME_DIR"] = tempfile.mkdtemp()
sys.path.insert(0, sys.argv[1])
import udisks
from udisks import MB, DriveError, GLib, UDisks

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

u = UDisks()
file = tempfile.NamedTemporaryFile(dir="/var/tmp", suffix=".img")
file.truncate(1200 * MB)
loop = sh("losetup", "-P", "-f", "--show", file.name)
os.environ["LYCHEE_DRIVES_TEST"] = loop
def mine():
    sh("udevadm", "settle")
    for _n in range(30):
        found = next((d for d in u.drives() if d["device"] == loop), None)
        if found:
            return found
        time.sleep(0.1)
ident = lambda: mine()["id"]
layout = lambda: mine()["layout"]
part = lambda n: layout()["parts"][n]
label = lambda name: next(v for v in mine()["volumes"] if v["label"] == name)
on_disk = lambda: sh("sfdisk", "-d", loop)
def table(kind):
    """A new, empty partition table"""
    u._release(mine())
    u.call(mine()["block"], udisks.BLOCK, "Format", GLib.Variant("(sa{sv})", (kind, {})), udisks.FOREVER)
    u._wait_for(mine()["block"], udisks.TABLE)
def fill(folder, count):
    data = os.urandom(MB) * count
    with open(folder + "/file", "wb") as f:
        f.write(data)
    return hashlib.sha256(data).hexdigest()
def same(name, digest):
    folder = u.mount(label(name)["path"])
    return hashlib.sha256(open(folder + "/file", "rb").read()).hexdigest() == digest
def sound(path):
    """Closed, checked, and opened again"""
    return [r["state"] for r in u.check(ident()) if r["path"] == path] == ["good"]
try:
    mine()
    check("no table: nothing to change", layout()["why"] == "none" and refused("changed", lambda: u.add_partition(ident(), MB, 100 * MB, "ext4", "A")))
    for kind in ("gpt", "dos"):
        print("--", kind)
        table(kind)
        whole = layout()["free"]
        check("empty: one piece of free space", len(whole) == 1 and whole[0]["offset"] == MB and 1197 * MB <= whole[0]["size"] < 1200 * MB)
        folder = u.add_partition(ident(), MB, 400 * MB, "ext4", "One")
        check("made, with its size, and opened", os.path.ismount(folder) and part(0)["size"] == 400 * MB and os.stat(folder).st_uid == os.getuid())
        first = fill(folder, 60)
        rest = layout()["free"][0]
        folder = u.add_partition(ident(), rest["offset"], 200 * MB, "exfat", "Two")
        second = fill(folder, 20)
        check("a second one behind it, while the first is open", [p["size"] for p in layout()["parts"]] == [400 * MB, 200 * MB] and same("One", first))
        rest = layout()["free"][0]
        u.add_partition(ident(), rest["offset"], rest["size"], "vfat", "Three")
        check("the last one takes all that is left", not layout()["free"] and len(layout()["parts"]) == 3)

        # smaller, bigger, with its files
        key = part(0)["key"]
        told = u.limits(ident(), key)
        check("how small and how big it can be", 60 * MB < told["min"] < 200 * MB and told["max"] == told["now"] == 400 * MB)
        u.resize_partition(ident(), key, 200 * MB)
        check("smaller: the partition, the files are there, no errors, open again",
              part(0)["size"] == 200 * MB and bool(label("One")["mount"]) and same("One", first) and sound(part(0)["path"]))
        check("its neighbours did not notice", same("Two", second) and [p["size"] for p in layout()["parts"]][1] == 200 * MB)
        check("the empty space is behind it", layout()["free"] == [{"offset": 201 * MB, "size": 200 * MB}])
        check("the old key is not good any more", refused("changed", lambda: u.resize_partition(ident(), key, 300 * MB)))
        key = part(0)["key"]
        check("as big as the free space allows", u.limits(ident(), key)["max"] == 400 * MB)
        u.resize_partition(ident(), key, 300 * MB)
        check("bigger", part(0)["size"] == 300 * MB and os.statvfs(label("One")["mount"]).f_blocks * os.statvfs(label("One")["mount"]).f_frsize > 270 * MB)
        u.call(label("One")["path"], udisks.FILESYSTEM, "Unmount", udisks.NOTHING)
        u.limits(ident(), part(0)["key"])
        check("looking at a closed one closes it again", not label("One")["mounts"])
        u.resize_partition(ident(), part(0)["key"], 400 * MB)
        check("a closed one, as big as it can: stays closed", part(0)["size"] == 400 * MB and not label("One")["mounts"] and same("One", first) and sound(part(0)["path"]))

        # what must be refused, without a change on the drive
        before = on_disk()
        key, one = part(0)["key"], label("One")
        check("over its neighbour", refused("changed", lambda: u.resize_partition(ident(), key, 450 * MB)))
        check("smaller than its files", refused("small", lambda: u.resize_partition(ident(), key, 64 * MB)))
        check("too small at all", refused("changed", lambda: u.resize_partition(ident(), key, 10 * MB)))
        check("exFAT and FAT32 cannot", all(refused("other", lambda n=n: u.resize_partition(ident(), part(n)["key"], 100 * MB)) for n in (1, 2)))
        folder = u.mount(one["path"])
        with open(folder + "/open", "w"):
            check("not while a file is open", refused("busy", lambda: u.resize_partition(ident(), key, 300 * MB))
                  and refused("busy", lambda: u.remove_partition(ident(), key)))
        check("a new one where there is one", refused("changed", lambda: u.add_partition(ident(), 100 * MB, 100 * MB, "ext4", "X"))
              and refused("changed", lambda: u.add_partition(ident(), MB, 100 * MB, "ext4", "X")))
        check("another drive in its place", refused("changed", lambda: u.remove_partition(ident() + "0", key)) and refused("changed", lambda: u.resize_partition(ident() + "0", key, 300 * MB)))
        check("another partition in its place", refused("changed", lambda: u.remove_partition(ident(), key + "0")))
        close = u.call                       # another program opens it again right after it was closed
        def reopened(path, interface, method, *more):
            out = close(path, interface, method, *more)
            if method == "Unmount":
                close(path, interface, "Mount", udisks.NOTHING)
            return out
        u.call = reopened
        check("opened again meanwhile", refused("busy", lambda: u.remove_partition(ident(), key)) and refused("busy", lambda: u.resize_partition(ident(), key, 300 * MB)))
        u.call = close
        spot = tempfile.mkdtemp()
        old = ident()
        sh("mount", one["device"], spot)
        check("mounted by the system", refused("changed", lambda: u.remove_partition(old, key)) and refused("changed", lambda: u.resize_partition(old, key, 300 * MB))
              and refused("changed", lambda: u.add_partition(old, MB, 100 * MB, "ext4", "X")) and refused("changed", lambda: u.limits(old, key)))
        sh("umount", spot)
        # the file system says it is smaller, but it is not: the partition may not follow
        def lies(path, interface, method, *more):
            return () if (interface, method) == (udisks.FILESYSTEM, "Resize") else close(path, interface, method, *more)
        u.call = lies
        check("a file system that did not become smaller: the partition stays", refused("other", lambda: u.resize_partition(ident(), key, 200 * MB)))
        u.call = close
        check("and all that time nothing changed", on_disk() == before and same("One", first) and same("Two", second))

        # damaged
        u.call(label("One")["path"], udisks.FILESYSTEM, "Unmount", udisks.NOTHING)
        sh("debugfs", "-w", "-R", "clri file", one["device"])
        check("errors on it: refused", refused("errors", lambda: u.resize_partition(ident(), key, 300 * MB)) and on_disk() == before)

        # removing
        u.remove_partition(ident(), part(1)["key"])
        check("the middle one removed: its space is free, the others are there",
              [v["label"] for v in mine()["volumes"]] == ["One", "THREE"] and layout()["free"] == [{"offset": 401 * MB, "size": 200 * MB}])
        u.add_partition(ident(), 401 * MB, 100 * MB, "ext4", "New")
        check("a new one in its place", len(layout()["parts"]) == 3 and bool(label("New")["mount"]))
        if kind == "dos":
            u.remove_partition(ident(), part(0)["key"])          # the damaged one
            u.add_partition(ident(), MB, 400 * MB, "ext4", "One")
            u.add_partition(ident(), 501 * MB, 64 * MB, "ext4", "Four")
            sizes = [p["size"] for p in layout()["parts"]]
            check("four is the most", layout()["full"] and len(sizes) == 4)
            u.resize_partition(ident(), part(0)["key"], 300 * MB)
            check("no fifth", refused("full", lambda: u.add_partition(ident(), 301 * MB, 100 * MB, "ext4", "Five")))
        while layout()["parts"]:
            u.remove_partition(ident(), part(0)["key"])
        check("all removed: one piece again", layout()["free"] == whole and not mine()["volumes"])
        check("never a name that is wrong", refused("name", lambda: u.add_partition(ident(), MB, 100 * MB, "exfat", "a/b")))

    print("-- others")
    u.format_drive(ident(), "ext4", "Safe", "a good password")
    check("an encrypted one cannot change its size", refused("other", lambda: u.resize_partition(ident(), part(0)["key"], 300 * MB)) and refused("other", lambda: u.limits(ident(), part(0)["key"])))
    u.remove_partition(ident(), part(0)["key"])
    check("but an open encrypted one can be removed", not layout()["parts"] and not mine()["opened"])
    sh("sfdisk", "-q", "--wipe", "always", loop, input="label: dos\n2048,200000,83\n204800,,5\n206848,100000,83\n")
    time.sleep(1)
    before = on_disk()
    check("partitions inside another one: only to look at", layout()["why"] == "old" and refused("changed", lambda: u.remove_partition(ident(), part(0)["key"])) and on_disk() == before)
    u.format_drive(ident(), "ext4", "Ro")
    u._release(mine())
    sh("blockdev", "--setro", loop)
    sh("udevadm", "trigger", loop)
    check("read-only", refused("readonly", lambda: u.remove_partition(ident(), part(0)["key"])) and refused("readonly", lambda: u.resize_partition(ident(), part(0)["key"], 300 * MB)))
    sh("blockdev", "--setrw", loop)
    check("no flag left behind", not udisks.formatting_flag().exists())
finally:
    subprocess.run(f"umount {loop}p*; losetup -d {loop}", shell=True, stderr=subprocess.DEVNULL)
print("All good." if not bad else f"{bad} failed.")
sys.exit(bool(bad))

"""Run as root by tools/drives-test.sh: python3 image.py <folder with udisks.py>
Writing an image to a drive: every kind of file, and everything that must be refused."""
import bz2, gzip, hashlib, lzma, os, subprocess, sys, tempfile, time, zipfile
os.environ["XDG_RUNTIME_DIR"] = tempfile.mkdtemp()
sys.path.insert(0, sys.argv[1])
import udisks
from images import Image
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

MB = 1024 ** 2
place = tempfile.mkdtemp(dir="/var/tmp")
at = lambda name: os.path.join(place, name)
# An image with a partition table and a file system with a file, 60 MB and an odd end
raw = at("lychee.img")
with open(raw, "wb") as f:
    f.truncate(60 * MB)
sh("sfdisk", "-q", raw, input="2048,40960,c\n43008,,83\n")
part = sh("losetup", "-f", "--show", "-o", str(MB), "--sizelimit", str(20 * MB), raw)
sh("mkfs.vfat", "-n", "BOOTFS", part)
sh("losetup", "-d", part)
with open(raw, "r+b") as f:
    f.seek(30 * MB)
    f.write(os.urandom(9 * MB))
    f.seek(0, 2)
    f.write(b"the end")
data = open(raw, "rb").read()
wanted = hashlib.sha256(data).hexdigest()
for name, make in (("a.img.xz", lambda: lzma.compress(data, preset=0)), ("a.img.gz", lambda: gzip.compress(data, 1)), ("a.img.bz2", lambda: bz2.compress(data, 1))):
    with open(at(name), "wb") as f:
        f.write(make())
sh("zstd", "-q", "-1", raw, "-o", at("a.img.zst"))
with zipfile.ZipFile(at("a.zip"), "w", zipfile.ZIP_DEFLATED, compresslevel=1) as z:
    z.writestr("readme.txt", "hello")
    z.write(raw, "folder/a.img")

u = UDisks()
file = tempfile.NamedTemporaryFile(dir="/var/tmp", suffix=".img")
file.truncate(200 * MB)
loop = sh("losetup", "-P", "-f", "--show", file.name)
os.environ["LYCHEE_DRIVES_TEST"] = loop
mine = lambda: next((d for d in u.drives() if d["device"] == loop), None)
size = lambda: mine()["size"]
def on_it(count=len(data)):
    with open(loop, "rb") as f:
        os.posix_fadvise(f.fileno(), 0, 0, os.POSIX_FADV_DONTNEED)
        return f.read(count)
for _n in range(50):                 # UDisks has to notice it first
    if mine():
        break
    time.sleep(0.1)
try:
    sh("udevadm", "settle")
    for name in ("lychee.img", "a.img.xz", "a.img.zst", "a.img.gz", "a.img.bz2", "a.zip"):
        folder = u.format_drive(mine()["id"], "ext4", "Old")      # mounted: it is closed first
        steps, looks = [], []
        image = Image(at(name)).prepare(size(), looks.append)
        u.write_image(mine()["id"], image, lambda step, part: steps.append((step, part)))
        check(f"{name}: written, exactly the same", on_it() == data and not os.path.ismount(folder))
        check(f"{name}: the size is known before, and the progress is a line up to the end",
              image.size == len(data) and looks == sorted(looks) and steps == sorted(steps, key=lambda s: (s[0] == "compare", s[1]))
              and steps[-1] == ("compare", 1.0) and ("write", 1.0) in steps)
    sh("udevadm", "settle")
    check("the drive shows what is in the image", [v["label"] for v in mine()["volumes"]] == ["BOOTFS"])

    # files that are no good: found before anything is asked or erased
    def bytes_file(name, content):
        with open(at(name), "wb") as f:
            f.write(content)
        return at(name)
    packed = open(at("a.img.xz"), "rb").read()
    zst = open(at("a.img.zst"), "rb").read()
    for what, code, path in (
            ("a text", "notimage", bytes_file("x.img", b"hello" * 1000)),
            ("an empty file", "notimage", bytes_file("empty.img", b"")),
            ("a packed text", "notimage", bytes_file("x.img.xz", lzma.compress(b"hello" * 1000))),
            ("half a download, xz", "damaged", bytes_file("half.img.xz", packed[:len(packed) // 2])),
            ("half a download, zst", "damaged", bytes_file("half.img.zst", zst[:len(zst) // 2])),
            ("a damaged one", "damaged", bytes_file("bad.img.xz", packed[:-3000] + bytes(1000) + packed[-2000:])),
            ("a folder", "nofile", place), ("a file that is not there", "nofile", at("gone.img")),
            ("a disk", "notimage", loop)):
        check(f"{what}: refused", refused(code, lambda: Image(path).prepare(size())))
    with zipfile.ZipFile(at("two.zip"), "w") as z:
        z.writestr("a.img", data[:MB])
        z.writestr("b.img", data[:MB])
    check("a .zip with two images: refused", refused("notimage", lambda: Image(at("two.zip")).prepare(size())))
    for name in ("lychee.img", "a.img.xz"):
        check(f"{name}: too big for the drive", refused("toobig", lambda: Image(at(name)).prepare(50 * MB)))
    check("looking can be stopped", refused("stopped", lambda: Image(at("a.img.xz")).prepare(size(), stopped=lambda: True)))

    # what must never happen
    good = Image(at("a.img.xz")).prepare(size())
    folder = u.format_drive(mine()["id"], "ext4", "Keep")
    with open(folder + "/file", "w") as f:
        f.write("hello")
        f.flush()
        check("not while a file is open", refused("busy", lambda: u.write_image(mine()["id"], good)))
    def kept():
        sh("udevadm", "settle")              # closing the drive makes the kernel read its partitions again
        time.sleep(0.5)
        return open(u.mount(mine()["volumes"][0]["path"]) + "/file").read() == "hello"
    check("another drive in its place", refused("changed", lambda: u.write_image(mine()["id"] + "0", good)) and kept())
    with open(folder + "/lychee.img", "wb") as f:
        f.write(data)
    own = Image(folder + "/lychee.img").prepare(size())
    check("an image that is on the drive itself", refused("ondrive", lambda: u.write_image(mine()["id"], own)) and kept())
    changed = Image(at("lychee.img")).prepare(size())
    changed.size = size() + 1
    check("bigger than the drive after all", refused("toobig", lambda: u.write_image(mine()["id"], changed)) and kept())
    real = UDisks.drives
    UDisks.drives = lambda self, *a: [{**d, "internal": True} for d in real(self, *a)]
    check("a built-in disk", refused("changed", lambda: u.write_image(mine()["id"], good)))
    UDisks.drives = real
    check("and nothing of it was touched", kept())
    # opened by another program just before
    release = u._release
    u._release = lambda drive: None
    check("still open: refused", refused("busy", lambda: u.write_image(mine()["id"], good)) and kept())
    path = mine()["volumes"][0]["path"]
    check("the kernel refuses it too", refused("busy", lambda: u._open_device(mine()["block"])) and kept())
    u._release = release
    old, spot = mine()["id"], tempfile.mkdtemp()
    u._release(mine())
    sh("mount", loop + "p1", spot)
    check("mounted by the system", refused("changed", lambda: u.write_image(old, good)) and os.path.exists(spot + "/file"))
    sh("umount", spot)
    refuse = u._open_device
    def no(_path):
        raise DriveError("cancelled")
    u._open_device = no
    check("no password given: nothing written", refused("cancelled", lambda: u.write_image(mine()["id"], good)) and kept())
    def swapped(path):
        fd = refuse(path)
        UDisks.drives = lambda self, *a: [{**d, "id": "other"} for d in real(self, *a)]
        return fd
    u._open_device = swapped
    before = mine()["id"]
    check("another card while the password was typed: nothing written", refused("changed", lambda: u.write_image(before, good)))
    UDisks.drives = real
    u._open_device = refuse
    check("and what was on it is still there", kept())
    # stopped, a file that changes, and a drive that does not keep what is written
    count = []
    check("stopped halfway", refused("stopped", lambda: u.write_image(mine()["id"], good, stopped=lambda: count.append(1) or len(count) > 5)))
    check("then it does not look like a drive that starts", not any(on_it(4 * MB)))
    late = Image(raw).prepare(size())
    with open(raw, "ab") as f:
        f.write(b"more")
    check("the file changed after looking at it", refused("damaged", lambda: u.write_image(mine()["id"], late)))
    pread = os.pread
    os.pread = lambda fd, n, where: bytes(n) if where > 30 * MB else pread(fd, n, where)
    check("a drive that loses data", refused("unequal", lambda: u.write_image(mine()["id"], good)) and not any(on_it(4 * MB)))
    os.pread = pread
    u.format_drive(mine()["id"], "exfat", "Again")
    check("and it can be formatted again", mine()["volumes"][0]["fstype"] == "exfat")
    u._release(mine())
    check("no flag left behind", not udisks.formatting_flag().exists())
finally:
    subprocess.run(f"umount {loop}p1; losetup -d {loop}; rm -rf {place}", shell=True, stderr=subprocess.DEVNULL)
print("All good." if not bad else f"{bad} failed.")
sys.exit(bool(bad))

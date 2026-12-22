#!/usr/bin/env bash
# Tests copying the system to another disk (session/lychee-copy) on the test Pi.
# A small pretend system is copied to a file of 700 MB that acts as a disk: no
# real disk is written to, and nothing on the Pi is changed. It needs root, so
# sudo asks for your password on the Pi: run it in a terminal.
#
#   tools/copy-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"

cat > "${TMPDIR:-/tmp}/lychee-copy-inner.py" <<'EOF2'
import json, os, subprocess, sys, tempfile, time
HELPER = sys.argv[1]
bad = 0
def check(what, ok):
    global bad
    bad += not ok
    print("ok  " if ok else "FAIL", what, flush=True)
def sh(*a, **k):
    return subprocess.run(a, capture_output=True, text=True, check=True, **k).stdout.strip()

work = tempfile.mkdtemp(dir="/var/tmp")
source, boot = work + "/source", work + "/source-boot"
for d in ("etc", "home/anna", "usr/bin", "proc", "tmp", "var/cache/apt/archives", "boot/firmware"):
    os.makedirs(source + "/" + d)
os.makedirs(boot + "/overlays")
def put(path, text):
    with open(path, "w") as f:
        f.write(text)
put(source + "/etc/fstab", "proc /proc proc defaults 0 0\nPARTUUID=aaaa-01  /boot/firmware  vfat  defaults  0  2\n"
    "PARTUUID=aaaa-02  /  ext4  defaults,noatime  0  1\nUUID=other  /mnt/data  ext4  nofail  0  2\n")
put(source + "/home/anna/één file.txt", "hello")
os.chown(source + "/home/anna/één file.txt", 1234, 1235)
put(source + "/usr/bin/tool", "x")
os.chmod(source + "/usr/bin/tool", 0o4755)
os.link(source + "/usr/bin/tool", source + "/usr/bin/tool2")
os.symlink("tool", source + "/usr/bin/link")
os.setxattr(source + "/usr/bin/tool", "user.test", b"1")
put(source + "/tmp/skip", "x")
put(source + "/var/cache/apt/archives/a.deb", "x")
put(boot + "/cmdline.txt", "console=tty1 root=PARTUUID=aaaa-02 rootfstype=ext4 rootwait\n")
put(boot + "/config.txt", "arm_64bit=1\n")
put(boot + "/pieeprom.upd", "x")
with open(source + "/home/anna/big", "wb") as f:
    f.write(os.urandom(150 * 1000 ** 2))

ENV = dict(os.environ, LYCHEE_COPY_TEST="1", LYCHEE_COPY_SOURCE=source, LYCHEE_COPY_BOOT=boot)
def start(path, seq, env=ENV):
    return subprocess.Popen([sys.executable, "-B", HELPER, path, str(seq)], env=env, text=True,
                            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
def copy(path, seq, env=ENV):
    p = start(path, seq, env)
    out, err = p.stdout.read(), p.stderr.read()      # stdin stays open: closing it means stop
    return p.wait(), out, err.strip()
def image(size):
    f = tempfile.NamedTemporaryFile(dir=work, suffix=".img", delete=False)
    f.truncate(size)
    f.close()
    loop = sh("losetup", "-P", "-f", "--show", f.name)
    sh("udevadm", "settle")
    return loop, json.loads(sh("lsblk", "-J", "-d", "-o", "DISK-SEQ", loop))["blockdevices"][0]["disk-seq"]
def start_of(path):
    with open(path, "rb") as f:
        return f.read(1024 * 1024)

real = "/dev/" + sh("lsblk", "-no", "PKNAME", sh("findmnt", "-no", "SOURCE", "/"))
real_seq = json.loads(sh("lsblk", "-J", "-d", "-o", "DISK-SEQ", real))["blockdevices"][0]["disk-seq"]
spot = work + "/spot"
os.mkdir(spot)
loop, seq = image(700 * 1000 ** 2)
try:
    # What must never be erased. These run the real check, which stops before anything is written.
    sys.dont_write_bytecode = True
    from importlib.machinery import SourceFileLoader
    os.environ["LYCHEE_COPY_TEST"] = "1"
    helper = SourceFileLoader("helper", HELPER).load_module()
    def refused(path, number):
        try:
            helper.check_disk(path, str(number))
        except helper.Problem as e:
            return str(e)
        return ""
    check("the disk the Pi runs from is refused: " + refused(real, real_seq), refused(real, real_seq))
    check("a partition is refused", refused(real + "1", real_seq) != "" and refused(loop + "p1", seq) != "")
    check("another disk in its place is refused", refused(loop, int(seq) + 1) == "changed")
    helper.TEST = False
    check("a loop device is refused outside a test", refused(loop, seq) != "")
    helper.TEST = True

    sh("mkfs.ext4", "-q", "-F", loop)
    sh("mount", loop, spot)
    before = start_of(loop)
    code, out, err = copy(loop, seq)
    check("a disk the system uses is refused", code != 0 and err == "in use" and os.path.ismount(spot))
    sh("umount", spot)

    broken = dict(ENV, LYCHEE_COPY_BOOT=work)
    before = start_of(loop)
    code, out, err = copy(loop, seq, broken)
    check("a system we do not know: nothing is erased", code != 0 and start_of(loop) == before)

    p = start(loop, seq)
    for line in p.stdout:
        if line.startswith("stage system"):
            break
    p.stdin.close()
    err = p.stderr.read().strip()
    check("stopping works", p.wait() != 0 and err == "stopped")
    check("nothing stays mounted", "/run/lychee-copy" not in sh("findmnt", "-rn", "-o", "TARGET"))
    sh("udevadm", "settle")
    check("a stopped copy has nothing to start from", sh("blkid", "-p", "-o", "value", "-s", "TYPE", loop + "p2") == "ext4"
          and subprocess.run(["blkid", "-p", "-s", "TYPE", loop + "p1"], capture_output=True, text=True).stdout.strip() == "")

    code, out, err = copy(loop, seq)
    check("copied " + err, code == 0 and out.strip().endswith("done") and "progress 100" in out)
    sh("udevadm", "settle")
    parts = json.loads(sh("lsblk", "-J", "-o", "PATH,FSTYPE,LABEL,PARTUUID", loop + "p1", loop + "p2"))["blockdevices"]
    check("two partitions", [(q["fstype"], q["label"]) for q in parts] == [("vfat", "bootfs"), ("ext4", "rootfs")])
    b, r = parts[0]["partuuid"], parts[1]["partuuid"]
    sh("mount", "-o", "ro", loop + "p2", spot)
    fstab = open(spot + "/etc/fstab").read()
    check("fstab points to the new disk", f"PARTUUID={r}  /  ext4" in fstab and f"PARTUUID={b}  /boot/firmware" in fstab
          and "aaaa" not in fstab and "UUID=other  /mnt/data" in fstab)
    st = os.stat(spot + "/home/anna/één file.txt")
    tool = os.stat(spot + "/usr/bin/tool")
    check("owners, rights, links and attributes", (st.st_uid, st.st_gid) == (1234, 1235) and tool.st_mode & 0o7777 == 0o4755
          and tool.st_ino == os.stat(spot + "/usr/bin/tool2").st_ino and os.readlink(spot + "/usr/bin/link") == "tool"
          and os.getxattr(spot + "/usr/bin/tool", "user.test") == b"1")
    check("the big file is the same", subprocess.run(["cmp", source + "/home/anna/big", spot + "/home/anna/big"]).returncode == 0)
    check("temporary files are skipped", os.path.isdir(spot + "/tmp") and not os.path.exists(spot + "/tmp/skip")
          and not os.path.exists(spot + "/var/cache/apt/archives/a.deb"))
    sh("umount", spot)
    sh("mount", "-o", "ro", loop + "p1", spot)
    check("cmdline.txt points to the new disk", open(spot + "/cmdline.txt").read()
          == f"console=tty1 root=PARTUUID={r} rootfstype=ext4 rootwait\n")
    check("boot files are there, a waiting bootloader is not", os.path.exists(spot + "/config.txt")
          and not os.path.exists(spot + "/pieeprom.upd"))
    sh("umount", spot)
    check("the source did not change", "aaaa-02" in open(source + "/etc/fstab").read() and "aaaa-02" in open(boot + "/cmdline.txt").read())

    small, small_seq = image(200 * 1000 ** 2)
    code, out, err = copy(small, small_seq)
    check("a disk that is too small says so: " + err, code != 0 and err == "full")
    sh("losetup", "-d", small)
finally:
    subprocess.run(["umount", spot], stderr=subprocess.DEVNULL)
    subprocess.run(["losetup", "-d", loop], stderr=subprocess.DEVNULL)
    subprocess.run(["rm", "-rf", "--one-file-system", work])
print("All good." if not bad else f"{bad} failed.")
sys.exit(bool(bad))
EOF2
scp -q "${SSH_OPTS[@]}" "${TMPDIR:-/tmp}/lychee-copy-inner.py" "$PI:/tmp/lychee-copy-inner.py"
scp -q "${SSH_OPTS[@]}" "$REPO_DIR/session/lychee-copy" "$PI:/tmp/lychee-copy-under-test"
ssh -t "${SSH_OPTS[@]}" "$PI" 'sudo python3 -B /tmp/lychee-copy-inner.py /tmp/lychee-copy-under-test; code=$?; rm -f /tmp/lychee-copy-inner.py /tmp/lychee-copy-under-test; exit $code'

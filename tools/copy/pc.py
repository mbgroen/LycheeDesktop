"""Tests session/lychee-copy the way a PC uses it, on a file that acts as a disk: the Debian
in /source is copied. Run by tools/copy-test.sh in a container, as root.

    pc.py <lychee-copy> <folder for the image> stopped|second|same

"same" leaves its image there, to start it (start.py).
"""
import glob
import json
import os
import re
import shutil
import subprocess
import sys

HELPER, OUT, PART = sys.argv[1:]
SOURCE, OLD, SWAP = "/source", "11111111-2222-3333-4444-555555555555", "99999999-2222-3333-4444-555555555555"
bad = 0


def check(what, ok, more=""):
    global bad
    bad += not ok
    print("ok  " if ok else "FAIL", what, more if not ok else "", flush=True)


def sh(*a):
    r = subprocess.run(a, capture_output=True, text=True)
    if r.returncode:
        sys.exit(f"{a}: {r.stderr}")
    return r.stdout.strip()


def put(path, text):
    os.makedirs(os.path.dirname(SOURCE + path), exist_ok=True)
    with open(SOURCE + path, "w") as f:
        f.write(text)


def read(path):
    with open(path, errors="replace") as f:
        return f.read()


put("/etc/fstab", f"# the disks\nUUID={OLD} / ext4 noatime 0 1\nUUID=AAAA-BBBB /boot/efi vfat umask=0077 0 2\nUUID={SWAP} swap swap defaults 0 0\n"
    "/swap.img none swap sw 0 0\nUUID=photos /mnt/photos ext4 defaults 0 2\ntmpfs /tmp tmpfs size=50% 0 0\n")
put("/swap.img", "x" * 1000)
put("/etc/default/grub.d/own.cfg", f'GRUB_CMDLINE_LINUX_DEFAULT="quiet resume=UUID={SWAP} console=ttyS0 systemd.show_status=1"\nGRUB_CMDLINE_LINUX="resume=/dev/sda3"\nGRUB_TERMINAL=serial\n')
put("/etc/default/grub", read(SOURCE + "/etc/default/grub") + "\nGRUB_DISABLE_OS_PROBER=false\nGRUB_TIMEOUT=1\n")
put("/etc/initramfs-tools/conf.d/resume", f"RESUME=UUID={SWAP}\n")
put("/etc/initramfs-tools/conf.d/driver-policy", "MODULES=dep\n")
put("/etc/machine-id", "0123456789abcdef0123456789abcdef\n")
put("/var/lib/systemd/random-seed", "seed")
put("/etc/NetworkManager/system-connections/work.nmconnection", "[connection]\nid=work\ntype=wireguard\nautoconnect=true\n[wireguard]\nprivate-key=x\n")
put("/etc/NetworkManager/system-connections/home.nmconnection", "[connection]\nid=home\ntype=wifi\n")
# What the test looks for when the copy starts: it says so on the serial port, and goes off
put("/etc/systemd/system/lychee-hello.service", "[Unit]\nAfter=multi-user.target\n[Service]\nType=oneshot\nExecStart=/bin/sh -c '"
    "echo LYCHEE-HELLO root $(findmnt -no UUID /) efi $(findmnt -no UUID /boot/efi) swap $(cut -d\" \" -f1 /proc/swaps | tail -n1) "
    "secure $(od -An -t u1 -j4 -N1 /sys/firmware/efi/efivars/SecureBoot-*) failed $(systemctl list-units --failed --plain --no-legend | wc -l) >/dev/ttyS0; sleep 2; poweroff'\n[Install]\nWantedBy=multi-user.target\n")
os.makedirs(SOURCE + "/etc/systemd/system/multi-user.target.wants", exist_ok=True)
link = SOURCE + "/etc/systemd/system/multi-user.target.wants/lychee-hello.service"
os.path.lexists(link) or os.symlink("/etc/systemd/system/lychee-hello.service", link)
os.path.exists(SOURCE + "/etc/ssh/ssh_host_ed25519_key") or sh("ssh-keygen", "-A", "-f", SOURCE)
boot = "/var/tmp/source-boot"
os.makedirs(boot, exist_ok=True)

ENV = dict(os.environ, LYCHEE_COPY_TEST="1", LYCHEE_COPY_AS="pc", LYCHEE_COPY_SOURCE=SOURCE, LYCHEE_COPY_BOOT=boot)


def start(*args):
    return subprocess.Popen([sys.executable, "-B", HELPER, *map(str, args)], env=ENV, text=True,
                            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)


def disk_seq(path):
    return json.loads(sh("lsblk", "-J", "-d", "-o", "DISK-SEQ", path))["blockdevices"][0]["disk-seq"]


image = f"{OUT}/{PART}.img"
with open(image, "wb") as f:
    f.truncate(int(2.5 * 1024 ** 4))          # above 2 TB; it only takes the room that is used
loop = sh("losetup", "-P", "-f", "--show", image)
spot = "/var/tmp/spot"
os.makedirs(spot, exist_ok=True)
try:
    before = read(SOURCE + "/etc/fstab")
    if PART == "stopped":
        # Stopped while the start menu or the initramfs is being made: nothing to start from
        p = start(loop, disk_seq(loop))
        for line in p.stdout:
            if line.startswith("stage boot"):
                break
        p.stdin.close()
        err = p.stderr.read().strip()
        check("stopping works", p.wait() != 0 and err == "stopped", err)
        sh("udevadm", "settle")
        check("nothing stays mounted", "lychee-copy" not in sh("findmnt", "-rn", "-o", "TARGET"))
        check("nothing goes on working", not any(b"initramfs" in open(p, "rb").read() for p in glob.glob("/proc/[0-9]*/cmdline")))
        left = subprocess.run(["blkid", "-p", "-s", "TYPE", loop + "p1"], capture_output=True, text=True).stdout.strip()
        check("a stopped copy has nothing to start from", left == "", left)
    else:
        second = PART == "second"
        p = start(loop, disk_seq(loop), *(["second"] if second else []))
        out, err = p.stdout.read(), p.stderr.read().strip()
        check(f"copied, for {'a second' if second else 'this'} computer", p.wait() == 0 and out.strip().endswith("done"), err)
        if p.returncode:
            sys.exit(1)
        sh("udevadm", "settle")
        boot_id, root_id = (sh("blkid", "-p", "-o", "value", "-s", "UUID", loop + n) for n in ("p1", "p2"))
        kinds = sh("lsblk", "-rno", "PARTTYPE", loop + "p1", loop + "p2").split()
        check("a GPT with an EFI partition", kinds == ["c12a7328-f81f-11d2-ba4b-00a0c93ec93b", "0fc63daf-8483-4772-8e79-3d69d8477de4"], kinds)
        check("the whole disk is used", int(sh("lsblk", "-bdno", "SIZE", loop + "p2")) > 2.4 * 1024 ** 4)
        sh("mount", "-o", "ro", loop + "p2", spot)
        sh("mount", "-o", "ro", loop + "p1", spot + "/boot/efi")
        fstab = read(spot + "/etc/fstab")
        check("fstab: the new disk, no old swap space, other disks may be missing",
              f"UUID={root_id} / ext4 noatime 0 1" in fstab and f"UUID={boot_id} /boot/efi vfat umask=0077 0 2" in fstab
              and OLD not in fstab and SWAP not in fstab and "swap.img" not in fstab
              and "UUID=photos /mnt/photos ext4 defaults,nofail 0 2" in fstab and "tmpfs /tmp tmpfs size=50% 0 0" in fstab
              and "/swapfile none swap sw 0 0" in fstab, fstab)
        check("a swap file of its own", sh("blkid", "-p", "-o", "value", "-s", "TYPE", spot + "/swapfile") == "swap"
              and os.stat(spot + "/swapfile").st_mode & 0o777 == 0o600 and not os.path.exists(spot + "/swap.img"))
        menu = read(spot + "/boot/grub/grub.cfg")
        check("the start menu points to the copy", root_id in menu and OLD not in menu and "resume=" not in menu and "console=ttyS0" in menu)
        check("GRUB finds it", root_id in read(spot + "/boot/efi/EFI/debian/grub.cfg"))
        check("looking for other systems is as it was", not os.path.exists(spot + "/etc/default/grub.d/zzz-lychee-copy.cfg")
              and "GRUB_DISABLE_OS_PROBER=false" in read(spot + "/etc/default/grub"))
        files = sorted(os.path.relpath(f, spot + "/boot/efi/EFI") for f in glob.glob(spot + "/boot/efi/EFI/*/*"))
        print("     ", *files)
        check("in the place every computer looks, signed", "BOOT/BOOTX64.EFI" in files and "BOOT/grubx64.efi" in files
              and open(spot + "/boot/efi/EFI/BOOT/BOOTX64.EFI", "rb").read() == open(SOURCE + "/usr/lib/shim/shimx64.efi.signed", "rb").read()
              and open(spot + "/boot/efi/EFI/BOOT/grubx64.efi", "rb").read() == open(SOURCE + "/usr/lib/grub/x86_64-efi-signed/grubx64.efi.signed", "rb").read())
        check("it does not add itself to a computer's list of systems", not any(re.match("BOOT/fb", f, re.I) for f in files))
        initrd = glob.glob(spot + "/boot/initrd.img-*")[0]
        inside = subprocess.run(["chroot", SOURCE, "sh", "-c", "cat > /var/tmp/i; lsinitramfs /var/tmp/i; mkdir -p /var/tmp/u; cd /var/tmp/u; unmkinitramfs /var/tmp/i . ; cat main/conf/conf.d/* conf/conf.d/* 2>/dev/null; rm -rf /var/tmp/u /var/tmp/i"],
                                stdin=open(initrd, "rb"), capture_output=True, text=True).stdout
        check("the initramfs: drivers for every computer, no old swap space", "nvme.ko" in inside and "uas.ko" in inside and "RESUME=none" in inside and SWAP not in inside)
        same = [read(spot + f) == read(SOURCE + f) for f in ("/etc/machine-id", "/etc/ssh/ssh_host_ed25519_key.pub", "/etc/NetworkManager/system-connections/work.nmconnection")]
        check("an identity of its own" if second else "the same identity", same == [not second] * 3, same)
        if second:
            check("VPN waits, Wi-Fi does not", "[connection]\nautoconnect=false\nid=work" in read(spot + "/etc/NetworkManager/system-connections/work.nmconnection")
                  and "autoconnect" not in read(spot + "/etc/NetworkManager/system-connections/home.nmconnection"))
        check("no numbers of chance from this computer", not os.path.exists(spot + "/var/lib/systemd/random-seed"))
        sh("umount", spot + "/boot/efi")
        sh("umount", spot)
    check("the source did not change", read(SOURCE + "/etc/fstab") == before and "MODULES=dep" in read(SOURCE + "/etc/initramfs-tools/conf.d/driver-policy"))
    if PART == "same":
        with open(OUT + "/ids", "w") as f:
            f.write(f"{root_id} {boot_id}")
finally:
    subprocess.run(["umount", "-R", spot], stderr=subprocess.DEVNULL)
    subprocess.run(["losetup", "-d", loop], stderr=subprocess.DEVNULL)
if PART != "same":
    os.unlink(image)
print("All good." if not bad else f"{bad} failed.")
sys.exit(bool(bad))

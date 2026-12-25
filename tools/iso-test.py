#!/usr/bin/env python3
"""Tests the installer for PCs (tools/build-iso.sh) in a virtual machine, as a person uses
it: the ISO as it is, a pretend screen, mouse and keyboard, and no network.

    tools/iso-test.py <the.iso> <folder for logs and pictures> <test>

    secureboot   UEFI with Secure Boot: erase the disk, install, Setup, log in
    bios         an old computer without UEFI: the same
    beside       next to another system (Debian's cloud image, --other), which must still start
    copy         install, and copy the system to a second disk with the app Backup: the copy starts
                 alone in another computer (Secure Boot, an empty list of systems), and with both
                 disks each starts from itself
    simple       the menu entry with simple graphics: the installer opens

.github/workflows/iso.yml runs them at the same time, before a release gets its ISO. On a
Linux computer with KVM a test takes a few minutes; elsewhere the processor is imitated
(set LYCHEE_SLOW=8 to wait eight times longer). Needs QEMU, and OVMF for UEFI.

The machine gives systemd an extra service (a "credential" through SMBIOS): a root shell on
the serial port, to look inside. Nothing in the ISO or on the disk is made for the test.
"""
import argparse
import base64
import json
import os
import re
import socket
import subprocess
import sys
import time
from pathlib import Path

SLOW = float(os.environ.get("LYCHEE_SLOW", "1"))
OVMF = Path(os.environ.get("LYCHEE_OVMF", "/usr/share/OVMF"))
# It greets when it really listens, and takes one line at a time: half a line, typed too early,
# must not leave it waiting for the other quote
SHELL = """[Unit]
Description=Shell for the test
DefaultDependencies=no
After=systemd-user-sessions.service
[Service]
ExecStart=/bin/bash --noprofile --norc -c 'stty -echo; echo LYCHEE-SHELL; while read -r line; do eval "$$line"; done'
StandardInput=tty-force
StandardOutput=tty
StandardError=null
TTYPath=/dev/ttyS0
Restart=always
"""
failed = []


def say(text):
    print(time.strftime("%H:%M:%S"), text, flush=True)


def check(good, what, more=""):
    say(("ok    " if good else "FAIL  ") + what + (f": {more}" if more and not good else ""))
    if not good:
        failed.append(what)
    return good


# What a restart waits for: the jobs of systemd, every process, the log, and processes stuck in the kernel
WAITS = ("systemctl list-jobs --no-pager; echo =====; ps axo pid,ppid,stat,etimes,wchan:32,user,unit:40,args; echo =====; "
         "journalctl -b --no-pager -o short-monotonic | tail -n 120; echo =====; "
         "for p in $(ps axo pid=,stat= | awk '$2 ~ /D/ {print $1}'); do echo \"$p $(cat /proc/$p/comm)\"; cat /proc/$p/stack; done")


class Stop(Exception):
    """The test cannot go on."""


class Machine:
    KEYS = {" ": "spc", "-": "minus", ".": "dot", "/": "slash", "\n": "ret"}

    def __init__(self, out, disk, firmware, iso=None, extra=()):
        self.out, self.count = out, len(list(out.glob("*.png")))
        self.disk = disk
        for name in ("qmp", "serial"):
            (out / name).unlink(missing_ok=True)
        credential = lambda name, text: ["-smbios", f"type=11,value=io.systemd.credential.binary:{name}="
                                         + base64.b64encode(text.encode()).decode()]
        kvm = os.access("/dev/kvm", os.R_OK | os.W_OK)
        command = ["qemu-system-x86_64", "-machine", "q35,smm=on" + (",accel=kvm" if kvm else ""), "-cpu", "host" if kvm else "max",
                   "-smp", "4", "-m", "4096", "-no-reboot", "-display", "none", "-vga", "std", "-nic", "none",
                   "-device", "qemu-xhci", "-device", "usb-tablet", "-device", "usb-kbd",
                   "-device", "intel-hda", "-device", "hda-output",
                   "-qmp", f"unix:{out}/qmp,server=on,wait=off", "-serial", f"unix:{out}/serial,server=on,wait=off",
                   "-drive", f"file={disk},format=qcow2,if=none,id=disk,cache=unsafe,discard=unmap",
                   "-device", "ide-hd,drive=disk,bootindex=2,serial=LYCHEETEST",
                   *credential("systemd.extra-unit.lychee-test.service", SHELL),
                   *credential("systemd.unit-dropin.sysinit.target", "[Unit]\nWants=lychee-test.service\n"),
                   *credential("systemd.unit-dropin.serial-getty@ttyS0.service", "[Unit]\nConditionPathExists=/nowhere\n")]
        if firmware != "bios":
            variables = disk.with_suffix(".vars")
            secure = firmware == "secureboot"
            if not variables.exists():
                variables.write_bytes((OVMF / ("OVMF_VARS_4M.ms.fd" if secure else "OVMF_VARS_4M.fd")).read_bytes())
            code = OVMF / ("OVMF_CODE_4M.secboot.fd" if secure else "OVMF_CODE_4M.fd")
            command += ["-global", "driver=cfi.pflash01,property=secure,value=on"] if secure else []
            command += ["-drive", f"if=pflash,format=raw,readonly=on,file={code}",
                        "-drive", f"if=pflash,format=raw,file={variables}"]
        if iso:     # as a USB stick, which is how it is meant
            command += ["-drive", f"file={iso},format=raw,if=none,id=stick,readonly=on",
                        "-device", "usb-storage,drive=stick,bootindex=1,removable=on"]
        command += extra
        self.log = open(out / "qemu.log", "a")
        self.process = subprocess.Popen(command, stdout=self.log, stderr=self.log)
        self.qmp = self._connect("qmp").makefile("rw")
        self.qmp.readline()
        self.ask("qmp_capabilities")
        self.serial = self._connect("serial")
        self.buffer = b""
        self.open = False

    def _connect(self, name):
        for _ in range(100):
            s = socket.socket(socket.AF_UNIX)
            try:
                s.connect(str(self.out / name))
                return s
            except OSError:
                s.close()
                time.sleep(0.1)
        raise Stop("QEMU does not start: " + (self.out / "qemu.log").read_text()[-500:])

    def ask(self, command, **arguments):
        self.qmp.write(json.dumps({"execute": command, "arguments": arguments}) + "\n")
        self.qmp.flush()
        while True:
            line = self.qmp.readline()
            if not line:
                raise Stop("the machine is gone")
            answer = json.loads(line)
            if "error" in answer:
                raise Stop(f"QEMU: {answer['error']}")
            if "return" in answer:
                return answer["return"]

    # ---- the screen, the keyboard and the mouse
    def picture(self, name):
        self.count += 1
        self.ask("screendump", filename=str(self.out / f"{self.count:02}-{name}.png"), format="png")

    def lychee_menu(self):
        """The start menu looks like Lychee: the chosen line is a red bar (boot/grub/theme.txt)."""
        end = time.time() + 8 * SLOW
        while time.time() < end:
            self.ask("screendump", filename=str(self.out / "menu.ppm"))
            try:
                kind, size, _, data = (self.out / "menu.ppm").read_bytes().split(b"\n", 3)
                width, height = map(int, size.split())
                at = 3 * ((height * 9 // 100 + 221) * width + width // 2 + 320)
                red, green, blue = data[at:at + 3]
                if red > 150 and green < 90 and blue < 120:
                    return True
            except (OSError, ValueError):       # not written yet, or a small screen before the menu
                pass
            time.sleep(0.4)
        return False

    def key(self, *names):
        self.ask("send-key", keys=[{"type": "qcode", "data": n} for n in names])
        time.sleep(0.25 * SLOW)

    def type(self, text):
        for c in text:
            self.key(*(["shift", c.lower()] if c.isupper() else [self.KEYS.get(c, c)]))

    def click(self, x, y):
        """x and y: parts of the screen, from 0 to 1."""
        move = [{"type": "abs", "data": {"axis": a, "value": int(v * 32767)}} for a, v in (("x", x), ("y", y))]
        self.ask("input-send-event", events=move)
        time.sleep(0.3 * SLOW)
        for down in (True, False):
            self.ask("input-send-event", events=[{"type": "btn", "data": {"down": down, "button": "left"}}])
            time.sleep(0.15)
        time.sleep(0.5 * SLOW)

    # ---- the shell inside
    def run(self, command, seconds=60):
        """Runs a command as root; gives (exit code, output), or (None, "") without an answer."""
        limit = time.monotonic() + seconds * SLOW
        self.serial.settimeout(1)
        while not self.open:      # type nothing before it is there: the boot menu listens here too
            if time.monotonic() > limit:
                return None, ""
            try:
                got = self.serial.recv(65536)
            except (TimeoutError, socket.timeout):
                got = None
            except OSError:
                return None, ""
            if got == b"":
                return None, ""
            self.buffer = (self.buffer + (got or b""))[-4000:]
            self.open = b"LYCHEE-SHELL" in self.buffer
        mark = f"M{time.monotonic_ns()}"
        packed = base64.b64encode(command.encode()).decode()
        self.serial.sendall(f"stty -echo; echo {packed} | base64 -d > /run/t.sh; bash /run/t.sh > /run/t.out 2>&1 < /dev/null; "
                            f"c=$?; echo; echo \"{mark[:1]}\"\"{mark[1:]} $c $(tail -c 60000 /run/t.out | base64 -w0) .\"\n".encode())
        self.buffer = b""
        while time.monotonic() < limit:
            try:
                got = self.serial.recv(65536)
                if not got:
                    return None, ""
                self.buffer += got
            except (TimeoutError, socket.timeout):
                if self.process.poll() is not None:
                    return None, ""
            except OSError:
                return None, ""
            found = re.search(rf"{mark} (\d+) (\S*) \.".encode(), self.buffer)
            if found:
                return int(found[1]), base64.b64decode(found[2]).decode(errors="replace").strip()
        return None, ""

    def out_of(self, command, seconds=60):
        return self.run(command, seconds)[1]

    def until(self, command, seconds, what):
        limit = time.monotonic() + seconds * SLOW
        while time.monotonic() < limit:
            if self.process.poll() is not None:
                raise Stop(f"{what}: the machine stopped")
            if self.run(command, 8)[0] == 0:
                return say(f"ok    {what}")
            time.sleep(1)
        self.picture("failed")
        self.save("failed")
        raise Stop(f"not in time: {what}")

    def save(self, name):
        """The logs of the system inside, for when something is wrong."""
        text = self.out_of("journalctl -b --no-pager -p warning | tail -n 150; echo =====; ps axo user,args | tail -n 60; echo =====; "
                           "tail -n 200 /root/.cache/calamares/session.log; echo =====; tail -n 40 /home/*/.cache/lychee/shell.log")
        (self.out / f"{name}.txt").write_text(text)

    def ended(self, seconds):
        try:
            self.process.wait(seconds * SLOW)
            return True
        except subprocess.TimeoutExpired:
            return False

    def turns_off(self, action, what):
        """Restarts or turns off (action), and keeps what it waits for when that takes long."""
        self.run(f"systemctl --no-block {action}", 5)
        if not self.ended(20):
            say(f"      {what}: slow, see waits.txt")
            self.picture("waits")
            (self.out / "waits.txt").write_text(self.out_of(WAITS, 20))
        return check(self.ended(70), what)

    def stop(self):
        if self.process.poll() is None:
            self.process.kill()
            self.process.wait()


# ---- the steps ----------------------------------------------------------------------

def calm(m, what):
    """Nothing went wrong while starting."""
    m.run("systemctl is-system-running --wait", 90)
    units = m.out_of("systemctl --failed --no-legend --plain | awk '{print $1}'")
    check(not units, f"{what}: every service started", units)


def open_installer(m):
    """From the start of the computer until the first page of the installer."""
    m.until("true", 240, "the stick starts")
    m.until("pgrep -x calamares", 240, "the desktop starts, and the installer opens")
    m.until("pgrep -x qs || pgrep -x quickshell", 60, "the shell of Lychee runs")
    time.sleep(8 * SLOW)
    m.picture("welcome")


def install(m, choose):
    """Clicks through the installer. choose(m) makes the choice on the page of the disks."""
    calm(m, "stick")
    check(m.run("! systemctl is-active -q lychee-update.timer apt-daily.timer")[0] == 0, "stick: no updates")
    m.key("alt", "n")
    log = "/root/.cache/calamares/session.log"
    time.sleep(12 * SLOW)      # it looks at the disks
    m.picture("disks")
    choose(m)
    m.picture("disks-chosen")
    m.key("alt", "n")
    time.sleep(3 * SLOW)
    m.picture("summary")
    m.key("alt", "i")          # Install, and then in the question: Install now
    time.sleep(2 * SLOW)
    m.picture("sure")
    m.key("alt", "i")
    m.until("findmnt -ln -o TARGET | grep -q calamares-root", 60, "installing")
    time.sleep(20 * SLOW)
    m.picture("installing")
    m.until(f"grep -q 'lychee-installed: ==> Ready' {log} || grep -q 'Installation failed\\|Lychee could not' {log}", 900, "the installer is done")
    time.sleep(8 * SLOW)
    m.picture("finished")
    (m.out / "calamares.log").write_text(m.out_of(f"cat {log}"))
    if not check(m.run(f"grep -q 'lychee-installed: ==> Ready' {log} && ! grep -q 'Installation failed' {log}")[0] == 0, "installed without errors"):
        raise Stop("not installed")


def installed(m, firmware):
    """Looks at the installed system at its first start: Setup."""
    m.until("true", 180, "the computer starts from its disk")
    m.until("pgrep -f apps/setup/setup.py", 120, "Setup opens")
    time.sleep(8 * SLOW)
    m.picture("setup")
    calm(m, "installed")
    gone = m.out_of("dpkg-query -W -f '${db:Status-Status} ${Package}\\n' 'live-*' calamares user-setup 2>/dev/null | grep '^installed' ; "
                    "ls -d /usr/share/lychee-installer /etc/calamares /usr/bin/lychee-install /usr/share/applications/io.calamares.calamares.desktop "
                    "/usr/lib/systemd/system/*.timer.d/lychee-live.conf 2>/dev/null")
    check(not gone, "nothing of the stick is left", gone)
    check(m.run("dpkg --audit | grep -q . && exit 1; apt-get check")[0] == 0, "the packages are in order")
    check(m.run('getent hosts "$(hostname)" && getent hosts localhost')[0] == 0, "the computer finds its own name",
          m.out_of("hostname; cat /etc/hosts"))
    wanted = "grub-pc" if firmware == "bios" else "grub-efi-amd64"
    check(m.run(f"dpkg -s {wanted} | grep -q 'ok installed'")[0] == 0, f"{wanted} is installed, for updates of the boot loader")
    if firmware != "bios":
        check(m.run("test -s /boot/efi/EFI/debian/shimx64.efi && test -s /boot/efi/EFI/BOOT/BOOTX64.EFI")[0] == 0, "the signed boot files are there")
    if firmware == "secureboot":
        check("enabled" in m.out_of("mokutil --sb-state"), "started with Secure Boot")
    check(m.run("findmnt -n / && swapon --show --noheadings | grep -q .")[0] == 0, "the disk and the swap space are in use")
    check(m.run("grep -qx LANG=en_US.UTF-8 /etc/default/locale && locale -a | grep -qi en_US.utf8")[0] == 0, "Setup has the language of the installer")
    check(m.run("dpkg -s lychee-desktop lychee-pc lychee-apps firmware-iwlwifi firmware-realtek firmware-amd-graphics | grep -c 'ok installed' | grep -qx 6")[0] == 0,
          "Lychee, its apps and the firmware are there")
    check("menuentry 'Lychee Desktop GNU/Linux'" in m.out_of("grep '^menuentry' /boot/grub/grub.cfg")
          and m.run("grep -q themes/lychee/theme.txt /boot/grub/grub.cfg")[0] == 0, "the start menu is that of Lychee")
    check(m.run("lsinitramfs /boot/initrd.img-* | grep -q plymouth/themes/lychee/lychee.script")[0] == 0, "and so is the picture while it starts")
    check(m.run("systemctl cat getty@tty2.service | grep -q share/lychee/issue && grep -q '^Lychee Desktop' /usr/share/lychee/issue")[0] == 0,
          "the text console greets as Lychee")
    check(m.run("test -x /usr/sbin/sshd && ! systemctl is-enabled -q ssh.service ssh.socket && ! ls /etc/ssh/ssh_host_*")[0] == 0,
          "SSH is there for the switch in Settings: off, and without keys")
    sources = m.out_of("cat /etc/apt/sources.list /etc/apt/sources.list.d/* | grep -v '^#'")
    check(all(x in sources for x in ("trixie-security", "trixie-updates", "trixie-backports", "LycheeDesktop/apt", "non-free-firmware"))
          and "file:" not in sources and "cdrom" not in sources, "updates come from Debian and Lychee", sources)
    say("      " + m.out_of("df -h --output=used,size / | tail -n1; systemd-analyze | head -n1").replace("\n", "; "))


def set_up(m):
    """What Setup does, as its own user and helper; then a restart and logging in."""
    helper = "runuser -u lightdm -- sudo -n /usr/libexec/lychee/lychee-setup"
    for step in ("language nl_NL.UTF-8", "keyboard us", "timezone Europe/Amsterdam"):
        code, text = m.run(f"{helper} {step}", 120)
        check(code == 0, f"Setup: {step}", text)
    code, text = m.run(f"echo lychee1 | {helper} user tester 'Test Person' Lychee", 60)
    check(code == 0, "Setup: the first person", text)
    m.turns_off("reboot", "it restarts")


def log_in(m):
    m.until("pgrep -f apps/greeter/greeter.py", 240, "the login screen opens")
    time.sleep(8 * SLOW)
    m.type("lychee1\n")
    m.until("pgrep -u tester -x qs || pgrep -u tester -x quickshell", 60, "the first person logs in")
    time.sleep(10 * SLOW)
    m.picture("desktop")
    calm(m, "desktop")
    check("nl_NL" in m.out_of("cat /etc/default/locale"), "in the chosen language")
    stops = m.out_of("runuser -u tester -- env XDG_RUNTIME_DIR=/run/user/$(id -u tester) systemctl --user show -P TimeoutStopUSec mpris-proxy xdg-document-portal; "
                     "systemctl show -P TimeoutStopUSec cups-browsed")
    check(stops.split() == ["3s", "3s", "10s"], "a program that hangs does not hold up a restart (session/lychee-stop*.conf)", stops)


def second_disk(disk, bootindex):
    return ["-drive", f"file={disk},format=qcow2,if=none,id=second,cache=unsafe,discard=unmap",
            "-device", f"ide-hd,drive=second,bus=ide.3,bootindex={bootindex},serial=LYCHEESECOND"]


# The app Backup in the session of the person, that does what a click on "Erase and copy" does
BACKUP = """
import sys
sys.path[:0] = ["/usr/share/lychee/apps/backup", "/usr/share/lychee/apps/common"]
sys.argv = ["/usr/share/lychee/apps/backup/backup.py", "--system"]
import backup
from PySide6.QtCore import QTimer

def run_app(app, engine):
    system, tasks = engine._context["system"], engine._context["tasks"]
    def end(good, text):
        print("DONE" if good else "FAILED", text, flush=True)
        QTimer.singleShot(20000, lambda: app.exit(0))
    tasks.done.connect(lambda text: end(True, text))
    tasks.failed.connect(lambda text: end(False, text))
    def start():
        print("TARGETS", system.property("targets"), system.property("system"), flush=True)
        if not system.property("targets"):
            return end(False, "no disk to copy to")
        system.copy(system.property("targets")[0]["value"], False, "lychee1")
    QTimer.singleShot(10000, start)
    app.exec()

backup.run_app = run_app
backup.main()
"""


def copy(m):
    """Copies the system with the app Backup, as the person who is logged in."""
    before = m.out_of("efibootmgr | grep -v ^BootCurrent")
    packed = base64.b64encode(BACKUP.encode()).decode()
    m.run(f"echo {packed} | base64 -d > /tmp/backup.py; chmod 644 /tmp/backup.py; rm -f /tmp/backup.log")
    m.run("u=$(id -u tester); setsid runuser -u tester -- env XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus "
          "WAYLAND_DISPLAY=$(ls /run/user/$u | grep -m1 '^wayland-[0-9]*$') QT_QPA_PLATFORM=wayland python3 /tmp/backup.py > /tmp/backup.log 2>&1 &")
    m.until("grep -q ^TARGETS /tmp/backup.log", 60, "Backup opens")
    time.sleep(20 * SLOW)
    m.picture("backup-copying")
    m.until("grep -q '^DONE\\|^FAILED' /tmp/backup.log", 1200, "the copy ends")
    time.sleep(2)
    m.picture("backup-ready")
    log = m.out_of("cat /tmp/backup.log")
    (m.out / "backup.txt").write_text(log)
    if not check("\nDONE" in log, "Backup copies the system", log[-600:]):
        raise Stop("no copy")
    check(before == m.out_of("efibootmgr | grep -v ^BootCurrent"), "the list of systems of this computer is as it was")
    return m.out_of("findmnt -no UUID /")


def from_itself(m, old, what):
    """Which disk it runs from: every file system in use is on the disk with the system."""
    m.until("true", 180, f"{what}: it starts")
    root = m.out_of("findmnt -no UUID /")
    disk = "lsblk -no PKNAME $(findmnt -no SOURCE %s)"
    check(m.out_of(disk % "/") == m.out_of("ls /boot/efi >/dev/null; " + disk % "-t vfat /boot/efi"), f"{what}: with its own EFI partition")
    check(m.run("swapon --show --noheadings | grep -q .")[0] == 0, f"{what}: with swap space")
    return root == old


# ---- the tests ----------------------------------------------------------------------

def new_disk(out, size="40G"):
    disk = out / "disk.qcow2"
    disk.unlink(missing_ok=True)
    disk.with_suffix(".vars").unlink(missing_ok=True)
    subprocess.run(["qemu-img", "create", "-q", "-f", "qcow2", str(disk), size], check=True)
    return disk


def erase(m):
    m.click(*FIRST)


def choose_beside(m):
    m.click(*FIRST)
    time.sleep(2 * SLOW)
    m.picture("disks-beside")
    # The bar of the disk is somewhere at the bottom; its large part is that of the other system
    for y in range(456, 600, 12):
        m.click(0.75, y / 800)


# The first choice on the page of the disks (on an empty disk that is Erase disk, next to
# another system Install alongside), on the screen of 1280×800, read from its pictures
FIRST = (340 / 1280, 191 / 800)
# On the last page: Restart now, and Done
RESTART = (690 / 1280, 462 / 800)
DONE = (1101 / 1280, 648 / 800)


def finish(m, restart):
    """The last page. It does what its box says: restart at once, or leave the stick running."""
    if not restart:
        m.click(*RESTART)
        m.picture("no-restart")
    m.click(*DONE)
    if not restart:
        m.until("! pgrep -x calamares", 30, "Done closes the installer")
        check(not m.ended(15) and m.run("true")[0] == 0, "without Restart now, the stick stays on")
        m.turns_off("reboot", "the stick turns off for the restart")
    else:
        check(m.ended(90), "Restart now restarts")


def whole(args, firmware, then_copy=False):
    disk = new_disk(args.out)
    m = Machine(args.out, disk, firmware, args.iso)
    try:
        time.sleep(2 * SLOW)
        check(m.lychee_menu(), "the start menu of the stick looks like Lychee")
        m.picture("menu")
        open_installer(m)
        install(m, erase)
        finish(m, restart=firmware != "bios")
        m.stop()
        m = Machine(args.out, disk, firmware)
        for i in range(1, 9):      # the start menu, "Loading …" and the picture after it
            time.sleep(1.5)
            m.picture(f"start-{i}")
        installed(m, firmware)
        set_up(m)
        m.stop()
        other = disk.with_name("copy.qcow2")
        if then_copy:       # smaller than the first
            other.unlink(missing_ok=True)
            other.with_suffix(".vars").unlink(missing_ok=True)
            subprocess.run(["qemu-img", "create", "-q", "-f", "qcow2", str(other), "30G"], check=True)
        m = Machine(args.out, disk, firmware, extra=second_disk(other, 3) if then_copy else ())
        log_in(m)
        if then_copy:
            old = copy(m)
        m.turns_off("poweroff", "the computer turns off")
        if then_copy:
            m.stop()
            m = Machine(args.out, other, firmware)      # alone, in a computer that does not know it
            check(not from_itself(m, old, "the copy alone"), "the copy has numbers of its own")
            check("enabled" in m.out_of("mokutil --sb-state"), "the copy started with Secure Boot")
            log_in(m)
            m.turns_off("poweroff", "the copy turns off")
            m.stop()
            m = Machine(args.out, disk, firmware, extra=second_disk(other, 3))
            check(from_itself(m, old, "both, the old one first"), "the old disk starts the old system")
            m.turns_off("poweroff", "it turns off")
            m.stop()
            m = Machine(args.out, other, firmware, extra=second_disk(disk, 3))
            check(not from_itself(m, old, "both, the copy first"), "the new disk starts the copy")
            calm(m, "both disks")
    finally:
        m.stop()


def stop_other(m):
    """Stops the other system at once, with its disk clean and read-only. Debian's cloud image does
    not shut down in time on GitHub (why is not known), and it is not what we test."""
    m.run("sync; echo u > /proc/sysrq-trigger; sleep 3; echo b > /proc/sysrq-trigger", 10)
    check(m.ended(30), "the other system stops")


def beside(args):
    """Another system fills the disk. Lychee comes next to it, and both start."""
    disk = new_disk(args.out)
    subprocess.run(["cp", str(args.other), str(disk)], check=True)
    subprocess.run(["qemu-img", "resize", "-q", str(disk), "60G"], check=True)
    m = Machine(args.out, disk, "uefi")
    try:
        # Its first start makes it as large as the disk
        m.until("test $(df --output=size -BG / | tail -n1 | tr -dc 0-9) -gt 50 && touch /root/old-system && sync", 240, "the other system starts")
        m.run("systemctl is-system-running --wait", 90)
        stop_other(m)
        m.stop()
        m = Machine(args.out, disk, "uefi", args.iso)
        open_installer(m)
        install(m, choose_beside)
        m.turns_off("reboot", "the stick turns off for the restart")
        m.stop()
        m = Machine(args.out, disk, "uefi")
        installed(m, "uefi")
        entry = m.out_of("grep -o \"osprober-gnulinux-simple-[^']*\" /boot/grub/grub.cfg | head -n1")
        if check(entry, "the start menu has the other system too"):
            m.run(f"grub-reboot '{entry}' && systemctl --no-block reboot", 10)
            check(m.ended(90), "it restarts")
            m.stop()
            m = Machine(args.out, disk, "uefi")
            m.until("test -e /root/old-system", 240, "the other system still starts")
    finally:
        m.stop()


def simple(args):
    m = Machine(args.out, new_disk(args.out), "uefi", args.iso)
    try:
        time.sleep(6 * SLOW)
        m.key("down")
        m.picture("menu")
        m.key("ret")
        open_installer(m)
        check(m.run("tr '\\0' '\\n' < /proc/$(pgrep -u live -x labwc | head -n1)/environ | grep -qx WLR_RENDERER=pixman")[0] == 0, "drawn without the graphics chip")
    finally:
        m.stop()


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("iso", type=Path)
    parser.add_argument("out", type=Path)
    parser.add_argument("test", choices=["secureboot", "bios", "beside", "copy", "simple"])
    parser.add_argument("--other", type=Path, help="the disk of another system (qcow2), for beside")
    args = parser.parse_args()
    args.out = args.out.resolve()
    args.out.mkdir(parents=True, exist_ok=True)
    for old in args.out.glob("*.png"):
        old.unlink()
    try:
        if args.test == "simple":
            simple(args)
        elif args.test == "beside":
            if not args.other:
                parser.error("beside needs --other")
            beside(args)
        elif args.test == "copy":
            whole(args, "secureboot", then_copy=True)
        else:
            whole(args, args.test)
    except Stop as error:
        check(False, str(error))
    say(f"{len(failed)} failed" if failed else "Everything works.")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()

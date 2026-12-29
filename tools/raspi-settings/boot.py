"""Run by tools/raspi-settings-test.sh in the container: lychee-boot with a pretend bootloader, one that
waits for the restart (Pi 4) and one that is written at once (Pi 5)."""
import importlib.machinery
import importlib.util
import re
import sys
import tempfile
from pathlib import Path

loader = importlib.machinery.SourceFileLoader("lychee_boot", "/lychee/session/lychee-boot")
helper = importlib.util.module_from_spec(importlib.util.spec_from_loader("lychee_boot", loader))
loader.exec_module(helper)
bad = 0
START = "[all]\nBOOT_UART=1\nPOWER_OFF_ON_HALT=0\nBOOT_ORDER=0xf146\n"
STANDARD = "[all]\nBOOT_UART=0\nPOWER_OFF_ON_HALT=0\nBOOT_ORDER=0xf41\n"


def check(what, got, wanted=True):
    global bad
    bad += got != wanted
    print("ok  " + what if got == wanted else f"FAIL {what}: {got!r}, not {wanted!r}")


class Out:
    returncode, stderr = 0, ""

    def __init__(self, stdout=""):
        self.stdout = stdout


class Pi:
    """An image is a file with "version" on the first line and then the settings."""
    def __init__(self, at_once):
        self.at_once, self.dir = at_once, Path(tempfile.mkdtemp())
        self.running = "old\n" + START
        self.written = ""
        for name in ("old", "new"):
            (self.dir / name).write_text(name + "\n")
        for name, file in (("PENDING_FLAG", "flag"), ("WRITTEN_ORDER", "order"), ("WRITTEN_CONFIG", "config"), ("UPDATED", "updated")):
            setattr(helper, name, str(self.dir / file))
        helper.run = self.run
        helper.computer = lambda: {"bootloader": True, "nvmeBoot": at_once}

    def install(self, version, config):
        text = version + "\n" + config
        self.written = text
        (self.dir / "flag").write_text("immediate" if self.at_once else "")
        if not self.at_once:
            (self.dir / "pieeprom.upd").write_text(text)

    def run(self, args, **_):
        if args[:2] == ["rpi-eeprom-update", "-b"]:
            return Out(str(self.dir))
        if args == ["rpi-eeprom-update", "-a"]:
            self.install("new", self.running.split("\n", 1)[1])
        elif args[0] == "rpi-eeprom-config" and "--apply" in args:
            image = Path(args[3]).read_text() if len(args) > 3 else "new\n"
            self.install(image.split("\n", 1)[0], Path(args[2]).read_text())
        elif args[0] == "rpi-eeprom-config":
            return Out((Path(args[1]).read_text() if len(args) > 1 else self.running).split("\n", 1)[1])
        elif args[2] == "eval":
            return Out(str(self.dir / "old") + "\n")
        elif args[2] == "do_boot_order":        # as raspi-config: from the running settings
            self.install("old", re.sub("BOOT_ORDER=.*", "BOOT_ORDER=" + helper.order_value("sd" if args[3] == "B1" else "usb"), START))
        elif args[2] == "do_network_install_ui":
            self.install("old", START + ("NET_INSTALL_AT_POWER_ON=1\n" if args[3] == "B1" else ""))
        elif args[2] == "do_boot_rom":
            (self.dir / "old").write_text("old\n" + STANDARD)
            self.install("old", STANDARD)
        elif args[2] == "do_power_off_on_halt":
            full = args[3] == "B1"
            self.install("old", START.replace("POWER_OFF_ON_HALT=0\n", "") + f"POWER_OFF_ON_HALT={int(full)}\nWAKE_ON_GPIO={int(not full)}\n")
        return Out()

    def now(self):
        version, config = self.written.split("\n", 1)
        found = dict(l.split("=") for l in config.splitlines() if "=" in l)
        return version, found["BOOT_ORDER"], found["POWER_OFF_ON_HALT"], found["BOOT_UART"]


def ask(*args):
    sys.argv = ["lychee-boot", *args]
    helper.main()


helper.forgets_changes = lambda: False
helper.os.geteuid = lambda: 0
for name, at_once, sd in (("Pi 4", False, "0xf41"), ("Pi 5", True, "0xf461")):
    pi = Pi(at_once)
    ask("halt", "full")
    check(f"{name}: completely off", pi.now(), ("old", "0xf146", "1", "1"))
    ask("order", "sd")
    check(f"{name}: a boot order after it keeps that", pi.now(), ("old", sd, "1", "1"))
    ask("firmware", "update")
    check(f"{name}: a newer bootloader keeps both", pi.now(), ("new", sd, "1", "1"))
    ask("halt", "standby")
    check(f"{name}: a change after that keeps the newer one", pi.now(), ("new", sd, "0", "1"))
    pi = Pi(at_once)
    ask("order", "sd")
    ask("halt", "full")
    check(f"{name}: the other way round", pi.now(), ("old", sd, "1", "1"))
    pi = Pi(at_once)
    ask("firmware", "update")
    ask("order", "sd")
    check(f"{name}: first the update, then the order", pi.now(), ("new", sd, "0", "1"))
    pi = Pi(at_once)
    ask("network", "on")
    check(f"{name}: the network after the drives", pi.now()[1], "0xf2146")
    ask("network", "on")
    check(f"{name}: and only once", pi.now()[1], "0xf2146")
    ask("order", "sd")
    check(f"{name}: another order keeps the network", pi.now()[1], sd.replace("f", "f2"))
    ask("install-screen", "always")
    check(f"{name}: the install screen beside it", (pi.now()[1], "NET_INSTALL_AT_POWER_ON=1" in pi.written), (sd.replace("f", "f2"), True))
    ask("network", "off")
    ask("install-screen", "asked")
    check(f"{name}: both off again", (pi.now(), "NET_INSTALL" in pi.written), (("old", sd, "0", "1"), False))
    pi = Pi(at_once)
    ask("install-screen", "always")
    check(f"{name}: only the install screen", "NET_INSTALL_AT_POWER_ON=1" in pi.written)
    pi = Pi(at_once)
    pi.running = pi.running.replace("0xf146", "0xf21")
    ask("network", "off")
    check(f"{name}: raspi-config's network boot goes back to the drives", pi.now()[1], sd)
    pi = Pi(at_once)
    ask("halt", "full")
    ask("firmware", "reset")
    check(f"{name}: the standard settings", pi.now(), ("old", "0xf41", "0", "0"))
    ask("network", "on")
    check(f"{name}: a change after that keeps them", pi.now(), ("old", "0xf241", "0", "0"))
for wrong in (("network", "x"), ("install-screen", "x"), ("firmware", "x"), ("halt", "x"), ("order", "x"), ("x", "y")):
    sys.stderr, real = open("/dev/null", "w"), sys.stderr
    try:
        ask(*wrong)
        code = 0
    except SystemExit as e:
        code = e.code
    sys.stderr = real
    check(f"refused: {wrong}", code, 2)
sys.exit(bool(bad))

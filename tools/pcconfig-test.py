#!/usr/bin/env python3
"""Tests session/lychee-config (the settings of the system the Debian way, for a PC) and who
session/lychee-vnc lets in, in a pretend system. Runs on this Mac: python3 tools/pcconfig-test.py"""
import importlib.machinery
import importlib.util
import os
import subprocess
import sys
import tempfile
from pathlib import Path
from types import SimpleNamespace

SESSION = Path(__file__).resolve().parent.parent / "session"
failed = 0


def check(what, good, more=""):
    global failed
    print(("ok    " if good else "FAIL  ") + what + ("" if good else f"\n{more}"))
    failed |= not good


class System:
    def __init__(self, **files):
        self.folder = tempfile.TemporaryDirectory()
        self.root = Path(self.folder.name)
        for name, text in files.items():
            self.put(name, text)

    def put(self, name, text):
        file = self.root / name
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(text)

    def text(self, name):
        file = self.root / name
        return file.read_text() if file.exists() else None

    def run(self, *args, user="anna"):
        env = dict(os.environ, LYCHEE_ROOT=str(self.root), SUDO_USER=user)
        done = subprocess.run([sys.executable, "-IB", str(SESSION / "lychee-config"), *args], env=env, capture_output=True, text=True)
        self.code, self.said = done.returncode, done.stdout + done.stderr
        return done.stdout.strip()


def system(files):
    s = System()
    for name, text in files.items():
        s.put(name, text)
    return s


# ---- name
for before, after in ((
        "127.0.0.1\tlocalhost\n127.0.1.1\told.lan\told\n\n::1 localhost\n", "127.0.0.1\tlocalhost\n127.0.1.1\tnew.lan new\n\n::1 localhost\n"), (
        "127.0.0.1\tlocalhost\n127.0.1.1\told\n", "127.0.0.1\tlocalhost\n127.0.1.1\tnew\n"), (
        "127.0.0.1\tlocalhost\n127.0.1.1 old other\n", "127.0.0.1\tlocalhost\n127.0.1.1\tnew other\n"), (
        "127.0.0.1\tlocalhost\n", "127.0.0.1\tlocalhost\n127.0.1.1\tnew\n")):
    s = system({"etc/hostname": "old\n", "etc/hosts": before})
    s.run("do_hostname", "new")
    check(f"name in {before.splitlines()[-1]!r}", s.text("etc/hosts") == after and "hostnamectl hostname new" in s.said, s.text("etc/hosts") + s.said)
s = system({"etc/hosts": "x\n"})
s.run("do_hostname", "a b;c")
check("refuses a wrong name", s.code == 2 and s.text("etc/hosts") == "x\n")
FULL = "::1\tlocalhost ip6-localhost ip6-loopback\nff02::1\tip6-allnodes\nff02::2\tip6-allrouters\n"
for what, before, after in (
        ("no hosts file", None, "127.0.0.1\tlocalhost\n127.0.1.1\tlychee\n" + FULL),
        ("an empty one", "", "127.0.0.1\tlocalhost\n127.0.1.1\tlychee\n" + FULL),
        ("only localhost", "127.0.0.1\tlocalhost\n::1 localhost\n", "127.0.1.1\tlychee\n127.0.0.1\tlocalhost\n::1 localhost\n"),
        ("another name", "127.0.0.1 localhost\n127.0.1.1 debian # x\n", "127.0.0.1 localhost\n127.0.1.1 debian lychee # x\n"),
        ("the name is there", "127.0.0.1 localhost\n192.168.1.2 Lychee.lan Lychee\n", None)):
    s = system({"etc/hostname": "lychee\n", **({} if before is None else {"etc/hosts": before})})
    s.run("fix_hosts")
    check(f"missing name: {what}", s.code == 0 and s.text("etc/hosts") == (before if after is None else after), s.text("etc/hosts") + s.said)

# ---- login and start
CONF = "[LightDM]\n#user=x\n\n[Seat:*]\n#autologin-guest=false\n#autologin-user=\n#autologin-user-timeout=0\nuser-session=lychee\n\n[XDMCPServer]\n"
s = system({"etc/lightdm/lightdm.conf": CONF})
check("asks for the password at first", s.run("get_autologin") == "1" and s.run("get_boot_cli") == "1")
s.run("do_boot_behaviour", "B4")
check("logs in by itself", s.run("get_autologin") == "0" and s.text("etc/lightdm/lightdm.conf") == CONF.replace("#autologin-user=\n", "autologin-user=anna\n"),
      s.text("etc/lightdm/lightdm.conf"))
check("also on the console", "--autologin anna " in s.text("etc/systemd/system/getty@tty1.service.d/autologin.conf"))
s.run("do_boot_behaviour", "B2", user="bob")
check("somebody else who changes the start does not change who it is", "autologin-user=anna\n" in s.text("etc/lightdm/lightdm.conf") and "multi-user.target" in s.said)
s.run("do_boot_behaviour", "B3")
check("and asks for the password again", s.run("get_autologin") == "1" and s.text("etc/systemd/system/getty@tty1.service.d/autologin.conf") is None)
s = system({"etc/lightdm/lightdm.conf": CONF, "etc/lightdm/lightdm.conf.d/50-x.conf": "[Seat:*]\nautologin-user=carl\n"})
check("sees a login set in another file", s.run("get_autologin") == "0")
s.run("do_boot_behaviour", "B3")
check("and can turn that off", s.run("get_autologin") == "1" and "\nautologin-user=\n" in s.text("etc/lightdm/lightdm.conf"))
for conf in ("[Seat:*]\nuser-session=lychee\n", "[LightDM]\n", ""):
    s = system({"etc/lightdm/lightdm.conf": conf})
    s.run("do_boot_behaviour", "B4")
    check(f"lightdm.conf {conf!r}", s.run("get_autologin") == "0" and s.text("etc/lightdm/lightdm.conf").count("autologin-user") == 1, s.text("etc/lightdm/lightdm.conf"))
(s.root / "etc/systemd/system").mkdir(parents=True, exist_ok=True)
os.symlink("/usr/lib/systemd/system/multi-user.target", s.root / "etc/systemd/system/default.target")
check("sees that it starts to the console", s.run("get_boot_cli") == "0")

# ---- the picture while starting
for before, on, off in (('GRUB_CMDLINE_LINUX_DEFAULT="quiet"', '"quiet splash"', '"quiet"'), ("GRUB_CMDLINE_LINUX_DEFAULT=''", "'quiet splash'", "'quiet'"),
                        ('GRUB_CMDLINE_LINUX_DEFAULT="splash mitigations=off"', '"mitigations=off quiet splash"', '"mitigations=off quiet"')):
    s = system({"etc/default/grub": f"GRUB_TIMEOUT=5\n{before}\nGRUB_CMDLINE_LINUX=\"\"\n"})
    s.run("do_boot_splash", "0")
    a = s.text("etc/default/grub")
    good = f"DEFAULT={on}\n" in a and s.run("get_boot_splash") == "0"
    s.run("do_boot_splash", "1")
    b = s.text("etc/default/grub")
    check(f"picture with {before}", good and f"DEFAULT={off}\n" in b and s.run("get_boot_splash") == "1" and b.startswith("GRUB_TIMEOUT=5\n") and b.endswith('GRUB_CMDLINE_LINUX=""\n'), a + b)
s = system({"etc/default/grub": "GRUB_TIMEOUT=5\n"})
s.run("do_boot_splash", "0")
check("picture without that line", s.run("get_boot_splash") == "0", s.text("etc/default/grub"))
s = System()
s.run("do_boot_splash", "0")
check("says so without GRUB", s.code == 2 and "GRUB" in s.said)

# ---- language, keyboard, Wi-Fi country
s = system({"usr/share/i18n/SUPPORTED": "nl_NL.UTF-8 UTF-8\nnl_NL ISO-8859-1\nde_DE.UTF-8 UTF-8\n", "etc/locale.gen": "# comment\nen_GB.UTF-8 UTF-8"})
s.run("do_change_locale", "nl_NL.UTF-8")
s.run("do_change_locale", "nl_NL.UTF-8")
check("language, next to the ones that are there", s.text("etc/locale.gen") == "# comment\nen_GB.UTF-8 UTF-8\nnl_NL.UTF-8 UTF-8\n" and "update-locale LANG=nl_NL.UTF-8" in s.said)
s.run("do_change_locale", "xx_XX.UTF-8")
check("refuses an unknown language", s.code == 2)
s = system({"etc/default/keyboard": 'XKBMODEL="pc105"\nXKBLAYOUT="us"\nXKBVARIANT="intl"\nXKBOPTIONS="x:y"\n'})
s.run("do_configure_keyboard", "de")
check("keyboard, without the variant of the old one", s.text("etc/default/keyboard") == 'XKBMODEL="pc105"\nXKBLAYOUT="de"\nXKBVARIANT=""\nXKBOPTIONS="x:y"\n')
s = system({"usr/share/zoneinfo/iso3166.tab": "#x\nNL\tNetherlands\n"})
check("no country at first", s.run("get_wifi_country") == "")
s.run("do_wifi_country", "NL")
check("Wi-Fi country", s.run("get_wifi_country") == "NL" and "options cfg80211 ieee80211_regdom=NL\n" in s.text("etc/modprobe.d/lychee-wifi.conf"))
s.run("do_wifi_country", "ZZ")
check("refuses an unknown country", s.code == 2 and s.run("get_wifi_country") == "NL")

# ---- VNC
s = system({"etc/hostname": "pc\n"})
s.run("do_vnc", "0")
s_config = s.text("etc/wayvnc/config")
check("VNC asks for a password and has its own check", "enable_auth=true" in s.text("etc/wayvnc/config") and "lychee-vnc allowed" in s.text("etc/pam.d/wayvnc"))
s.put("etc/wayvnc/config", "mine\n")
s.run("do_vnc", "0")
check("your own wayvnc settings stay", s.text("etc/wayvnc/config") == "mine\n")
s.run("do_vnc", "maybe")
check("refuses anything else", s.code == 2)

loader = importlib.machinery.SourceFileLoader("lychee_vnc", str(SESSION / "lychee-vnc"))
vnc = importlib.util.module_from_spec(importlib.util.spec_from_loader("lychee_vnc", loader))
sys.dont_write_bytecode = True
loader.exec_module(vnc)
people = {"anna": 1000, "bob": 1001, "root": 0, "lightdm": 104}
with tempfile.TemporaryDirectory() as folder:
    ours, folder = s_config, Path(folder)
    (folder / "config").write_text(ours)
    new = vnc.settings(folder)
    check("wayvnc offers no login with a certificate (it crashes later on who refuses it)", "certificate" not in new and "\nprivate_key" not in new)
    check("but the other encrypted login, and asks for a password", f"rsa_private_key_file={folder}/rsa_key.pem\n" in new and "enable_auth=true" in new)
    (folder / "config").write_text("certificate_file=mine.pem\nprivate_key_file=mine.key\n")
    check("your own settings with only a certificate stay", vnc.settings(folder) == folder / "config")
vnc.pwd = SimpleNamespace(getpwnam=lambda n: SimpleNamespace(pw_uid=people[n]))
for name, who, wanted in (("anna", "anna", True), ("bob", "anna", False), ("anna", "greeter", True), ("bob", "greeter", True), ("root", "greeter", False),
                          ("lightdm", "greeter", False), ("nobody", "greeter", False), ("anna", "", False), ("", "greeter", False), ("root", "root", False)):
    check(f"{name or 'nobody'} {'may' if wanted else 'may not'} see {who or 'nothing'}", vnc.may(name, who) == wanted)
sys.exit(failed)

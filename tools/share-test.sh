#!/usr/bin/env bash
# Tests sharing folders (session/lychee-share) on the test Pi with the real Samba:
# a person made for the test shares folders, and smbclient logs in to them. Your
# own shared folders and password stay as they are; sharing is on for a moment.
# It installs Samba and smbclient when they are missing. Uses ~/lychee on the Pi,
# so run tools/to-pi.sh first. It needs root, so sudo asks for your password on
# the Pi: run it in a terminal.
#
#   tools/share-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"

cat > "${TMPDIR:-/tmp}/lychee-share-inner.py" <<'EOF2'
import json, os, pwd, subprocess, sys, time
HELPER, WHO = sys.argv[1] + "/lychee-share", "lycheetest"
DRIVE = "/mnt/lychee-share-test"
SECRET, OTHER = "shared-Pass 1", "shared-Pass 2"
bad = 0
def check(what, ok):
    global bad
    bad += not ok
    print("ok  " if ok else "FAIL", what, flush=True)
def sh(*a, **k):
    return subprocess.run(a, capture_output=True, text=True, **k)
def helper(*a, stdin="", uid=None):
    r = sh("python3", "-B", HELPER, *a, input=stdin, env=dict(os.environ, SUDO_UID=str(uid or person.pw_uid)))
    if r.returncode and "Traceback" in r.stderr:
        print(r.stderr)
    return r
def smb(share, command, secret=SECRET, who=WHO):
    r = sh("smbclient", f"//127.0.0.1/{share}", "-U", f"{who}%{secret}", "-c", command)
    return r.returncode == 0 and "NT_STATUS" not in r.stdout + r.stderr
def active():
    return sh("systemctl", "is-active", "smbd").stdout.strip() == "active"
def shadow():
    return [l for l in open("/etc/shadow") if l.startswith(WHO + ":")]

was_there = os.path.exists("/usr/sbin/smbd")
was_on = was_there and active()
sh("useradd", "-m", "-s", "/bin/bash", WHO)
person = pwd.getpwnam(WHO)
home = person.pw_dir
try:
    r = helper("install")
    check("install " + r.stderr, r.returncode == 0)
    check("after a first install sharing is off", was_there or not active())
    sh("apt-get", "-y", "-q", "--no-install-recommends", "install", "smbclient")
    for f in ("Docs", "Look", ".secret", "50%u"):
        sh("runuser", "-u", WHO, "--", "mkdir", f"{home}/{f}")
        sh("runuser", "-u", WHO, "--", "sh", "-c", f"echo hello > '{home}/{f}/file.txt'")
    os.symlink("/etc", home + "/Docs/etc")
    os.symlink("/etc", home + "/link")

    print("-- what is refused")
    check("no turning on without a password", helper("on").returncode != 0)
    check("a short password", helper("password", stdin="short\n").returncode != 0)
    for what, path in (("the whole home folder", home), ("a hidden folder", home + "/.secret"), ("/etc", "/etc"),
                       ("a link to /etc", home + "/link"), ("a way around", home + "/Docs/../../../etc"),
                       ("a folder that is not there", home + "/nothing"), ("a % in the name", home + "/50%u"),
                       ("a new line", home + "/Docs\n[evil]\npath=/"), ("root's home", "/root"), ("a system folder", "/usr/share"), ("/mnt itself", "/mnt")):
        check(what, helper("add", "Test", path, "read").returncode == 2)
    for name in ("global", "Homes", "a]b", "a\n[x]", "a/b", "", " a", "a%u", "print$"):
        check("the name " + repr(name), helper("add", name, home + "/Docs", "read").returncode == 2)
    check("root cannot share", helper("add", "Test", home + "/Docs", "read", uid=1).returncode == 2)

    print("-- sharing")
    before = shadow()
    check("password", helper("password", stdin=SECRET + "\n").returncode == 0)
    check("add, to change", helper("add", "Test één", home + "/Docs", "write").returncode == 0)
    check("add, to look", helper("add", "Test look", home + "/Look", "read").returncode == 0)
    check("the same name twice is refused", helper("add", "test LOOK", home + "/Docs", "read").returncode == 2)
    r = helper("on")
    check("on " + r.stderr, r.returncode == 0 and active())
    time.sleep(2)
    os.chdir("/tmp")
    open("/tmp/lychee-up.txt", "w").write("up")
    check("log in and read", smb("Test één", "get file.txt /tmp/lychee-down.txt"))
    check("write", smb("Test één", "put /tmp/lychee-up.txt up.txt"))
    check("the new file is the person's", os.path.exists(home + "/Docs/up.txt") and os.stat(home + "/Docs/up.txt").st_uid == person.pw_uid)
    check("reading where you may only look", smb("Test look", "get file.txt /tmp/lychee-down.txt"))
    check("no writing where you may only look", not smb("Test look", "put /tmp/lychee-up.txt up.txt"))
    check("a wrong password is refused", not smb("Test één", "ls", OTHER))
    check("nobody gets in as a guest", sh("smbclient", "-N", "//127.0.0.1/Test één", "-c", "ls").returncode != 0)
    check("a link out of the folder is not followed", not smb("Test één", "get etc/passwd /tmp/lychee-down.txt"))
    check("the home folder is not shared", not smb(WHO, "ls") and not smb("homes", "ls"))
    check("access: look", helper("access", "Test één", "read").returncode == 0)
    time.sleep(1)
    check("… and writing is refused", not smb("Test één", "put /tmp/lychee-up.txt up2.txt"))

    os.makedirs(DRIVE + "/closed", mode=0o700)
    check("a folder on a drive in /mnt", helper("add", "Drive", DRIVE, "read").returncode == 0 and smb("Drive", "ls"))
    check("not one you cannot open yourself", helper("add", "Closed", DRIVE + "/closed", "read").returncode == 2)
    helper("remove", "Drive")

    print("-- the login password")
    sh("smbpasswd", "-r", "127.0.0.1", "-U", WHO, "-s", input=f"{SECRET}\n{OTHER}\n{OTHER}\n")
    check("the password for sharing can be changed over the network", smb("Test look", "ls", OTHER) and not smb("Test look", "ls"))
    check("changing the password over the network leaves the login password alone", shadow() == before)
    helper("password", stdin=SECRET + "\n")
    check("and so does Settings", shadow() == before)

    print("-- someone else")
    other = int(os.environ["SUDO_UID"])
    check("cannot stop my sharing", helper("remove", "Test look", uid=other).returncode == 2)
    check("cannot change my access", helper("access", "Test look", "write", uid=other).returncode == 2)
    check("cannot share my folder", helper("add", "Mine", home + "/Docs", "read", uid=other).returncode == 2)

    print("-- stopping")
    check("remove", helper("remove", "Test look").returncode == 0)
    time.sleep(1)
    check("… and it is gone", not smb("Test look", "ls"))
    check("the files are still there", os.path.exists(home + "/Look/file.txt"))
    check("off", helper("off").returncode == 0 and not active())
    check("still off after a restart", sh("systemctl", "is-enabled", "smbd").stdout.strip() == "disabled")
finally:
    sh("userdel", "-r", WHO)
    for d in (DRIVE + "/closed", DRIVE):
        if os.path.isdir(d):
            os.rmdir(d)
    helper("prune")
    left = json.load(open("/var/lib/lychee/shares.json"))
    check("a removed person leaves nothing", WHO not in left["people"] and all(s["owner"] != WHO for s in left["shares"])
          and WHO not in sh("pdbedit", "-L").stdout and home not in open("/etc/samba/lychee.conf").read())
    check("smb.conf includes our file once", open("/etc/samba/smb.conf").read().count("/etc/samba/lychee.conf") == 1)
    if was_on:
        sh("systemctl", "enable", "--now", "smbd")
    for f in ("/tmp/lychee-up.txt", "/tmp/lychee-down.txt"):
        if os.path.exists(f):
            os.remove(f)
print("All good." if not bad else f"{bad} failed.")
sys.exit(bool(bad))
EOF2
scp -q "${SSH_OPTS[@]}" "${TMPDIR:-/tmp}/lychee-share-inner.py" "$PI:/tmp/lychee-share-inner.py"
ssh -t "${SSH_OPTS[@]}" "$PI" 'sudo python3 -B /tmp/lychee-share-inner.py "$HOME/lychee/session"; code=$?; rm -f /tmp/lychee-share-inner.py; exit $code'

"""The queue of Market with the real apt, sudo and helper, as root in the container of tools/market-queue-test.sh apt."""
import fcntl
import hashlib
import json
import os
import re
import shutil
import subprocess
import time
from pathlib import Path

import guard  # tools/market-safe

guard.only_container()
bad = 0
REPO, SHARE, FOLDER = Path("/repo"), Path("/usr/share/lychee/apps"), Path("/run/user/1000/lychee-queue")


def check(what, got, want=True):
    global bad
    print("ok  " if got == want else "FAIL", what, "" if got == want else f"(got {got!r}, not {want!r})", flush=True)
    bad += got != want


def sh(*command, **more):
    return subprocess.run(command, capture_output=True, text=True, **more)


def deb(package, version="1.0", script="", files={}, **control):
    """Makes a package in the source of this test."""
    root = Path("/tmp/build")
    shutil.rmtree(root, ignore_errors=True)
    (root / "DEBIAN").mkdir(parents=True)
    fields = {"Package": package, "Version": version, "Architecture": "all", "Maintainer": "Anna <anna@example.org>", "Description": "A test", **control}
    text = "".join(f"{k}: {v}\n" for k, v in fields.items())
    (root / "DEBIAN/control").write_text(text)
    for file, data in files.items():
        (root / file).parent.mkdir(parents=True, exist_ok=True)
        (root / file).write_bytes(data)
    if script:
        (root / "DEBIAN/postinst").write_text("#!/bin/sh\n" + script)
        (root / "DEBIAN/postinst").chmod(0o755)
    path = REPO / f"{package}_{version}.deb"
    sh("dpkg-deb", "--root-owner-group", "--build", str(root), str(path), check=True)
    data = path.read_bytes()
    with open(REPO / "Packages", "a") as f:
        f.write(f"{text}Filename: ./{path.name}\nSize: {len(data)}\nSHA256: {hashlib.sha256(data).hexdigest()}\n\n")


def version(package):
    out = sh("dpkg-query", "-W", "-f", "${db:Status-Status} ${Version}", package).stdout
    return out.removeprefix("installed ") if out.startswith("installed ") else ""


def anna(code):
    """Runs Python as the person at the Pi, with jobs imported."""
    out = sh("runuser", "-u", "anna", "--", "env", "HOME=/home/anna", "XDG_RUNTIME_DIR=/run/user/1000", "LANG=C.UTF-8", "python3", "-B", "-c",
             f"import sys; sys.path.insert(0, '{SHARE}/market'); import jobs\n" + code)
    if out.returncode:
        print(out.stderr)
    return out.stdout.strip()


def add(*changes, **more):
    anna("".join(f"jobs.add(kind='apt', action={a!r}, package={p!r}, name={p!r}, **{more!r})\n" for a, p in changes))


def state():
    return json.loads((FOLDER / "state.json").read_text())


def until(true, seconds=40):
    end = time.time() + seconds
    while time.time() < end:
        if true():
            return True
        time.sleep(0.05)
    return False


def lychee(number, new=""):
    """The package lychee-desktop with Market's own code and the helper in it."""
    files = {f"usr/share/lychee/apps/{p.relative_to('/apps')}": p.read_bytes() for folder in ("market", "common") for p in Path("/apps", folder).glob("*.py")}
    files["usr/share/lychee/apps/market/jobs.py"] = files["usr/share/lychee/apps/market/jobs.py"] + new.encode()
    files["usr/libexec/lychee/lychee-packages"] = Path("/session/lychee-packages").read_bytes()
    files["etc/sudoers.d/lychee"] = Path("/session/lychee-packages.sudoers").read_bytes()
    deb("lychee-desktop", number, "chmod 755 /usr/libexec/lychee/lychee-packages; chmod 440 /etc/sudoers.d/lychee", files)


REPO.mkdir()
Path("/etc/apt/sources.list.d/debian.sources").unlink()      # only the packages of this test
Path("/etc/apt/sources.list.d/test.list").write_text("deb [trusted=yes] file:/repo ./\n")
# The disk of a container is an overlay, and there lychee-packages rightly refuses to update
Path("/usr/local/bin/findmnt").write_text("#!/bin/sh\necho ext4\n")
Path("/usr/local/bin/findmnt").chmod(0o755)
for command in ("notify-send",):
    Path("/usr/local/bin", command).write_text('#!/bin/sh\nwhile [ $# -gt 2 ]; do shift; done\nprintf "%s\\n%s\\n" "$1" "$2" >> /tmp/told\n')
    Path("/usr/local/bin", command).chmod(0o755)
lychee("3.0")
deb("first-app", script="sleep 2")
deb("second-app")
deb("broken-app", script="exit 1")
deb("third-app", Depends="a-library")
deb("a-library")
deb("removed-app")
deb("leaving", Conflicts="lychee-desktop")
deb("lychee-old", Depends="lychee-desktop (= 2.9)")
sh("useradd", "-m", "-u", "1000", "-s", "/bin/bash", "-G", "sudo", "anna")
Path("/run/user/1000").mkdir(parents=True)
os.chown("/run/user/1000", 1000, 1000)
sh("apt-get", "update")
sh("apt-get", "install", "-y", "lychee-desktop", "removed-app")
check("ready to start", (version("lychee-desktop"), version("removed-app")), ("3.0", "1.0"))

print("-- several jobs, with the real apt")
add(("install", "first-app"), ("install", "no-such-app"), ("install", "leaving"), ("install", "third-app"), ("remove", "removed-app"), ("install", "second-app"))
check("the first is busy, the others wait", until(lambda: [j["state"] for j in state()["jobs"]] == ["running"] + ["waiting"] * 5))
check("its progress comes through", until(lambda: state()["jobs"][0]["progress"] >= 40 or len(state()["jobs"]) < 6))
ended = lambda: until(lambda: all(j["state"] == "failed" for j in state()["jobs"]))
check("it ends", ended())
check("installed, with what it needs", [version(p) for p in ("first-app", "second-app", "third-app", "a-library")], ["1.0"] * 4)
check("removed", version("removed-app"), "")
check("the ones that did not work", [j["package"] for j in state()["jobs"]], ["no-such-app", "leaving"])
check("with the words of apt", "no-such-app" in state()["jobs"][0]["error"], True)
check("Lychee stays", version("lychee-desktop"), "3.0")
check("the notification", until(lambda: Path("/tmp/told").exists()) and Path("/tmp/told").read_text().splitlines()[:2],
      ["Market is finished", "Installed: first-app, third-app, second-app"])
anna("for j in jobs.read()['jobs']: jobs.take_out(j['id'])")

print("-- another program is busy with apt")
add(("remove", "second-app"))
ended()
lock = open("/var/lib/dpkg/lock-frontend", "w")
fcntl.lockf(lock, fcntl.LOCK_EX)        # as the automatic updates do
add(("install", "second-app"))
check("the lock of apt is seen, and it waits", until(lambda: state()["hold"], 5) and state()["jobs"][0]["state"], "waiting")
time.sleep(1.5)
check("nothing is installed", version("second-app"), "")
lock.close()
check("then it goes on", ended() and version("second-app"), "1.0")
pattern = re.search(r'bool\(re\.search\(r"([^"]+)"', Path("/apps/market/jobs.py").read_text())[1]
lock = open("/var/cache/apt/archives/lock", "w")
fcntl.lockf(lock, fcntl.LOCK_EX)
out = sh("apt-get", "install", "-y", "--reinstall", "second-app", env={**os.environ, "LC_ALL": "C.UTF-8"})
check("what apt says itself is recognised", bool(re.search(pattern, out.stderr)))
lock.close()

print("-- Lychee itself is updated while the queue runs")
lychee("3.1", "\n# the new program\n")
deb("first-app", "1.1", "sleep 1")
deb("last-app")
sh("apt-get", "update")
add(("upgrade", "*"), ("install", "last-app"))
check("it goes on to the end", ended() and state()["jobs"], [])
check("everything is there", [version(p) for p in ("lychee-desktop", "first-app", "last-app")], ["3.1", "1.1", "1.0"])
check("with the new program", (SHARE / "market/jobs.py").read_text().endswith("# the new program\n"))
check("nothing is half done", sh("dpkg", "--audit").stdout, "")
check("one notification for both", until(lambda: "last-app" in Path("/tmp/told").read_text()) and Path("/tmp/told").read_text().splitlines()[-3:],
      ["Market is finished", "The updates are installed.", "Installed: last-app"])

print("-- an app that does not fit with this Lychee, as after installing from an image")
add(("install", "lychee-old"), ("install", "second-app"))
ended()
error = next(j["error"] for j in state()["jobs"] if j["package"] == "lychee-old")
print(error)
pattern = re.search(r're\.search\("([^"]+)", err\)', Path("/apps/market/market.py").read_text())[1]
check("Market knows these words of apt", bool(re.search(pattern, error)))
check("the next one is done", version("second-app"), "1.0")

print("-- removing one of ours, with what was only there for it")
deb("shared-library")
deb("own-library")
deb("old-program", Depends="shared-library")      # was left over already; somebody may still use it
deb("lychee-toy", Depends="shared-library, own-library")
sh("apt-get", "update")
sh("apt-get", "install", "-y", "old-program", "lychee-toy")
sh("apt-mark", "auto", "old-program")
marks = Path("/var/lib/apt/extended_states").read_text()
add(("remove", "lychee-toy"), tidy=True)
ended()
check("gone with its own library", [version(p) for p in ("lychee-toy", "own-library")], ["", ""])
check("what was left over already stays, with what it needs", [version(p) for p in ("old-program", "shared-library")], ["1.0", "1.0"])
check("still marked as before", "old-program" in sh("apt-mark", "showauto").stdout)

print("-- what may not go without a password")
for args in (("file", "0" * 64), ("source", "add"), ("source", "remove", "market-x.sources")):
    out = sh("runuser", "-u", "anna", "--", "sudo", "-n", "/usr/libexec/lychee/lychee-packages", *args)
    check(" ".join(args[:1]), (out.returncode, "password is required" in out.stderr), (1, True))
raise SystemExit(1 if bad else 0)

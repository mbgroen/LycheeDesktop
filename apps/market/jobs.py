#!/usr/bin/env python3
"""The queue of Market: what has to be installed, removed or updated, one thing after another.

It is a small program of its own, so it goes on when the window of Market closes. Market puts a job in
the state file and starts it; it does the jobs, sends a notification and ends when nothing waits any more.
It runs as yourself and becomes root only through the helpers that Market already used, with their own
sudo rules. Without Qt: it is small, and the shell can ask it something quickly.

    jobs.py run              do what waits (a second one ends at once)
    jobs.py busy             what is being done now, in words; nothing when nothing is. Also what the queue
                             of someone else does (Switch person)
    jobs.py then ACTION      reboot, poweroff or logout: at once, or after the job that is busy

In $XDG_RUNTIME_DIR/lychee-queue, all gone after a restart:
    state.json   {"jobs": […], "done": […], "hold", "after", "last", "told"}; only changed inside change(). A job is
                 {"id", "kind", "action", "package", "name", "icon", "state": waiting, running or failed, "error",
                 "progress", "step"}, the first one is done first; "done" are the last ones that went well
    runner       locked by the program that does the jobs, so there is only one
    turn         locked while something is being changed: by it, or by Market for what asks for your password
    watching     locked by a window of Market that you are looking at: then no notification is needed

A new kind of software is a new class in KINDS, with the same three functions.
"""
import contextlib
import fcntl
import json
import os
import re
import shutil
import subprocess
import sys
import threading
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))

import flathub   # noqa: E402
from hardware import computer    # noqa: E402
from languages import _          # noqa: E402
from people import INSTALLER, guarded   # noqa: E402

HELPERS = Path("/usr/libexec/lychee")
CACHE = Path.home() / ".cache" / "lychee"
FOLDER = Path(os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}") / "lychee-queue"
BOOTLOADER_WAITS = Path("/run/rpi-eeprom-update-pending")
TEST = os.environ.get("LYCHEE_TEST")
LEAVING = {"reboot": ["systemctl", "reboot"], "poweroff": ["systemctl", "poweroff"], "logout": ["labwc", "--exit"]}


# ---- the state -----------------------------------------------------------------

def read():
    """The queue as it is now."""
    try:
        state = json.loads((FOLDER / "state.json").read_text())
    except (OSError, ValueError):
        state = {}
    return {"jobs": [], "done": [], "hold": False, "after": "", "last": 0, "told": [], **(state if isinstance(state, dict) else {})}


@contextlib.contextmanager
def change():
    """The queue, to change it: nobody else does at the same time, and nobody reads half of it."""
    FOLDER.mkdir(mode=0o700, parents=True, exist_ok=True)
    with open(FOLDER / "lock", "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        state = read()
        yield state
        new = FOLDER / "state.new"
        new.write_text(json.dumps(state))
        os.replace(new, FOLDER / "state.json")


def hold_lock(name, shared=False):
    """The open file when this lock is free (closing it lets go), else None."""
    FOLDER.mkdir(mode=0o700, parents=True, exist_ok=True)
    file = open(FOLDER / name, "w")
    try:
        fcntl.flock(file, (fcntl.LOCK_SH if shared else fcntl.LOCK_EX) | fcntl.LOCK_NB)
        return file
    except OSError:
        file.close()
        return None


def running():
    """Whether the program that does the jobs is there."""
    file = hold_lock("runner")
    if file:
        file.close()
    return file is None


def start():
    """Starts that program, apart from Market. When there is one already, it ends at once."""
    subprocess.Popen([sys.executable, "-B", str(HERE / "jobs.py"), "run"], cwd="/", start_new_session=True,
                     stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def enqueue(state, job):
    """Puts the job at the end. Not twice; and what is the opposite of a job that still waits only takes
    that one out. True when something was added."""
    same = [j for j in state["jobs"] if (j["kind"], j["package"]) == (job["kind"], job["package"])]
    for old in same:
        if old["state"] == "failed":
            state["jobs"].remove(old)
        elif old["action"] == job["action"]:
            return False
        elif old["state"] == "waiting":
            state["jobs"].remove(old)
            return False
    state["last"] += 1
    state["jobs"].append({"name": job["package"], "icon": "", **job, "id": state["last"], "state": "waiting",
                          "error": "", "progress": 0, "step": "", "since": time.time()})
    return True


def add(**job):
    with change() as state:
        enqueue(state, job)
    start()


def take_out(number):
    """Takes out a job that waits or has failed. What is being done is never broken off."""
    with change() as state:
        state["jobs"] = [j for j in state["jobs"] if j["id"] != number or j["state"] == "running"]


# ---- the kinds of software -----------------------------------------------------

def bootloader():
    """The Pi's bootloader: {} when there is nothing to do, else {"from", "to", "waiting"}.
    "waiting" means it is installed and works from the next restart. No root needed."""
    if not computer()["bootloader"]:
        return {}
    try:
        out = subprocess.run(["rpi-eeprom-update"], capture_output=True, text=True,
                             env=dict(os.environ, LC_ALL="C"))
    except OSError:
        return {}
    waiting = BOOTLOADER_WAITS.exists()
    if out.returncode != 1 and not waiting:     # 1: a newer one is ready
        return {}

    def date(key):
        m = re.search(rf"^\s*{key}:.*\((\d+)\)", out.stdout, re.M)
        return time.strftime("%Y-%m-%d", time.localtime(int(m.group(1)))) if m else ""

    return {"from": date("CURRENT"), "to": date("LATEST"), "waiting": waiting}


def sudo():
    """The command sudo. In a test never the real one: a test once removed apps of the test Pi."""
    return "false" if TEST and os.path.realpath(shutil.which("sudo") or "/nowhere").startswith(("/usr/", "/bin/")) else "sudo"


def helper(args, tell):
    """Runs a root helper to its end and passes on its progress: (did it work, what it said about that)."""
    if sudo() != "sudo":
        return False, "a test never changes the software of the computer it runs on"
    return follow(["sudo", "-n", str(HELPERS / args[0]), *args[1:]], tell)


def follow(command, tell):
    try:
        proc = subprocess.Popen(command, stdin=subprocess.DEVNULL,
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, errors="replace")
    except OSError as e:
        return False, str(e)
    for line in proc.stdout:
        word, _space, rest = line.strip().partition(" ")
        percent, _space, step = rest.partition(" ")
        if word == "progress" and percent.isdigit():
            tell(int(percent), step)
    err = proc.stderr.read().strip()    # a line or two: apt's own words stay in the helper
    return proc.wait() == 0, err


def locked(paths):
    """Whether a program has locked one of these files. apt's files are root's, but everyone may see who
    has locked what (/proc/locks). Missing one is no harm: apt then waits itself, see Packages.busy."""
    files = set()
    for path in paths:
        try:
            s = os.stat(path)
            files.add(f"{os.major(s.st_dev):02x}:{os.minor(s.st_dev):02x}:{s.st_ino}")
        except OSError:
            pass
    try:
        return any(files & set(line.split()) for line in open("/proc/locks") if "->" not in line)
    except OSError:
        return False


class Packages:
    """Packages of apt, with lychee-packages. Jobs: install, remove (with "tidy": also what was only there
    for it) and upgrade, all updates with the bootloader."""
    files = ["/var/lib/dpkg/lock-frontend", "/var/lib/dpkg/lock"]

    @classmethod
    def free(cls, job):
        """Whether this can start: the automatic updates, Setup or a Terminal can be busy."""
        return not locked(os.environ["LYCHEE_LOCKS"].split(":") if TEST and "LYCHEE_LOCKS" in os.environ else cls.files)

    @staticmethod
    def busy(err):
        """Whether it only failed because another program was first: then it waits again."""
        return bool(re.search(r"Could not get lock|Unable to (acquire|lock)|is another process using it", err))

    @staticmethod
    def run(job, tell):
        if job["action"] != "upgrade":
            return helper(["lychee-packages", job["action"], *(["--tidy"] if job.get("tidy") else []), job["package"]], tell)
        ok, err = helper(["lychee-packages", "upgrade"], tell)
        boot = bootloader() if ok else {}       # asked after the updates: they can bring a newer one
        if boot and not boot["waiting"]:
            tell(100, _("Bootloader"))
            ok, err = helper(["lychee-boot", "firmware", "update"], tell)
        return ok, err


class Refresh(Packages):
    """The newest lists of software. Nobody asked for it, so it is not in the list on the screen."""
    files = ["/var/lib/apt/lists/lock"]

    @staticmethod
    def run(job, tell):
        return helper(["lychee-packages", "refresh"], tell)


class Flathub:
    """Apps from Flathub, for you alone, with flathub.py: no root and no password. Only Flatpak itself is a
    package, which comes with the first one. Jobs: install, remove (with "data" and "unused") and upgrade;
    the package "flatpak:" stands for Flathub itself, to turn it on."""
    busy = Packages.busy

    @staticmethod
    def free(job):
        return flathub.here() or Packages.free(job)

    @staticmethod
    def program(args, tell):
        own = os.environ.get("LYCHEE_FLATHUB_PROGRAM") if TEST else None      # a pretend one
        return follow([*([own] if own else [sys.executable, "-B", str(HERE / "flathub.py")]), *args], tell)

    @classmethod
    def run(cls, job, tell):
        app = job["package"].removeprefix(flathub.PREFIX)
        if job["action"] == "upgrade":
            return cls.program(["upgrade"], tell)
        if job["action"] == "remove":
            return cls.program(["remove", *(f"--{extra}" for extra in ("data", "unused") if job.get(extra)), app], tell)
        if not flathub.here():
            ok, err = helper(["lychee-packages", "install", *flathub.PACKAGES], lambda percent, _step: tell(percent // 10, "Flatpak"))
            if not ok:
                return ok, err
        if not flathub.chosen() or not app:
            tell(10, _("Getting the newest list of software…"))
            ok, err = cls.program(["setup"], lambda *_a: None)
            if not ok:
                return ok, err
            flathub.choose(True)
        return cls.program(["install", app], tell) if app else (True, "")


KINDS = {"apt": Packages, "refresh": Refresh, "flatpak": Flathub}


# ---- doing them ----------------------------------------------------------------

class Inhibitor:
    """The Pi does not restart or turn off while software is being installed (also not with systemctl
    in a Terminal, which says why)."""
    def __init__(self):
        self.proc = None

    def on(self):
        if self.proc is None:
            try:        # cat ends when this program does, and the inhibitor with it
                self.proc = subprocess.Popen(["systemd-inhibit", "--what=shutdown", "--mode=block", f"--who={INSTALLER}",
                                              "--why=" + _("Software is being installed or removed."), "cat"],
                                             stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            except OSError:
                pass

    def off(self):
        if self.proc is not None:
            self.proc.stdin.close()
            self.proc.wait()
            self.proc = None


def notify(title, body=""):
    try:
        subprocess.run(["notify-send", "-a", _("Market"), "-i", str(HERE / "market.svg"), "-h", "string:desktop-entry:lychee-market",
                        title, body], timeout=10, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except (OSError, subprocess.TimeoutExpired):
        pass


def summary(told):
    """What was done, in words: [[what happened, name], …]."""
    lines = []
    for what, text in (("install", _("Installed: %1")), ("remove", _("Removed: %1")), ("failed", _("Did not work: %1"))):
        names = [name for happened, name in told if happened == what]
        if names:
            lines.append(text.replace("%1", ", ".join(names)))
    if any(happened == "upgrade" for happened, _name in told):
        lines.insert(0, _("The updates are installed."))
    return "\n".join(lines)


class Teller(threading.Thread):
    """Notes how far a job is, four times a second at most: apt says much more."""
    def __init__(self, number):
        super().__init__(daemon=True)
        self.number, self.now, self.ended = number, None, threading.Event()
        self.start()

    def __call__(self, progress, step):
        self.now = progress, step

    def run(self):
        told = None
        while not self.ended.wait(0.25):
            if self.now != told:
                told = self.now
                with change() as state:
                    for job in state["jobs"]:
                        if job["id"] == self.number:
                            job["progress"], job["step"] = told

    def end(self):
        self.ended.set()
        self.join()


def stamp():
    try:
        s = (HERE / "jobs.py").stat()
        return s.st_ino, s.st_mtime_ns
    except OSError:
        return None


def run():
    with change() as state:
        for _try in range(5):           # running() holds this lock for a moment too
            mine = hold_lock("runner")
            if mine:
                break
            time.sleep(0.05)
        else:
            return
        for job in state["jobs"]:       # the one before was broken off: it is done again
            if job["state"] == "running":
                job["state"] = "waiting"
    made, guard = stamp(), Inhibitor()
    while True:
        # An update of Lychee replaced this program: go on with the new one
        if made and stamp() not in (made, None):
            guard.off()
            os.execv(sys.executable, [sys.executable, "-B", str(HERE / "jobs.py"), "run"])      # lets go of the locks
        with change() as state:
            job = next((j for j in state["jobs"] if j["state"] == "waiting"), None)
            after, told = state["after"], state["told"]
            if after or not job:        # inside change(): a job that is added now starts a new one
                state.update(after="", told=[], hold=False, jobs=[j for j in state["jobs"] if j["state"] == "failed"])
                mine.close()
                break
            kind, number = KINDS.get(job["kind"]), job["id"]
            turn = hold_lock("turn")
            if turn and kind and not kind.free(job):
                turn.close()
                turn = None
            state["hold"] = not turn
            if turn:
                job.update(state="running", progress=0, step="")
        if not turn:
            time.sleep(1)
            continue
        if job["kind"] != "refresh":
            guard.on()
        tell = Teller(number)
        try:
            ok, err = kind.run(job, tell) if kind else (False, "unknown kind of software")
        except Exception as e:      # the rest goes on
            ok, err = False, repr(e)
        tell.end()
        again = not ok and kind and kind.busy(err)
        with change() as state:
            job = next(j for j in state["jobs"] if j["id"] == number)
            if again:
                job.update(state="waiting", progress=0, step="")
                state["hold"] = True
            elif ok or job["kind"] == "refresh":
                state["jobs"].remove(job)
                state["done"] = [*state["done"], {**job, "state": "done" if ok else "failed"}][-50:]
            else:
                job.update(state="failed", error=err, progress=0, step="")
            if not again and job["kind"] != "refresh":
                state["told"].append([job["action"] if ok else "failed", job["name"]])
        turn.close()
        if again:
            time.sleep(5)
    if told:
        # The top bar counts the updates again (shell/SoftwareUpdates.qml watches this file)
        with contextlib.suppress(OSError):
            counted = CACHE / "updates"
            counted.write_text(counted.read_text())
    if after:
        guard.off()
        leave(after)
        return
    if told:
        watched = hold_lock("watching")
        if watched:
            watched.close()
            notify(_("Market is finished"), summary(told))
    guard.off()


# ---- restarting, turning off and logging out -------------------------------------

def doing(job):
    """What this job does, in words."""
    if job["action"] == "upgrade":
        return _("Installing updates")
    return (_("Removing %1") if job["action"] == "remove" else _("Installing %1")).replace("%1", job["name"])


def changing():
    """Whether software is being changed for you now, by the queue or by Market itself (a file, a source)."""
    turn = hold_lock("turn")
    if turn:
        turn.close()
    return turn is None and not any(j["state"] == "running" and j["kind"] == "refresh" for j in read()["jobs"])


def busy():
    """What is being done now, in words, or ""."""
    if changing():
        job = next((j for j in read()["jobs"] if j["state"] == "running"), None)
        return doing(job) if job else _("Software is being installed or removed.")
    return _("Someone else on this Pi is installing software.") if guarded() else ""


def leave(action):
    while changing() or action != "logout" and guarded():
        time.sleep(1)
    subprocess.Popen(LEAVING[action], start_new_session=True)


def then(action):
    """Restarts, turns off or logs out as soon as that does no harm."""
    what = busy()
    if what:
        notify(what, {"reboot": _("The Pi restarts as soon as this is finished."),
                      "poweroff": _("The Pi turns off as soon as this is finished."),
                      "logout": _("You are logged out as soon as this is finished.")}[action])
    with change() as state:     # the queue does it itself after this job, and leaves the rest
        theirs = running() and any(j["state"] == "running" and j["kind"] != "refresh" for j in state["jobs"])
        if theirs:
            state["after"] = action
    if not theirs:
        leave(action)


def main():
    command = sys.argv[1:]
    if command == ["run"]:
        run()
    elif command == ["busy"]:
        print(busy())
    elif len(command) == 2 and command[0] == "then" and command[1] in LEAVING:
        then(command[1])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()

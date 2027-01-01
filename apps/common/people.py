"""Who has a desktop open on this Pi: with Switch person that can be several people at once. And restarting
without harm to them, or to software that is being installed."""
import json
import os
import pwd
import subprocess
import sys
from pathlib import Path

INSTALLER = "Market"        # the name under which the queue of Market keeps the Pi on (apps/market/jobs.py)


def desktops(said):
    """The user names in what `loginctl show-session` says, a block of lines for each session: those at the
    screen, not over SSH and not the login screen itself. Someone who logged out can stay in the list for
    a while as "closing", when a helper of the desktop still runs: they have nothing open."""
    found = set()
    for block in said.split("\n\n"):
        session = dict(line.split("=", 1) for line in block.splitlines() if "=" in line)
        if session.get("Name") and session.get("Seat") and session.get("Class") == "user" and session.get("State") != "closing":
            found.add(session["Name"])
    return sorted(found)


def logged_in():
    def ask(*words):
        return subprocess.run(["loginctl", *words], capture_output=True, text=True, timeout=5).stdout
    try:
        ids = [line.split()[0] for line in ask("list-sessions", "--no-legend").splitlines() if line.strip()]
        # A session can end between the two questions: the others are still answered
        return desktops(ask("show-session", *ids, "-p", "Name", "-p", "Seat", "-p", "Class", "-p", "State")) if ids else []
    except (OSError, subprocess.TimeoutExpired):
        return []


def guarded():
    """Whether someone else is installing software with Market, and so keeps the Pi on."""
    try:
        out = subprocess.run(["busctl", "--json=short", "call", "org.freedesktop.login1", "/org/freedesktop/login1",
                              "org.freedesktop.login1.Manager", "ListInhibitors"], capture_output=True, text=True, timeout=5)
        return any(who == INSTALLER and mode == "block" and uid != os.getuid()
                   for _what, who, _why, mode, uid, _pid in json.loads(out.stdout)["data"][0])
    except (OSError, ValueError, KeyError, IndexError, TypeError, subprocess.TimeoutExpired):
        return False


def restart_pi():
    """Restarts the Pi. When someone else still has programs open, or software is being installed, the window
    of the power button asks first and says so (shell/PowerDialog.qml)."""
    me = pwd.getpwuid(os.getuid()).pw_name
    code = Path(os.environ.get("LYCHEE_DIR") or Path(__file__).resolve().parent.parent.parent)
    jobs = [sys.executable, "-B", str(code / "apps/market/jobs.py")]
    if [name for name in logged_in() if name != me] or subprocess.run([*jobs, "busy"], stdout=subprocess.PIPE).stdout.strip():
        shell = code / "shell"
        try:
            if subprocess.run(["qs", "-p", str(shell), "ipc", "call", "power", "ask"], timeout=5,
                              stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0:
                return
        except (OSError, subprocess.TimeoutExpired):
            pass
    subprocess.Popen([*jobs, "then", "reboot"], start_new_session=True)     # not in the middle of an installation

"""Who has a desktop open on this Pi: with Switch person that can be several people at once."""
import os
import pwd
import subprocess
from pathlib import Path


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


def restart_pi():
    """Restarts the Pi. When someone else still has programs open, the window of the power button asks
    first and names them (shell/PowerDialog.qml)."""
    me = pwd.getpwuid(os.getuid()).pw_name
    if [name for name in logged_in() if name != me]:
        shell = Path(os.environ.get("LYCHEE_DIR") or Path(__file__).resolve().parent.parent.parent) / "shell"
        try:
            if subprocess.run(["qs", "-p", str(shell), "ipc", "call", "power", "ask"], timeout=5,
                              stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0:
                return
        except (OSError, subprocess.TimeoutExpired):
            pass
    subprocess.Popen(["systemctl", "reboot"], start_new_session=True)

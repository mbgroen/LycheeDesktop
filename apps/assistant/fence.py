"""The fence around the assistant (bubblewrap).

Being asked for permission is not a fence: whatever the assistant is allowed to run could do
more than it said. So goose, and every command it starts, sees only:

- the programs of the system (/usr), read-only;
- the one folder the user chose, at its own path, to read and write;
- its own conversations, and its settings read-only;
- the files that the user added to this conversation (files.py), read-only;
- the socket of the gate (gate.py). There is no network at all, and no session bus, keyring,
  screen or other files of the user.

Only when the user turns the internet on for a conversation does it get a network: one of its own,
made by pasta (the package passt), as an extension can have. The internet and the home network can
be reached, the services of the Pi itself cannot.

sudo does not work in here: bubblewrap sets "no new privileges". That matters, since several
helpers of Lychee need no password (session/*.sudoers).
"""
import os
import shutil

GOOSE = "/usr/lib/lychee-goose/goose"
INSIDE = "/lychee"             # goose's own things inside the fence
FILES = INSIDE + "/files"      # what the user added to the conversation
RESOLVER = "169.254.1.1"       # inside a network of pasta: it asks the resolver of the Pi
PORT = 8127                    # where relay.py listens, inside only

# Few files of /etc: names, the clock, how programs find their libraries, and the public
# certificates (goose does not start a request without them, even to this fence's own address)
ETC = ["alternatives", "group", "ld.so.cache", "ld.so.conf", "ld.so.conf.d", "localtime",
       "nsswitch.conf", "passwd", "python3", "python3.13", "ssl/certs", "timezone"]
# Folders of the user that something runs from by itself
RUNS_ITSELF = ["bin", "lychee"]


class FenceError(Exception):
    """str(error) is a code, for the texts of the window: folder-missing, folder-home…"""


def check_folder(folder, home=None, write=True):
    """The real path of a folder the assistant (or an extension) may work in, or a FenceError."""
    home = os.path.realpath(home or os.path.expanduser("~"))
    real = os.path.realpath(folder)
    if not os.path.isdir(real):
        raise FenceError("folder-missing")
    if home == real or home.startswith(real.rstrip("/") + "/"):
        raise FenceError("folder-home")      # everything of the user, keys and settings too
    if not os.access(real, os.R_OK | os.X_OK | (os.W_OK if write else 0)):
        raise FenceError("folder-closed")
    if real.startswith(home + "/"):
        parts = os.path.relpath(real, home).split("/")
        if parts[0] in RUNS_ITSELF:
            raise FenceError("folder-system")
    elif real.startswith(("/media/", "/mnt/", "/run/media/")):
        parts = real.split("/")[1:]
    else:
        raise FenceError("folder-system")
    if any(part.startswith(".") for part in parts):
        raise FenceError("folder-hidden")    # settings, and files that run at login
    return real


def check_reach(path, write=True):
    """A folder, or one file that the user chose for an extension: that may also be a hidden one,
    such as a key for SSH, but never the keyring or what the assistant keeps."""
    real = os.path.realpath(path)
    if not os.path.isfile(real):
        return check_folder(path, write=write)
    home = os.path.realpath(os.path.expanduser("~"))
    if not os.access(real, os.R_OK | (os.W_OK if write else 0)):
        raise FenceError("folder-closed")
    if not real.startswith((home + "/", "/media/", "/mnt/", "/run/media/")):
        raise FenceError("folder-system")
    if real.startswith((home + "/.local/share/keyrings/", home + "/.local/share/lychee/")):
        raise FenceError("folder-hidden")
    return real


def system():
    """The programs of the system, read-only, and the few files of /etc they need."""
    line = ["--ro-bind", "/usr", "/usr"]
    for name in ("bin", "sbin", "lib", "lib64"):
        if os.path.islink("/" + name):
            line += ["--symlink", os.readlink("/" + name), "/" + name]
    for name in ETC:
        line += ["--ro-bind-try", "/etc/" + name, "/etc/" + name]
    return line


def has_network():
    """Can something in a fence have a network?"""
    return shutil.which("pasta") is not None


def network(state):
    """A network of its own for a fence: (what comes before bwrap, what its command line gets).
    A FenceError when that cannot be."""
    if not has_network():
        raise FenceError("net-missing")
    folder = os.path.join(state, "extensions")
    os.makedirs(folder, mode=0o700, exist_ok=True)
    resolver = os.path.join(folder, "resolv.conf")
    with open(resolver, "w") as file:
        file.write(f"nameserver {RESOLVER}\n")
    return (["pasta", "--config-net", "--no-map-gw", "--dns-forward", RESOLVER, "-t", "none", "-u", "none",
             "-T", "none", "-U", "none", "-q", "--"], ["--share-net", "--ro-bind", resolver, "/etc/resolv.conf"])


def command(folder, state, sockets, environment, goose=None, files="", online=False):
    """The command line that starts goose behind the fence.

    folder: from check_folder(); state: folder with config, data and state of goose;
    sockets: folder with the socket of the gate; environment: what goose gets, all of it;
    files: folder with what the user added; online: with the internet.
    """
    home = os.path.realpath(os.path.expanduser("~"))
    here = os.path.dirname(os.path.realpath(__file__))
    line = ["bwrap", "--unshare-all", "--unshare-user", "--disable-userns", "--die-with-parent",
            "--new-session", "--cap-drop", "ALL", "--clearenv", "--hostname", "lychee",
            *system()]
    if online:
        before, more = network(state)
        line = [*before, *line, "--uid", str(os.getuid()), "--gid", str(os.getgid()), *more]
    line += ["--proc", "/proc", "--dev", "/dev", "--tmpfs", "/tmp", "--tmpfs", home,
             "--ro-bind", goose or GOOSE, INSIDE + "/goose",
             "--ro-bind", os.path.join(here, "relay.py"), INSIDE + "/relay.py",
             "--ro-bind", os.path.join(state, "config"), INSIDE + "/config",
             "--bind", os.path.join(state, "data"), INSIDE + "/data",
             "--bind", os.path.join(state, "state"), INSIDE + "/state",
             *(["--ro-bind", files, FILES] if files else []),
             "--ro-bind", sockets, "/run/lychee",
             "--bind", folder, folder, "--remount-ro", "/", "--chdir", folder]
    inside = {"PATH": "/usr/bin:/bin", "HOME": home, "SHELL": "/bin/bash", "TMPDIR": "/tmp",
              "GOOSE_PATH_ROOT": INSIDE, **environment}
    for name, value in inside.items():
        line += ["--setenv", name, value]
    return line + ["/usr/bin/python3", "-I", INSIDE + "/relay.py", str(PORT),
                   "/run/lychee/gate.sock", INSIDE + "/goose", "acp"]

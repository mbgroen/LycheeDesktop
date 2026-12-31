"""Extension files (.mcpb, "MCP Bundle"): a zip with a program and a manifest.json that says who made
it, how it starts and which settings it wants. The format: github.com/modelcontextprotocol/mcpb.

Nothing in such a file is trusted. Reading it starts nothing; unpacking writes only ordinary files
inside one new folder; and it runs in the fence of extensions.py, where it is /extension, read-only.
What it says about itself (its maker too) is only what it says. This knows nothing of Qt.
"""
import errno
import json
import os
import platform
import re
import shutil
import stat
import struct
import subprocess
import zipfile

INSIDE = "/extension"          # where its files are in its fence
LARGEST, UNPACKED, MOST = 500 * 1024 ** 2, 1024 ** 3, 60_000      # the file, its contents, how many files
MANIFEST = 4 * 1024 ** 2
KEY = re.compile(r"[A-Za-z0-9_][A-Za-z0-9_.-]{0,60}")
VARIABLE = re.compile(r"\$\{([^${}]+)\}")
NATIVE = re.compile(r"\.(node|so(\.\d+)*|dylib|dll|exe|pyd)$", re.I)
MACHINES = {"aarch64": 183, "arm64": 183, "x86_64": 62, "armv7l": 40, "armv6l": 40}      # in the head of a program


class BundleError(Exception):
    """str(error) is a code; addons.py has the texts."""

    def __init__(self, code, detail=""):
        super().__init__(code)
        self.detail = detail


# ---- reading ------------------------------------------------------------------------------

def _open(path):
    try:
        if os.path.getsize(path) > LARGEST:
            raise BundleError("mcpb-large")
        archive = zipfile.ZipFile(path)
    except (OSError, zipfile.BadZipFile, ValueError):
        raise BundleError("mcpb-broken") from None
    entries = archive.infolist()
    if len(entries) > MOST or sum(e.file_size for e in entries) > UNPACKED:
        archive.close()
        raise BundleError("mcpb-large")
    return archive, entries


def look(path):
    """What a file says about itself: see understand(). Nothing is unpacked."""
    archive, entries = _open(path)
    with archive:
        try:
            entry = archive.getinfo("manifest.json")
            if entry.file_size > MANIFEST:
                raise BundleError("mcpb-large")
            with archive.open(entry) as file:
                about = understand(json.loads(file.read(MANIFEST + 1).decode("utf-8-sig")))
            own, foreign = [], False
            for e in entries:
                if NATIVE.search(e.filename) or about["type"] == "binary" and _same(e.filename, _program(about)):
                    with archive.open(e) as file:
                        (own.append(e.filename) if _ours(file.read(20)) else None)
                    foreign = foreign or e.filename not in own
        except BundleError:
            raise
        except (KeyError, OSError, ValueError, RuntimeError, NotImplementedError, zipfile.BadZipFile, EOFError, zipfile.zlib.error):
            raise BundleError("mcpb-broken") from None
    if about["type"] == "binary" and not any(_same(n, _program(about)) for n in own):
        raise BundleError("mcpb-other")
    about["foreign"] = foreign and not own      # it has parts for other computers and none for this one
    about["size"] = sum(e.file_size for e in entries)
    return about


def _ours(head):
    """Is this a program for the processor of this computer?"""
    if len(head) < 20 or head[:4] != b"\x7fELF":
        return head[:2] == b"#!"
    return struct.unpack("<H" if head[5] == 1 else ">H", head[18:20])[0] == MACHINES.get(platform.machine())


def _same(name, program):
    return os.path.normpath(name) == os.path.normpath(program)


def _program(about):
    """The program of a file of the type "binary", as a path in the file."""
    word = about["command"].replace("${__dirname}", ".")
    return word if "/" in word else about["entry"] or word


def _text(value, most=300):
    return value.strip()[:most] if isinstance(value, str) else ""


def understand(raw):
    """The parts of a manifest that are used here, each checked."""
    if not isinstance(raw, dict) or not isinstance(raw.get("server"), dict):
        raise BundleError("mcpb-broken")
    server = raw["server"]
    kind = server.get("type")
    name = _text(raw.get("name"), 100)
    if not name or kind not in ("node", "python", "binary", "uv"):
        raise BundleError("mcpb-broken")
    fits = raw.get("compatibility") if isinstance(raw.get("compatibility"), dict) else {}
    where = fits.get("platforms")
    if isinstance(where, list) and where and "linux" not in where:
        raise BundleError("mcpb-platform", {("darwin",): "macOS", ("win32",): "Windows"}.get(tuple(where), "macOS, Windows"))
    runs = server.get("mcp_config") if isinstance(server.get("mcp_config"), dict) else {}
    here = runs.get("platform_overrides")
    here = here.get("linux") if isinstance(here, dict) and isinstance(here.get("linux"), dict) else {}
    args = here.get("args", runs.get("args"))
    env = {**(runs.get("env") if isinstance(runs.get("env"), dict) else {}), **(here.get("env") if isinstance(here.get("env"), dict) else {})}
    entry, command = _text(server.get("entry_point"), 500), _text(here.get("command") or runs.get("command"), 500)
    if not command:
        command, args = {"node": "node", "python": "python3"}.get(kind, entry), [entry] if kind in ("node", "python") else []
    args = [str(a) for a in args if isinstance(a, (str, int, float))] if isinstance(args, list) else []
    if not (entry if kind == "uv" else command):
        raise BundleError("mcpb-broken")
    author = raw.get("author") if isinstance(raw.get("author"), dict) else {}
    needs = fits.get("runtimes") if isinstance(fits.get("runtimes"), dict) else {}
    fields = _fields(raw.get("user_config"))
    secrets = {f["key"] for f in fields if f["secret"]}
    # Everyone on the Pi can see a command line
    if any(v.removeprefix("user_config.") in secrets for a in [command, *args] for v in VARIABLE.findall(a)):
        raise BundleError("mcpb-secret")
    tools = [{"name": _text(t.get("name"), 80), "about": _text(t.get("description"))} for t in raw.get("tools") or []
             if isinstance(t, dict) and _text(t.get("name"))][:300] if isinstance(raw.get("tools"), list) else []
    website = next((w for w in (_text(raw.get("homepage")), _text(author.get("url"))) if re.match(r"https?://[^\s/]", w)), "")
    return {"name": name, "title": _text(raw.get("display_name"), 60) or name[:60], "version": _text(raw.get("version"), 40),
            "about": _text(raw.get("description"), 600), "author": _text(author.get("name"), 100), "website": website,
            "type": kind, "entry": entry, "command": command, "args": args,
            "env": {k: str(v) for k, v in env.items() if isinstance(v, (str, int, float)) and re.fullmatch(r"[A-Za-z_]\w{0,100}", k)},
            "node": _text(needs.get("node"), 60), "python": _text(needs.get("python"), 60), "fields": fields, "tools": tools}


def _fields(raw):
    fields = []
    for key, f in (raw.items() if isinstance(raw, dict) else ()):
        if not isinstance(f, dict) or not KEY.fullmatch(key):
            continue
        kind = f.get("type") if f.get("type") in ("string", "number", "boolean", "directory", "file") else "string"
        field = {"key": key, "type": kind, "title": _text(f.get("title"), 120) or key, "about": _text(f.get("description"), 800),
                 "required": f.get("required") is True, "multiple": f.get("multiple") is True and kind in ("directory", "file"),
                 "secret": f.get("sensitive") is True and kind in ("string", "number"),
                 "min": f.get("min") if _number(f.get("min")) else None, "max": f.get("max") if _number(f.get("max")) else None}
        start = f.get("default")
        if kind in ("directory", "file"):
            start = [s for s in (start if isinstance(start, list) else [start]) if isinstance(s, str) and s]
            field["default"] = [_place(s) for s in start][:None if field["multiple"] else 1]
        elif kind == "boolean":
            field["default"] = start is True
        elif field["secret"] or isinstance(start, bool) or not isinstance(start, (str, int, float)):
            field["default"] = ""
        else:
            field["default"] = _place(str(start))
        fields.append(field)
    return fields


def _number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def _place(text):
    """The folders a manifest may name."""
    home = os.path.expanduser("~")

    def of(name):
        try:
            from gi.repository import GLib
            return GLib.get_user_special_dir(getattr(GLib.UserDirectory, "DIRECTORY_" + name.upper()[:-1 if name == "DOWNLOADS" else None])) or home
        except (ImportError, AttributeError):
            return os.path.join(home, name.capitalize())
    known = {"HOME": lambda: home, "DESKTOP": lambda: of("DESKTOP"), "DOCUMENTS": lambda: of("DOCUMENTS"),
             "DOWNLOADS": lambda: of("DOWNLOADS"), "/": lambda: "/", "pathSeparator": lambda: "/"}
    return VARIABLE.sub(lambda m: known[m[1]]() if m[1] in known else m[0], text)


# ---- unpacking ------------------------------------------------------------------------------

def unpack(path, folder, about):
    """Into `folder`, which must not exist yet. about: from look(), as the user saw it; a file that
    was changed after that is refused."""
    if look(path) != about:
        raise BundleError("mcpb-broken")
    archive, entries = _open(path)
    with archive:
        if shutil.disk_usage(os.path.dirname(folder)).free < about["size"] + 200 * 1024 ** 2:
            raise BundleError("mcpb-space")
        os.mkdir(folder, 0o700)
        left = UNPACKED
        try:
            for e in entries:
                name = e.filename
                parts = name.rstrip("/").split("/")
                if name.startswith("/") or "\\" in name or any(p in ("", ".", "..") or not p.isprintable() for p in parts):
                    raise BundleError("mcpb-broken")
                kind = stat.S_IFMT(e.external_attr >> 16) if e.create_system == 3 else 0
                to = os.path.join(folder, *parts)
                if e.is_dir():
                    os.makedirs(to, 0o700, exist_ok=True)
                    continue
                if kind not in (0, stat.S_IFREG):       # a link could point outside: it is left out
                    continue
                os.makedirs(os.path.dirname(to), 0o700, exist_ok=True)
                with archive.open(e) as source, open(to, "xb") as target:
                    first = b""
                    while piece := source.read(1024 * 1024):
                        first = first or piece[:4]
                        left -= len(piece)              # counted, not believed
                        if left < 0:
                            raise BundleError("mcpb-large")
                        target.write(piece)
                    runs = kind and e.external_attr >> 16 & 0o100 or first[:2] == b"#!" or first == b"\x7fELF"
                    os.fchmod(target.fileno(), 0o700 if runs else 0o600)
        except BundleError:
            shutil.rmtree(folder, ignore_errors=True)
            raise
        except (OSError, ValueError, RuntimeError, NotImplementedError, zipfile.BadZipFile, EOFError, zipfile.zlib.error) as error:
            shutil.rmtree(folder, ignore_errors=True)
            raise BundleError("mcpb-space" if getattr(error, "errno", 0) == errno.ENOSPC else "mcpb-broken") from None


def load(folder):
    """The manifest of an unpacked file."""
    try:
        with open(os.path.join(folder, "manifest.json"), encoding="utf-8-sig") as file:
            return understand(json.loads(file.read(MANIFEST)))
    except (OSError, ValueError):
        raise BundleError("mcpb-gone") from None


# ---- starting ----------------------------------------------------------------------------------

def number(field, text):
    """Is this a number that the setting allows?"""
    try:
        value = float(text)
    except ValueError:
        return False
    return (field["min"] is None or value >= field["min"]) and (field["max"] is None or value <= field["max"]) and abs(value) < 1e300


def missing(about):
    """The package of Debian it cannot do without and that is not installed, or ""."""
    if about["type"] == "node" and not shutil.which("node", path="/usr/local/bin:/usr/bin:/bin"):
        return "nodejs"
    if about["type"] == "uv":
        import sys
        if not os.path.exists(f"/usr/lib/python3.{sys.version_info[1]}/ensurepip/__init__.py"):
            return "python3-venv"
    return ""


def fits(about):
    """An error when its Node or Python must be another one than the Pi has."""
    for program, wanted, title in (("node", about["node"], "Node"), ("python3", about["python"], "Python")):
        if not wanted or (program == "node") != (about["type"] == "node") or about["type"] == "binary":
            continue
        try:
            said = subprocess.run([program, "--version"], capture_output=True, text=True, timeout=20).stdout
        except (OSError, subprocess.TimeoutExpired):
            continue
        has = re.search(r"\d+(\.\d+)*", said)
        if has and not satisfies(has[0], wanted):
            raise BundleError("mcpb-version", f"{title} {wanted}")


def satisfies(version, wanted):
    """Is 20.19.2 good for ">=18 <25"? What is not understood is no objection."""
    def numbers(text):
        return (*(int(n) for n in re.findall(r"\d+", text)[:3]), 0, 0, 0)[:3]
    has = numbers(version)
    for way in wanted.split("||"):
        good = True
        for sign, want in re.findall(r"(>=|<=|>|<|=|\^|~)?\s*v?(\d+(?:\.(?:\d+|[x*]))*)", way):
            low, exact = numbers(want), len(re.findall(r"\d+", want))
            if sign in ("^", "~", "", "="):
                keep = 1 if sign == "^" else min(2, exact) if sign == "~" else exact
                good &= has >= low and has[:keep] == low[:keep]
            else:
                good &= {">=": has >= low, "<=": has <= low, ">": has > low, "<": has < low}[sign]
        if good:
            return True
    return False


def launch(about, values, home):
    """(the words that start it in its fence, its variables). values: {key: text, bool or [paths]};
    a setting without a value takes its argument or variable along. home: its own home folder."""
    def value_of(name):
        if name == "__dirname":
            return INSIDE
        if name.startswith("user_config."):
            value = values.get(name.removeprefix("user_config."))
            if isinstance(value, bool):
                return str(value).lower()
            return value if value not in (None, "", []) else None
        placed = _place("${" + name + "}")
        return None if placed.startswith("${") else placed

    def fill(text):
        """[] when a value is missing; more than one when a setting has more."""
        whole = VARIABLE.fullmatch(text)
        if whole and isinstance(value_of(whole[1]), list):
            return value_of(whole[1])
        found = {n: value_of(n) for n in VARIABLE.findall(text)}
        if None in found.values():
            return []
        return [VARIABLE.sub(lambda m: ",".join(v) if isinstance(v := found[m[1]], list) else str(v), text)]

    env = {}
    for name, text in about["env"].items():
        if got := fill(text):
            env[name] = ",".join(got)
    args = [a for text in about["args"] for a in fill(text)]
    if about["type"] == "uv":           # uv itself is not in Debian: its Python is made by extensions.py
        n = next((i for i, a in enumerate(args) if a.endswith(about["entry"])), None)
        env.setdefault("PYTHONPATH", f"{INSIDE}/src:{INSIDE}")
        return [os.path.join(home, VENV, "bin", "python"), f"{INSIDE}/{about['entry']}", *(args[n + 1:] if n is not None else [])], env
    program = "".join(fill(about["command"]))
    if program == "python":
        program = "python3"
    elif "/" in program and not program.startswith("/"):
        program = os.path.normpath(f"{INSIDE}/{program}")
    elif about["type"] == "binary" and "/" not in program:
        program = os.path.normpath(f"{INSIDE}/{_program(about)}")
    return [program, *args], env


VENV = ".lychee-python"
# Runs in the fence of a "uv" extension, once: a Python of its own with the packages it names
PREPARE = r"""
import hashlib, os, subprocess, sys, tomllib, venv
with open("/extension/pyproject.toml", "rb") as file:
    wanted = tomllib.load(file).get("project", {}).get("dependencies", [])
place = os.path.expanduser("~/.lychee-python")
mark, now = place + "/ready", hashlib.sha256(repr((sys.version, wanted)).encode()).hexdigest()
if not os.path.exists(mark) or open(mark).read() != now:
    venv.create(place, clear=True, with_pip=True)
    if wanted:
        done = subprocess.run([place + "/bin/python", "-m", "pip", "install", "--no-input", "--disable-pip-version-check",
                               "--no-cache-dir", "--prefer-binary", "-q", "--", *wanted], stdout=2)
        if done.returncode:
            sys.exit(1)
    with open(mark, "w") as file:
        file.write(now)
"""

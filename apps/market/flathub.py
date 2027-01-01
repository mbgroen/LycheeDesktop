#!/usr/bin/env python3
"""Apps from Flathub for Market: the list, and installing, updating and removing them.

Flatpak does not come with Lychee: the queue installs it with the first app, or when you turn Flathub on.
Until then there is nothing of it here, and nothing is asked of Flathub. Everything is for you alone
(~/.local/share/flatpak), so it needs no root and no password. What changes something, or needs Flatpak's
own library, is a command of this file; the queue (jobs.py) and Market run it. Importing it costs nothing.

    flathub.py setup                     add Flathub, and fetch the list of apps
    flathub.py list                      fetch the list again
    flathub.py install ID
    flathub.py remove [--data] [--unused] ID     --data: also what the app kept of you (~/.var/app/ID);
                                         --unused: also the shared parts that no app needs any more
    flathub.py upgrade                   update everything that came from Flathub
    flathub.py updates                   what has an update, as JSON
    flathub.py count                     how many that are (the shell)
    flathub.py about ID                  what installing it takes, as JSON
    flathub.py unused ID                 how much --unused would free, in bytes

Like the root helpers it prints "progress 42 words", and what went wrong on stderr. Some of that is a code,
which Market puts in words: offline, signature, not-found, no-room NEED FREE.
"""
import base64
import configparser
import gzip
import hashlib
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request
import xml.etree.ElementTree as xml
from email.utils import formatdate
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))

from languages import _, system_languages   # noqa: E402

PREFIX = "flatpak:"             # how Market tells these from packages: flatpak:org.kde.kcalc
PACKAGES = ["flatpak", "gir1.2-flatpak-1.0"]
REMOTE, ARCH = "flathub", "aarch64"
ADDRESS = "https://dl.flathub.org/repo/flathub.flatpakrepo"
# The key everything on Flathub is signed with. Its file is fetched (the key gets a later end date now and
# then), but this is always the same.
KEY = "6E5C05D979C76DAF93C081354184DD4D907A7CAE"
ID = re.compile(r"[A-Za-z_][A-Za-z0-9_-]*(\.[A-Za-z0-9_-]+){1,20}")
DATA = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
FOLDER = Path(os.environ.get("FLATPAK_USER_DIR") or DATA / "flatpak")
MENU = FOLDER / "exports/share/applications"
CACHE = Path.home() / ".cache/lychee"
LIST = CACHE / "market-flathub.json"
CHOICE = Path.home() / ".config/lychee/market.json"
REFRESH_AFTER = 7 * 24 * 3600
SPARE = 500 * 1000 * 1000       # Flatpak itself keeps this much free too
FORM = 2                        # of the kept list

TEST = os.environ.get("LYCHEE_TEST")
CONTAINER = os.path.exists("/.dockerenv")
if TEST and CONTAINER:          # a little Flathub of its own (tools/flathub-test.sh)
    ADDRESS, KEY = os.environ.get("LYCHEE_FLATHUB", ADDRESS), os.environ.get("LYCHEE_FLATHUB_KEY", KEY)
elif TEST:
    ADDRESS = "file:///nowhere"


# ---- what can be known without Flatpak -----------------------------------------

def offered():
    """Only programs made for the Pi: Flathub has them for 64-bit ARM."""
    return platform.machine() == ARCH and sys.maxsize > 2**32


def here():
    """Flatpak itself is installed, with its library."""
    if TEST and "LYCHEE_FLATHUB_PROGRAM" in os.environ:     # a pretend one (tools/flathub/pretend)
        return (Path.home() / "flatpak-is-here").exists()
    return shutil.which("flatpak") is not None and any(Path("/usr/lib").glob("*/girepository-1.0/Flatpak-1.0.typelib"))


def first_time():
    """Nothing came from Flathub yet, so the first app also brings the parts that apps share."""
    try:
        return not any(r.is_dir() for r in (FOLDER / "runtime").iterdir())
    except OSError:
        return True


def chosen():
    try:
        return json.loads(CHOICE.read_text()).get("flathub") is True
    except (OSError, ValueError, AttributeError):
        return False


def choose(on):
    CHOICE.parent.mkdir(parents=True, exist_ok=True)
    CHOICE.write_text(json.dumps({"flathub": on}))
    if not on:
        LIST.unlink(missing_ok=True)


def release(app):
    """The version of an installed app, from what it says about itself."""
    files = FOLDER / "app" / app / "current/active/files/share"
    for file in (files / "metainfo" / f"{app}.metainfo.xml", files / "metainfo" / f"{app}.appdata.xml",
                 files / "appdata" / f"{app}.appdata.xml", files / f"app-info/xmls/{app}.xml.gz"):
        try:
            text = (gzip.open(file, "rt", errors="replace") if file.suffix == ".gz" else open(file, errors="replace")).read()
        except (OSError, EOFError):
            continue
        found = re.search(r"<release\b[^>]*\bversion=[\"']([^\"']+)", text)
        if found:
            return found[1]
    return ""


def installed():
    """{package: version} of your apps."""
    try:
        apps = os.listdir(FOLDER / "app")
    except OSError:
        return {}
    return {PREFIX + a: release(a) for a in apps if (FOLDER / "app" / a / "current/active/metadata").is_file()}


def menu_entry(app):
    """The file that starts it, or ""."""
    for file in [MENU / f"{app}.desktop", *sorted(MENU.glob(f"{app}.*.desktop"))]:
        try:
            if "\nNoDisplay=true" not in file.read_text(errors="replace"):
                return str(file)
        except OSError:
            pass
    return ""


def own_icon(app):
    """The icon of an installed app, which is there without the internet too."""
    for folder in ("scalable", "256x256", "128x128", "512x512", "64x64", "48x48"):
        for end in ("svg", "png"):
            file = FOLDER / "exports/share/icons/hicolor" / folder / "apps" / f"{app}.{end}"
            if file.is_file():
                return str(file)
    return ""


def own_app(app):
    """An installed app that the list does not know (any more)."""
    entry = configparser.ConfigParser(interpolation=None, strict=False)
    try:
        entry.read(menu_entry(app), encoding="utf-8")
        about = entry["Desktop Entry"]
    except (configparser.Error, KeyError, UnicodeDecodeError):
        about = {}
    return {"package": PREFIX + app, "name": about.get("name") or app, "summary": about.get("comment") or "", "description": "", "categories": [],
            "keywords": "", "icon": own_icon(app), "homepage": "", "screenshot": "", "pick": False}


def reach(context, buses=()):
    """What an app may do without asking you, as codes (Market has the words)."""
    get = lambda key: {v for v in context.get(key, []) if v and not v.startswith("!")}
    files, sockets, devices = get("filesystems"), get("sockets"), get("devices")
    folders = {f.split(":")[0] for f in files}
    found = []
    if sockets & {"session-bus", "system-bus"} or "org.freedesktop.Flatpak" in buses:
        found.append("everything")
    if folders & {"home", "host", "~"}:
        found.append("files")
    elif any(not f.startswith(("xdg-run", "xdg-config", "xdg-cache", "/run/", "/sys", "/etc", "~/.")) or f.startswith("/run/media") for f in folders):
        found.append("folders")
    if "network" in get("shared"):
        found.append("network")
    if "all" in devices:
        found.append("devices")
    if "pulseaudio" in sockets:
        found.append("sound")
    if "cups" in sockets:
        found.append("printers")
    if "x11" in sockets:
        found.append("windows")
    return found


def reach_of(metadata):
    """The same, from the description of a Flatpak."""
    about = configparser.ConfigParser(interpolation=None, strict=False, delimiters=("=",))
    about.optionxform = str
    try:
        about.read_string(metadata)
    except configparser.Error:
        return ["everything"]
    context = {k: v.split(";") for k, v in about["Context"].items()} if about.has_section("Context") else {}
    buses = [k for part in ("Session Bus Policy", "System Bus Policy") if about.has_section(part) for k, v in about[part].items() if v in ("talk", "own")]
    return reach(context, buses)


def kept(langs):
    """The list of the last time: (apps, whether it is still new enough)."""
    try:
        stored = json.loads(LIST.read_text())
        if stored["form"] == FORM and stored["langs"] == list(langs):
            return stored["apps"], time.time() - stored["when"] < REFRESH_AFTER
    except (OSError, ValueError, KeyError, TypeError):
        pass
    return [], False


# ---- the list --------------------------------------------------------------------

def read_list(stream, langs, refs):
    """The apps in the AppStream file of Flathub. refs: {id: (bytes to download, on the disk, reach)} of
    what there is for this kind of computer."""
    lang_of = lambda e: (e.get("{http://www.w3.org/XML/1998/namespace}lang") or "").replace("-", "_")

    def words(parent, tag):
        by = {lang_of(e): e.text or "" for e in reversed(parent.findall(tag))}
        return next((by[l] for l in [*langs, "", "en", "en_GB", "en_US"] if by.get(l)), "")

    def prose(parts):
        # A whole description per language, or the languages mixed in one
        by = {lang_of(p): p for p in reversed(parts)}
        part = next((by[l] for l in [*langs, ""] if l in by), None)
        if part is None:
            return ""
        own = lang_of(part)
        has = {lang_of(e) for e in part.iter() if e is not part}
        lang = "" if own else next((l for l in langs if l in has), "")
        text = []
        for e in part.iter():
            if e.tag in ("p", "li") and lang_of(e) == lang:
                text.append(("• " if e.tag == "li" else "") + " ".join("".join(e.itertext()).split()))
        return re.sub(r"\n\n(?=• )", "\n", "\n\n".join(text))

    apps = []
    for _event, e in xml.iterparse(stream):
        if e.tag != "component":
            continue
        name = re.sub(r"\.desktop$", "", e.findtext("id") or "")
        bundle = (e.findtext("bundle") or "").split("/")
        app = bundle[1] if len(bundle) == 4 else name
        if e.get("type") in ("desktop", "desktop-application") and app in refs and ID.fullmatch(app):
            shots = [i.text for i in e.iterfind("screenshots/screenshot/image")
                     if i.get("type") == "thumbnail" and (i.get("width") or "").isdigit() and 500 <= int(i.get("width")) <= 900]
            custom = {v.get("key"): v.text or "" for v in [*e.iterfind("custom/value"), *e.iterfind("metadata/value")]}
            checked = custom.get("flathub::verification::verified") == "true"
            by = custom.get("flathub::verification::website") or custom.get("flathub::verification::login_name") or ""
            icons = [i.text for i in e.iterfind("icon") if i.get("type") == "cached" and i.text]
            first = e.find("releases/release")
            home = next((u.text or "" for u in e.iterfind("url") if u.get("type") == "homepage"), "")
            download, size, may = refs[app]
            apps.append({"package": PREFIX + app, "name": words(e, "name") or app,
                         "title": next((n.text or "" for n in e.iterfind("name") if not lang_of(n)), ""),
                         "ids": [i.text for i in [*e.iterfind("id"), *e.iterfind("provides/id"), *e.iterfind("launchable")] if i.text],
                         "summary": words(e, "summary"), "description": prose(e.findall("description")),
                         "categories": [c.text for c in e.iterfind("categories/category") if c.text],
                         "keywords": " ".join(dict.fromkeys((k.text or "").lower() for part in e.iterfind("keywords") if lang_of(part) in ("", *langs)
                                                         for k in part.iterfind("keyword") if lang_of(k) in ("", *langs))),
                         "icon": f"icons/128x128/{icons[0]}" if icons else "", "homepage": home if home.startswith(("https://", "http://")) else "",
                         "screenshot": shots[0] if shots and shots[0].startswith("https://") else "", "pick": False,
                         "version_new": first.get("version", "") if first is not None else "", "verified": checked, "maker": by if checked else "",
                         "download": download, "size": size, "reach": may})
        e.clear()
    return sorted(apps, key=lambda a: a["name"].lower())


def fetch(address, newer_than=0):
    """An open answer, or None when it is not newer."""
    ask = urllib.request.Request(address, headers={"User-Agent": "Lychee Market"})
    if newer_than:
        ask.add_header("If-Modified-Since", formatdate(newer_than, usegmt=True))
    try:
        return urllib.request.urlopen(ask, timeout=30)
    except urllib.error.HTTPError as e:
        if e.code == 304:
            return None
        raise


# ---- with Flatpak's own library ----------------------------------------------------

class Problem(Exception):
    pass


def library():
    """Flatpak's library and your installation."""
    if TEST and not CONTAINER:
        raise Problem("a test never uses the Flatpak of the computer it runs on")
    import gi
    gi.require_version("Flatpak", "1.0")
    from gi.repository import Flatpak
    return Flatpak, Flatpak.Installation.new_user(None)


def say(percent, text=""):
    print(f"progress {int(percent)} {text}", flush=True)


def code_of(err):
    """What went wrong, as a code when Market has words for it."""
    text = getattr(err, "message", None) or str(err)
    if isinstance(err, Problem):
        return text
    if re.search(r"GPG|[Ss]ignature|untrusted|public key", text):
        return "signature"
    if re.search(r"No space left|min-free-space|not enough (disk )?space", text, re.I):
        return f"no-room 0 {room()}"
    if isinstance(err, urllib.error.URLError) and not isinstance(err, urllib.error.HTTPError) or isinstance(err, TimeoutError) or re.search(
            r"resolve host|resolving|connect to|[Cc]onnection|Network is unreachable|[Tt]ime(d )?out|Temporary failure|server returned (HTTP )?5", text):
        return "offline"
    return " ".join(text.split()) or repr(err)


def room():
    place = FOLDER
    while not place.exists():
        place = place.parent
    return shutil.disk_usage(place).free


def fingerprints(data):
    """Of the keys in this file (RFC 4880: a v4 key is known by the SHA-1 of its first packet)."""
    found, at = [], 0
    while at < len(data):
        head = data[at]
        if head & 0x40:
            tag, first = head & 0x3f, data[at + 1]
            if first < 192:
                length, start = first, at + 2
            elif first < 224:
                length, start = ((first - 192) << 8) + data[at + 2] + 192, at + 3
            else:
                length, start = int.from_bytes(data[at + 2:at + 6], "big"), at + 6
        else:
            tag, size = head >> 2 & 15, 1 << (head & 3)
            length, start = int.from_bytes(data[at + 1:at + 1 + size], "big"), at + 1 + size
        if tag == 6:
            found.append(hashlib.sha1(b"\x99" + length.to_bytes(2, "big") + data[start:start + length]).hexdigest().upper())
        at = start + length
    return found


def setup(renew=False):
    """Adds Flathub for you, when it is not there yet. renew: also fetches its key again, which ends one day."""
    Flatpak, mine = library()
    there = next((r for r in mine.list_remotes(None) if r.get_name() == REMOTE), None)
    if there and not renew:
        return Flatpak, mine
    from gi.repository import GLib
    data = fetch(ADDRESS).read(1 << 20)
    key = re.search(rb"^GPGKey=(\S+)", data, re.M)
    try:
        right = key is not None and fingerprints(base64.b64decode(key[1])) == [KEY]
    except (ValueError, IndexError):
        right = False
    if not right:
        raise Problem("signature")
    if there:
        there.set_gpg_key(GLib.Bytes.new(base64.b64decode(key[1])))
        mine.modify_remote(there, None)
        return Flatpak, mine
    mine.add_remote(Flatpak.Remote.new_from_file(REMOTE, GLib.Bytes.new(data)), True, None)
    # Lychee tells libadwaita not to ask the portal, which is right outside a Flatpak. Inside one the portal
    # is the only way to know about light and dark. GTK 3 finds our theme when it may read it.
    subprocess.run(["flatpak", "override", "--user", "--unset-env=ADW_DISABLE_PORTAL", "--filesystem=xdg-data/themes:ro",
                    "--filesystem=xdg-config/gtk-3.0:ro", "--filesystem=xdg-config/gtk-4.0:ro"], capture_output=True)
    return Flatpak, mine


def remote_apps(Flatpak, mine):
    """Every app there is for this computer: {id: its newest reference}."""
    found = {}
    for ref in mine.list_remote_refs_sync(REMOTE, None):
        if ref.get_kind() == Flatpak.RefKind.APP and ref.get_arch() == ARCH and not ref.get_eol() and not ref.get_eol_rebase():
            if ref.get_name() not in found or ref.get_branch() == "stable":
                found[ref.get_name()] = ref
    return found


def fetch_list():
    Flatpak, mine = setup(renew=True)
    langs = system_languages()
    newest = CACHE / "market-flathub.xml.gz"
    base = next(r.get_url() for r in mine.list_remotes(None) if r.get_name() == REMOTE).rstrip("/")
    CACHE.mkdir(parents=True, exist_ok=True)
    answer = fetch(f"{base}/appstream/{ARCH}/appstream.xml.gz", newest.stat().st_mtime if newest.is_file() else 0)
    if answer:
        part = newest.with_suffix(".part")
        with answer, open(part, "wb") as f:
            shutil.copyfileobj(answer, f)
        gzip.open(part).read(1)         # whole enough to be one
        os.replace(part, newest)
    refs = {name: (r.get_download_size(), r.get_installed_size(), reach_of(r.get_metadata().get_data().decode(errors="replace")))
            for name, r in remote_apps(Flatpak, mine).items()}
    with gzip.open(newest) as f:
        apps = read_list(f, langs, refs)
    for a in apps:
        a["icon"] = a["icon"] and f"{base}/appstream/{ARCH}/{a['icon']}"
    part = LIST.with_suffix(".part")
    part.write_text(json.dumps({"form": FORM, "langs": list(langs), "when": time.time(), "apps": apps}))
    os.replace(part, LIST)


def cost(operations, Flatpak):
    """(to download, on the disk) in bytes. Of the translations only yours come, a small part."""
    download = size = 0
    for o in operations:
        if o.get_operation_type() == Flatpak.TransactionOperationType.UNINSTALL:
            continue
        part = 0.05 if ".Locale/" in o.get_ref() else 1
        download += int(o.get_download_size() * part)
        size += int(o.get_installed_size() * part)
    return download, size


def transact(Flatpak, mine, fill, only_look=False):
    """Does what fill(transaction) puts in it. only_look: only says what it costs."""
    todo = Flatpak.Transaction.new_for_installation(mine, None)
    todo.set_no_interaction(True)
    fill(todo)
    seen = {"cost": (0, 0), "stop": "", "done": 0, "now": 0}

    def prepared(t):
        operations = t.get_operations()
        seen["cost"] = download, size = cost(operations, Flatpak)
        if only_look:
            return False
        need = size + SPARE if size else 0
        if any(o.get_operation_type() == Flatpak.TransactionOperationType.INSTALL for o in operations) and need > room():
            seen["stop"] = f"no-room {need} {room()}"
            return False
        return True

    def begins(_t, operation, progress):
        whole = max(1, seen["cost"][0])
        weight = cost([operation], Flatpak)[0] if seen["cost"][0] else 1
        seen["done"] += seen["now"]
        seen["now"] = weight

        def goes(p):
            at = min(whole, seen["done"] + weight * p.get_progress() / 100)
            mb = lambda n: str(round(n / 1e6))
            say(min(99, 100 * at / whole), _("%1 of %2 MB").replace("%1", mb(at)).replace("%2", mb(whole)) if seen["cost"][0] else "")
        progress.set_update_frequency(250)
        progress.connect("changed", goes)

    todo.connect("ready", prepared)
    todo.connect("new-operation", begins)
    from gi.repository import GLib
    try:
        if not todo.is_empty():
            todo.run(None)
    except GLib.Error as e:
        if seen["stop"]:
            raise Problem(seen["stop"]) from None
        if not only_look:
            raise
        if not e.matches(Flatpak.Error.quark(), Flatpak.Error.ABORTED):
            raise
    return seen["cost"]


def wanted(Flatpak, mine, app):
    ref = remote_apps(Flatpak, mine).get(app)
    if not ref:
        raise Problem("not-found")
    return ref


def install(app):
    say(1)
    Flatpak, mine = setup()
    ref = wanted(Flatpak, mine, app)
    transact(Flatpak, mine, lambda t: t.add_install(REMOTE, ref.format_ref(), None))


def mine_by_name(Flatpak, mine, app):
    return [r.format_ref() for r in mine.list_installed_refs_by_kind(Flatpak.RefKind.APP, None) if r.get_name() == app]


def remove(app, data, unused):
    Flatpak, mine = library()
    refs = mine_by_name(Flatpak, mine, app)
    if refs:
        transact(Flatpak, mine, lambda t: [t.add_uninstall(r) for r in refs])
    if unused:
        left = [r.format_ref() for r in mine.list_unused_refs(None, None)]
        if left:
            mine.drop_caches(None)
            transact(Flatpak, mine, lambda t: [t.add_uninstall(r) for r in left])
    place = Path.home() / ".var/app" / app
    if data and place.is_dir() and not place.is_symlink():
        shutil.rmtree(place)


def upgrade():
    Flatpak, mine = library()
    refs = [r.format_ref() for r in mine.list_installed_refs_for_update(None)]
    transact(Flatpak, mine, lambda t: [t.add_update(r, None, None) for r in refs])


def updates():
    """[{"package", "name", "from", "to"}]; what the apps share is one of them, without a package."""
    if not installed():
        return []
    Flatpak, mine = library()
    langs = system_languages()
    known = {a["package"]: a for a in kept(langs)[0]}
    apps, parts = [], 0
    for ref in mine.list_installed_refs_for_update(None):
        if ref.get_kind() != Flatpak.RefKind.APP:
            parts += 1
            continue
        package = PREFIX + ref.get_name()
        now, new = release(ref.get_name()), known.get(package, {}).get("version_new", "")
        apps.append({"package": package, "name": known.get(package, {}).get("name") or own_app(ref.get_name())["name"], "from": now, "to": new if new != now else ""})
    return apps + ([{"package": PREFIX, "name": "", "from": "", "to": ""}] if parts else [])


def about(app):
    """What installing it takes here, with the shared parts that are not there yet."""
    Flatpak, mine = library()
    ref = wanted(Flatpak, mine, app)
    download, size = transact(Flatpak, mine, lambda t: t.add_install(REMOTE, ref.format_ref(), None), only_look=True)
    return {"download": download, "size": size, "own": ref.get_download_size(), "room": room(), "fits": size + SPARE <= room()}


def unused_after(app):
    """How much room the parts take that only this app uses (and what was left over already)."""
    Flatpak, mine = library()
    refs = {r.format_ref(): r for r in mine.list_installed_refs(None)}
    needs = {name: {f"runtime/{m[1]}" for m in [re.search(r"^runtime=(\S+)", r.load_metadata(None).get_data().decode(errors="replace"), re.M)] if m}
             for name, r in refs.items() if r.get_kind() == Flatpak.RefKind.APP}
    others = set().union(*(v for k, v in needs.items() if k.split("/")[1] != app))
    only = set().union(*(v for k, v in needs.items() if k.split("/")[1] == app)) - others
    left = {r.format_ref() for r in mine.list_unused_refs(None, None)}
    return sum(refs[r].get_installed_size() for r in only | left if r in refs)


def main():
    command, rest = sys.argv[1:2], sys.argv[2:]
    flags, names = {r for r in rest if r.startswith("--")}, [r for r in rest if not r.startswith("--")]
    alone = {"setup": fetch_list, "list": fetch_list, "upgrade": upgrade}
    if len(command) != 1 or any(not ID.fullmatch(n) for n in names):
        sys.exit(__doc__)
    try:
        if command[0] in alone and not rest:
            alone[command[0]]()
        elif command[0] == "updates" and not rest:
            print(json.dumps(updates()))
            return
        elif command[0] == "count" and not rest:
            print(len(updates()))
            return
        elif command[0] in ("about", "unused") and len(names) == 1 and not flags:
            print(json.dumps({"about": about, "unused": unused_after}[command[0]](names[0])))
            return
        elif command[0] == "install" and len(names) == 1 and not flags:
            install(names[0])
        elif command[0] == "remove" and len(names) == 1 and flags <= {"--data", "--unused"}:
            remove(names[0], "--data" in flags, "--unused" in flags)
        else:
            sys.exit(__doc__)
    except Exception as e:      # one line for Market
        print(code_of(e), file=sys.stderr)
        sys.exit(1)
    print("done", flush=True)


if __name__ == "__main__":
    main()

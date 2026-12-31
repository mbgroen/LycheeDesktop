#!/usr/bin/env python3
"""Market: find, install and remove software.

It shows the apps of the software catalogue (AppStream, from Debian), the picks
in picks.json (Raspberry Pi's own apps and favourites) and, under Advanced, every
package, and it installs a package file (.deb) from a disk (debfile.py).
Installing and removing goes through the root helper lychee-packages.
The Updates page is the one place for all updates: apt (Lychee Desktop comes
that way too) and the Pi's bootloader (through lychee-boot).
"""

import gzip
import html
import io
import json
import os
import re
import subprocess
import sys
import threading
import time
from datetime import date, datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))

from gi.repository import GLib   # noqa: E402
from PySide6.QtCore import QObject, QProcess, QProcessEnvironment, Property, Signal, Slot  # noqa: E402

import debfile   # noqa: E402
import sources   # noqa: E402
from filewindow import FileWindow   # noqa: E402
from hardware import computer   # noqa: E402
from lychee_app import (HELPERS, Theme, _, forgets_changes, helper_problem, load_window, make_app, system_languages,   # noqa: E402
                        run_app, run_helper, time_format)

CATALOGUE = Path("/var/lib/swcatalog/yaml")
ICONS = Path("/var/lib/swcatalog/icons")
CACHE = Path.home() / ".cache" / "lychee"
LISTS = Path("/var/lib/apt/lists")
REFRESH_AFTER = 24 * 3600   # fetch new lists of software when they are older than this
BOOTLOADER_WAITS = Path("/run/rpi-eeprom-update-pending")
AUTO_LAST = Path("/var/lib/lychee/auto-update.json")   # written by the automatic update

# Our groups, from the main categories of freedesktop.org
GROUPS = {
    "internet": ("Network",),
    "office": ("Office",),
    "graphics": ("Graphics",),
    "media": ("AudioVideo", "Audio", "Video"),
    "education": ("Education", "Science"),
    "programming": ("Development",),
    "games": ("Game",),
    "tools": ("Utility", "System", "Settings"),
}


def text_for(field, langs):
    """The text of a translated field in the first language we have."""
    if not isinstance(field, dict):
        return field or ""
    for lang in langs:
        if field.get(lang):
            return field[lang]
    return field.get("C") or next(iter(field.values()), "")


def plain(description):
    """AppStream descriptions are a little HTML: <p>, <ul>, <li>. Make plain text."""
    t = re.sub(r"\s*<li>\s*", "\n• ", description)
    t = re.sub(r"\s*</p>\s*", "\n\n", t)
    t = re.sub(r"<[^>]+>", "", t)
    t = re.sub(r"[ \t]+", " ", t)
    return html.unescape(re.sub(r"\n{3,}", "\n\n", t)).strip()


def apt_names():
    """Every package apt knows for this Pi."""
    out = subprocess.run(["apt-cache", "pkgnames"], capture_output=True, text=True)
    return set(out.stdout.split())


# Packages Market never offers to remove: the desktop itself.
FORGETS = forgets_changes()     # Settings → Startup and speed; only a restart changes it
KEEP = {"lychee-desktop", "lychee-pi"}
# Our own apps that can be removed: {package: folder in apps/}
OWN = {"lychee-photos": "photos", "lychee-music": "music", "lychee-camera": "camera", "lychee-pilab": "pilab",
       "lychee-assistant": "assistant"}
OURS = KEEP | {"lychee-apps", "lychee-goose"} | set(OWN)      # a test build of Lychee is not an app from a file


def own_apps():
    """Our own apps for the list: they are not in the catalogue of Debian, and once one is removed
    nothing on the Pi tells about it. The same words as in their menu entries."""
    def app(package, name, summary, categories, keywords):
        folder = OWN[package]
        icons = [HERE / "own" / f"{folder}.svg", HERE.parent / folder / f"{folder}.svg"]     # the package; the repository
        return {"package": package, "name": name, "summary": summary, "categories": categories, "keywords": keywords,
                "description": _("This app is part of Lychee Desktop. You can remove it; your own files stay. To install it again later, your Pi needs an internet connection."),
                "icon": next((str(i) for i in icons if i.is_file()), ""), "screenshot": "", "pick": False,
                "homepage": "https://github.com/mbgroen/LycheeDesktop"}
    return [
        app("lychee-photos", _("Photos"), _("Look at, sort and edit your photos and videos"), ["Graphics"], "photos pictures album import"),
        app("lychee-music", _("Music"), _("Internet radio, your own music and music on your network"), ["AudioVideo"], "music radio player airplay"),
        app("lychee-camera", "Camera Studio", _("Take photos, videos and timelapses with your camera"), ["AudioVideo", "Graphics"], "camera webcam video"),
        app("lychee-pilab", "Pi Lab", _("Look at and try out the GPIO pins, with example code"), ["Development", "Education"], "gpio pins electronics"),
        app("lychee-assistant", "Pit Crew", _("Ask questions and let an assistant work with your files"), ["Utility"], "ai assistant chat"),
    ]


def installed_packages():
    """The installed packages, with their versions: {package: version}."""
    out = subprocess.run(["dpkg-query", "-W", "-f", "${Package} ${Version} ${db:Status-Status}\n"],
                         capture_output=True, text=True)
    found = {}
    for line in out.stdout.splitlines():
        parts = line.split()
        if len(parts) == 3 and parts[2] == "installed":
            found[parts[0]] = parts[1]
    return found


def source_packages():
    """The installed packages, with the source package each is built from."""
    out = subprocess.run(["dpkg-query", "-W", "-f", "${Package} ${source:Package}\n"], capture_output=True, text=True)
    return dict(line.split(None, 1) for line in out.stdout.splitlines() if len(line.split()) == 2)


def update_group(package, apps, installed, sources):
    """"apps" for an application and the packages that are part of it (the same
    source, like chromium-common), "system" for everything else."""
    if package in apps:
        return "apps"
    source = sources.get(package)
    if source and any(sources.get(a) == source for a in apps if a in installed):
        return "apps"
    return "system"


def short_version(version):
    """The part of a version a person cares about: 1:7.4.2-1+deb13u1 gives 7.4.2, and
    0.6.2~202612171201.9f404da (a Lychee build) gives 0.6.2. A release candidate of Lychee,
    1.0.0~~rc1~…, gives 1.0.0-rc.1 (see packaging/build.sh)."""
    v = version.split(":", 1)[-1]                       # the epoch
    v = re.sub(r"~\d{12}\.[0-9a-f]+(\.modified)?$", "", v)   # our build stamp
    v = re.split(r"[-+]", v, maxsplit=1)[0]             # Debian's revision and extras
    v = re.sub(r"~~rc(\d+)$", r"-rc.\1", v)
    return v or version


def pending_updates():
    """The packages that have a newer version: [(package, old, new)]. A dry run, no root needed."""
    out = subprocess.run(["apt-get", "-s", "-q", "-o", "Debug::NoLocking=1", "upgrade", "--with-new-pkgs"],
                         capture_output=True, text=True, env=dict(os.environ, LC_ALL="C"))
    found = []
    for line in out.stdout.splitlines():
        m = re.match(r"Inst (\S+) (?:\[(\S+)\] )?\((\S+)", line)
        if m:
            found.append((m.group(1), m.group(2) or "", m.group(3)))
    return found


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


def newer_kernel(running, installed):
    """Whether a newer kernel than the running one is installed, of the same kind
    (6.12.47+rpt-rpi-2712 is of the kind rpi-2712)."""
    def kind(v):
        return v.rsplit("+", 1)[-1].split("-", 1)[-1]

    def order(v):
        return [int(n) for n in re.findall(r"\d+", v.rsplit("+", 1)[0])]

    return any(kind(v) == kind(running) and order(v) > order(running) for v in installed)


def restart_needed():
    if BOOTLOADER_WAITS.exists() or Path("/run/reboot-required").exists():
        return True
    try:
        return newer_kernel(os.uname().release, os.listdir("/lib/modules"))
    except OSError:
        return False


def automatic_updates():
    """Whether updates are installed by themselves, and how the last time went."""
    out = subprocess.run(["systemctl", "is-enabled", "lychee-update.timer"], capture_output=True, text=True)
    try:
        last = json.loads(AUTO_LAST.read_text())
        when = datetime.fromisoformat(last["date"]).astimezone().strftime("%Y-%m-%d " + time_format())
        last = {"date": when, "count": int(last["count"]), "ok": bool(last["ok"])}
    except (OSError, ValueError, KeyError, TypeError):
        last = {}
    return {"on": out.stdout.strip() == "enabled", "last": last}


def catalogue_key(langs):
    """What the kept list was made from. Lists, not tuples: it has to be equal after JSON."""
    return [langs, [[str(f), f.stat().st_mtime] for f in sorted(CATALOGUE.glob("*.yml.gz"))], 2]


def kept_catalogue(langs):
    """The list of the last time in this language: (apps, still right), or (None, False)."""
    try:
        stored = json.loads((CACHE / "market-catalogue.json").read_text())
        key = catalogue_key(langs)
        if stored["key"][0] == langs and stored["key"][2] == key[2]:
            return stored["apps"], stored["key"] == key
    except (OSError, ValueError, KeyError, IndexError, TypeError):
        pass
    return None, False


def read_catalogue(langs):
    """The apps of the software catalogue, one per package. Reading takes seconds, so the
    result is kept (kept_catalogue)."""
    files = sorted(CATALOGUE.glob("*.yml.gz"))
    key = catalogue_key(langs)
    cache = CACHE / "market-catalogue.json"

    import yaml
    loader = getattr(yaml, "CSafeLoader", yaml.SafeLoader)
    apps = {}
    for f in files:
        try:
            docs = yaml.load_all(gzip.open(f), Loader=loader)
            head = next(docs)
        except (OSError, yaml.YAMLError, StopIteration):
            continue
        origin = head.get("Origin", "")
        for d in docs:
            if not d or d.get("Type") != "desktop-application" or not d.get("Package"):
                continue
            pkg = d["Package"]
            if pkg in apps:
                continue
            icon = ""
            for ic in (d.get("Icon") or {}).get("cached") or []:
                p = ICONS / origin / f"{ic.get('width', 64)}x{ic.get('height', 64)}" / ic.get("name", "")
                if ic.get("name") and p.is_file():
                    icon = str(p)
                    break
            shots = []
            for s in d.get("Screenshots") or []:
                for img in s.get("thumbnails") or []:
                    if 500 <= img.get("width", 0) <= 900:
                        shots.append(head.get("MediaBaseUrl", "") + "/" + img["url"])
                        break
            apps[pkg] = {
                "package": pkg,
                "name": text_for(d.get("Name"), langs),
                "summary": text_for(d.get("Summary"), langs),
                "description": plain(text_for(d.get("Description"), langs)),
                "categories": d.get("Categories") or [],
                "keywords": " ".join(text_for(d.get("Keywords"), langs) or []) if isinstance(d.get("Keywords"), dict) else "",
                "icon": icon,
                "homepage": (d.get("Url") or {}).get("homepage", ""),
                "screenshot": shots[0] if shots else "",
                "pick": False,
            }
    result = sorted(apps.values(), key=lambda a: a["name"].lower())
    try:
        CACHE.mkdir(parents=True, exist_ok=True)
        cache.write_text(json.dumps({"key": key, "apps": result}))
    except OSError:
        pass
    return result


def desktop_file(package):
    """The menu entry of an installed package that starts it, or "". Read from dpkg's own
    lists: asking dpkg for every card would be slow."""
    info = Path("/var/lib/dpkg/info")
    for listing in [info / f"{package}.list", *info.glob(f"{package}:*.list")]:
        try:
            files = listing.read_text(errors="replace").splitlines()
        except OSError:
            continue
        for f in files:
            if f.startswith("/usr/share/applications/") and f.endswith(".desktop"):
                try:
                    if "NoDisplay=true" not in Path(f).read_text(errors="replace"):
                        return f
                except OSError:
                    continue
    return ""


def week_pick(picks, installed, kept, week):
    """The app of the week: one of our picks that is not installed yet, the next one every
    week. The one chosen this week stays, also after you have installed it."""
    if kept.get("week") == week and kept.get("package") in picks:
        return kept["package"]
    free = [p for p in picks if p not in installed] or picks
    return free[week % len(free)] if free else ""


class Market(QObject):
    changed = Signal()          # the catalogue or what is installed changed
    catalogueChanged = Signal()     # only the catalogue: the lists of apps are made again
    stateChanged = Signal()     # busy, progress
    packagesFound = Signal("QVariantList")
    done = Signal(str)
    failed = Signal(str)
    _loaded = Signal("QVariantList", "QVariantList")
    _checked = Signal("QVariantList", "QVariant")
    updatesChanged = Signal()
    fileChanged = Signal()      # the package file on the page From a file
    _file_read = Signal(str, "QVariantMap")
    _own_read = Signal("QVariantList", "QVariantMap", "QVariantMap")

    sourcesChanged = Signal()   # the page Software sources
    _sources_read = Signal("QVariantList", bool)
    _source_checked = Signal(int, "QVariantMap")

    def __init__(self, file=""):
        super().__init__()
        self._langs = [l.replace("-", "_") for l in system_languages()]
        self._apps = []
        self._by_pkg = {}
        self._installed = {}
        self._own = {}          # the packages that came from a file (debfile.own_packages), also removed ones
        self._sources = {}      # installed app: the name of its source (debfile.source_of)
        self._makers = {}       # the names of the sources of apt (debfile.source_names)
        self._ready = False
        self._picks = []
        self._listed = None     # what the lists were made of
        self._version = 0
        self._starts = {}       # package: its menu entry (desktop_file), asked once
        self._busy = ""         # the package being installed or removed ("" = none)
        self._action = ""
        self._progress = 0
        self._step = ""
        self._refreshing = False
        self._proc = None
        self._updates = []
        self._system = {"bootloader": {}, "restart": False, "auto": False, "last": {}}
        self._checking = False
        self._path = ""         # the package file, and what is in it (debfile.inspect)
        self._file = {}
        self._reading = False
        self._looks = {}        # checksum: its own name and icon (debfile.looks), which take longer
        self._window = FileWindow(self, self.readFile, lambda text: self.failed.emit(_("That did not work: %s") % text))
        self._source_rows = []  # sources.read_sources()
        self._ask_password = True
        self._new_source = {}   # sources.check(), of what was pasted
        self._checking_source = False
        self._source_try = 0
        self._sources_read.connect(self._take_sources)
        self._source_checked.connect(self._take_new_source)
        self._file_read.connect(self._take_file)
        self._loaded.connect(self._take)
        self._own_read.connect(self._take_own)
        self._checked.connect(self._take_updates)
        self.load()
        if self._lists_old():
            self.refresh()
        if file:
            self.readFile(file)

    # ---- the catalogue --------------------------------------------------------

    def load(self):
        def work():
            names = apt_names()
            try:
                picks = json.loads((HERE / "picks.json").read_text())
            except (OSError, ValueError):
                picks = []
            picks = [p for p in picks if p["package"] in names]
            self._installed = installed_packages()

            def show(apps):
                own = [a for a in own_apps() if a["package"] in names]
                self._loaded.emit([a for a in apps if a["package"] in names] + own, picks)

            # The kept list first, so the apps are there at once; then a newer one if the
            # lists of software have changed since.
            apps, fresh = kept_catalogue(self._langs)
            if apps is not None:
                show(apps)
            if not fresh:
                apps = read_catalogue(self._langs)
                show(apps)
            self._read_own({a["package"] for a in apps or []} | {p["package"] for p in picks})
        threading.Thread(target=work, daemon=True).start()

    def _take(self, apps, picks):
        by_pkg = {a["package"]: a for a in apps}
        for p in picks:   # picks are shown first; they fill in what the catalogue lacks
            a = by_pkg.get(p["package"])
            if a is None:
                if not p.get("name"):
                    continue
                a = {"package": p["package"], "name": p["name"], "summary": _(p["summary"]),
                     "description": _(p.get("description", "")), "categories": p.get("categories", []),
                     "keywords": p.get("keywords", ""), "icon": "", "homepage": p.get("homepage", ""),
                     "screenshot": ""}
                apps.append(a)
                by_pkg[a["package"]] = a
            a["pick"] = True
        self._apps = apps
        self._by_pkg = by_pkg
        self._picks = [p["package"] for p in picks if p["package"] in by_pkg]
        self._starts = {}
        listed = [(a["package"], a["name"], a["summary"], a["icon"]) for a in apps]
        if listed != self._listed:      # the same again: keep your place in the list
            self._listed = listed
            self._version += 1
            self._ready = True
            self.catalogueChanged.emit()
        self.changed.emit()
        self.checkUpdates()

    def _read_own(self, apps):
        """Which packages came from a file, and from which source the others are; takes a
        second or two, so never while the window waits."""
        makers = debfile.source_names()
        about = debfile.policy(sorted(apps & self._installed.keys()))
        self._own_read.emit(debfile.own_packages(self._langs, OURS),
                            {name: debfile.source_of(a, makers) for name, a in about.items()}, makers)

    def _take_own(self, apps, sources, makers):
        own = {a["package"]: {**a, "categories": [], "keywords": "", "screenshot": ""} for a in apps}
        own = {**self._own, **own}      # a removed one stays known, so nothing offers to install it
        if (own, sources) != (self._own, self._sources):
            self._own, self._sources, self._makers = own, sources, makers
            self.changed.emit()

    def _known(self, package):
        """What we know of this app: from the catalogue, or else from the package itself."""
        return self._by_pkg.get(package) or self._own.get(package) or {}

    @Slot(str, result=str)
    def source(self, package):
        """Where an installed app came from, in words; "" when that is not known."""
        return self._source_text(package, self._sources.get(package, "")) if package in self._installed else ""

    def _source_text(self, package, source):
        if package in self._own and package in self._installed and not source:
            return _("From a file")
        return _("From %1").replace("%1", source) if source else ""

    def _lists_old(self):
        try:
            newest = max(f.stat().st_mtime for f in LISTS.glob("*_Packages"))
        except ValueError:
            return True
        return time.time() - newest > REFRESH_AFTER

    def _row(self, a):
        return {"package": a["package"], "name": a["name"], "summary": a["summary"],
                "icon": a["icon"], "installed": a["package"] in self._installed}

    ready = Property(bool, lambda self: self._ready, notify=catalogueChanged)
    version = Property(int, lambda self: self._version, notify=catalogueChanged)
    count = Property(int, lambda self: len(self._apps), notify=changed)

    @Slot(str, str, result="QVariantList")
    def apps(self, group, text):
        """The apps of a group ("picks", "installed", "lychee" for our own, a key of GROUPS, or "" for all), matching text."""
        q = text.strip().lower()
        if group == "picks" and not q:
            return [self._row(self._by_pkg[p]) for p in self._picks if p in self._by_pkg]
        if group == "lychee" and not q:
            return [self._row(self._by_pkg[p]) for p in OWN if p in self._by_pkg]
        found = []
        # Apps from a file cannot be installed again from here: only under Installed, and when you search
        own = [a for p, a in self._own.items() if p not in self._by_pkg and p in self._installed
               and (q or group == "installed")]
        for a in self._apps + own:
            if group == "installed" and a["package"] not in self._installed:
                continue
            if group in GROUPS and not any(c in GROUPS[group] for c in a["categories"]):
                continue
            if q:
                name = a["name"].lower()
                if name.startswith(q):
                    score = 4
                elif q in name or q == a["package"]:
                    score = 3
                elif q in a["keywords"].lower() or q in a["package"]:
                    score = 2
                elif q in a["summary"].lower():
                    score = 1
                else:
                    continue
                found.append((-score - (1 if a.get("pick") else 0), a["name"].lower(), a))
            else:
                found.append((0 if a.get("pick") else 1, a["name"].lower(), a))
        found.sort(key=lambda x: (x[0], x[1]))
        return [self._row(a) for *_k, a in found[:300]]

    @Slot(str, result=str)
    def state(self, package):
        """"install", "open" (installed and it can be started), "installed", or "gone" (it came
        from a file and is removed)."""
        if package not in self._installed:
            return "gone" if package in self._own and package not in self._by_pkg else "install"
        return "open" if self._start_of(package) else "installed"

    def _start_of(self, package):
        if package not in self._starts:
            self._starts[package] = desktop_file(package)
        return self._starts[package]

    @Slot(result="QVariant")
    def week(self):
        """The app of the week, or {} while there is none."""
        week = (date.today().toordinal() - 1) // 7      # from Monday to Sunday
        cache = CACHE / "market-week.json"
        try:
            kept = json.loads(cache.read_text())
            kept = kept if isinstance(kept, dict) else {}
        except (OSError, ValueError):
            kept = {}
        package = week_pick(self._picks, self._installed, kept, week)
        if not package:
            return {}
        if kept != {"week": week, "package": package}:
            try:
                CACHE.mkdir(parents=True, exist_ok=True)
                cache.write_text(json.dumps({"week": week, "package": package}))
            except OSError:
                pass
        a = self._by_pkg[package]
        return {**self._row(a), "screenshot": a.get("screenshot", "")}

    @Slot(str, result="QVariant")
    def details(self, package):
        a = self._by_pkg.get(package)
        if not a:
            return self._versions({"name": package, "summary": "", "description": "", "icon": "", "homepage": "", "screenshot": "",
                                   **self._own.get(package, {}), "package": package, "installed": package in self._installed})
        d = dict(a)
        d["installed"] = package in self._installed
        return self._versions(d)

    def _versions(self, d):
        """Add the installed version, the version apt offers, and whether it may be removed."""
        package = d["package"]
        d["version"] = self._installed.get(package, "")
        about = debfile.policy([package]).get(package)
        d["candidate"] = about["candidate"] if about else ""
        self._makers = self._makers or debfile.source_names()
        d["source"] = self._source_text(package, debfile.source_of(about, self._makers) if about else "")
        d["versionShort"] = short_version(d["version"])
        d["candidateShort"] = short_version(d["candidate"])
        d["keep"] = package in KEEP
        return d

    @Slot(str)
    def searchPackages(self, text):
        """Advanced: every package whose name or summary has this text."""
        q = text.strip()
        if len(q) < 2:
            self.packagesFound.emit([])
            return

        def work():
            out = subprocess.run(["apt-cache", "search", "--", re.escape(q)], capture_output=True, text=True)
            rows = []
            for line in out.stdout.splitlines():
                name, _sep, summary = line.partition(" - ")
                rows.append((0 if name.startswith(q.lower()) else 1, name, summary))
            rows = sorted(rows)[:200]
            makers = self._makers or debfile.source_names()
            about = debfile.policy([n for _r, n, _s in rows if n in self._installed])
            source = {n: self._source_text(n, debfile.source_of(a, makers)) for n, a in about.items()}
            self.packagesFound.emit([{"package": n, "summary": s, "installed": n in self._installed,
                                      "version": self._installed.get(n, ""),
                                      "versionShort": short_version(self._installed.get(n, "")),
                                      "source": source.get(n, ""), "keep": n in KEEP}
                                     for _r, n, s in rows])
        threading.Thread(target=work, daemon=True).start()

    # ---- updates ----------------------------------------------------------------

    @Slot()
    def checkUpdates(self):
        if self._checking:
            return
        self._checking = True
        self.updatesChanged.emit()

        def work():
            rows = [{"package": p, "from": a, "to": b,
                     "fromShort": short_version(a), "toShort": short_version(b)}
                    for p, a, b in pending_updates()]
            auto = automatic_updates()
            self._checked.emit(rows, {"bootloader": bootloader(), "restart": restart_needed(),
                                      "auto": auto["on"], "last": auto["last"]})
        threading.Thread(target=work, daemon=True).start()

    def _take_updates(self, rows, system):
        sources = source_packages()
        for r in rows:
            r["group"] = update_group(r["package"], self._by_pkg, self._installed, sources)
            a = self._by_pkg.get(r["package"])
            r["name"] = a["name"] if a else r["package"]
            r["icon"] = a["icon"] if a else ""
            if r["package"] == "lychee-desktop":
                r["name"], r["icon"] = "Lychee Desktop", str(HERE.parent.parent / "branding" / "lychee.svg")
            elif r["package"] == "lychee-pi":
                r["name"], r["icon"] = "Lychee Pi", str(HERE.parent.parent / "branding" / "lychee.svg")
            elif r["package"] == "lychee-apps":
                r["name"], r["icon"] = "Lychee Apps", str(HERE.parent.parent / "branding" / "lychee.svg")
        # Applications first; in the system Lychee first, then packages with a name of their own
        rows.sort(key=lambda r: (r["group"] != "apps", r["package"] != "lychee-desktop",
                                 r["name"] == r["package"], r["name"].lower()))
        self._updates = rows
        self._system = system
        self._checking = False
        try:   # the shell watches this file for the icon in the top bar
            CACHE.mkdir(parents=True, exist_ok=True)
            (CACHE / "updates").write_text(f"{self._count()}\n")
        except OSError:
            pass
        self.updatesChanged.emit()

    def _count(self):
        if FORGETS:              # nothing can be updated now
            return 0
        boot = self._system["bootloader"]
        return len(self._updates) + (1 if boot and not boot["waiting"] else 0)

    def _rows(self):
        """The list of the Updates page: the updates, and the bootloader as part of the system."""
        rows = list(self._updates)
        boot = self._system["bootloader"]
        if boot and not boot["waiting"]:
            first = next((i for i, r in enumerate(rows) if r["group"] == "system"), len(rows))
            rows.insert(first, {"package": "", "name": "", "icon": "", "group": "system", "bootloader": True,
                                "from": boot["from"], "to": boot["to"],
                                "fromShort": boot["from"], "toShort": boot["to"]})
        return rows

    updates = Property("QVariantList", _rows, notify=updatesChanged)
    updateCount = Property(int, _count, notify=updatesChanged)
    restartNeeded = Property(bool, lambda self: self._system["restart"], notify=updatesChanged)
    autoUpdates = Property(bool, lambda self: self._system["auto"], notify=updatesChanged)
    lastAuto = Property("QVariant", lambda self: self._system["last"], notify=updatesChanged)
    forgets = Property(bool, lambda self: FORGETS, constant=True)
    checking = Property(bool, lambda self: self._checking, notify=updatesChanged)

    @Slot(bool)
    def setAutoUpdates(self, on):
        def finished(ok, err):
            if not ok:
                self.failed.emit(_("You are not allowed to install software. Ask the owner of this Pi.")
                                 if "password is required" in err or "not allowed" in err
                                 else _("Updating did not work: %1").replace("%1", err.splitlines()[-1]))
            self.checkUpdates()
        run_helper(self, ["lychee-packages", "auto", "on" if on else "off"], finished)

    @Slot()
    def upgradeAll(self):
        if self._busy or self._refreshing:
            self.failed.emit(_("Wait until the other change is finished."))
            return
        self._busy, self._action, self._progress, self._step = "*", "upgrade", 0, ""
        self.stateChanged.emit()

        def finished(ok, err):
            self._busy, self._action, self._progress, self._step = "", "", 0, ""
            self._installed, self._starts = installed_packages(), {}
            self.stateChanged.emit()
            self.changed.emit()
            self.checkUpdates()
            if ok:
                text = _("Everything is up to date.")
                self.done.emit(text + " " + _("Restart the Pi to finish.") if restart_needed() else text)
            else:
                self.failed.emit(_("Updating did not work: %1").replace("%1", err.splitlines()[-1] if err else "?"))

        def then_bootloader(ok, err):
            # Asked again here: the apt updates can bring a newer bootloader.
            boot = bootloader() if ok else {}
            if not boot or boot["waiting"]:
                finished(ok, err)
                return
            self._progress, self._step = 100, _("Bootloader")
            self.stateChanged.emit()
            run_helper(self, ["lychee-boot", "firmware", "update"], finished)

        if self._updates:
            self._helper(["upgrade"], then_bootloader)
        else:
            then_bootloader(True, "")

    # ---- installing and removing --------------------------------------------

    busy = Property(str, lambda self: self._busy, notify=stateChanged)
    action = Property(str, lambda self: self._action, notify=stateChanged)
    progress = Property(int, lambda self: self._progress, notify=stateChanged)
    step = Property(str, lambda self: self._step, notify=stateChanged)
    refreshing = Property(bool, lambda self: self._refreshing, notify=stateChanged)

    def _helper(self, args, finished, secret=None, file=None):
        """Runs lychee-packages. secret: your password, for what has no sudo rule without one ("" when
        sudo asks for none). file: an open file that the helper reads."""
        proc = QProcess(self)
        buf = {"out": b""}

        def read():
            buf["out"] += bytes(proc.readAllStandardOutput())
            *lines, buf["out"] = buf["out"].split(b"\n")
            for line in lines:
                parts = line.decode(errors="replace").split(" ", 2)
                if parts[0] == "progress" and len(parts) >= 2:
                    self._progress = int(parts[1])
                    self._step = parts[2] if len(parts) > 2 else ""
                    self.stateChanged.emit()

        def end(code, _status):
            err = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
            proc.deleteLater()
            finished(code == 0, helper_problem(err))

        proc.readyReadStandardOutput.connect(read)
        proc.finished.connect(end)
        if file:
            def feed(_written=0):       # a piece at a time: a package can be hundreds of megabytes
                if proc.bytesToWrite() or file.closed:
                    return
                try:
                    part = file.read(1 << 20)
                except OSError:         # the disk was taken out: the helper sees it is not complete
                    part = b""
                if part:
                    proc.write(part)
                else:
                    file.close()
                    proc.closeWriteChannel()

            def begin():
                if secret:              # sudo reads this one line, the helper the rest
                    proc.write((secret + "\n").encode())
                else:
                    feed()
            proc.started.connect(begin)
            proc.bytesWritten.connect(feed)
            proc.finished.connect(lambda *_a: file.close())
        helper = str(HELPERS / "lychee-packages")
        # -k: never a remembered sudo; -S: the password from stdin, -p "": no prompt
        proc.start("sudo", ["-k", "-S", "-p", "", "--", helper, *args] if secret else ["-n", helper, *args])
        return proc

    @Slot()
    def refresh(self):
        if self._refreshing or self._busy:
            return
        self._refreshing = True
        self.stateChanged.emit()

        def finished(ok, err):
            self._refreshing = False
            self.stateChanged.emit()
            if ok:
                self.load()
            else:
                self.checkUpdates()
            if self._path:          # what it needs may be known now
                self.readFile(self._path)

        self._helper(["refresh"], finished)

    def _change(self, action, package):
        # With one of ours also goes what was only there for it (the engine of Pit Crew is large)
        self._run(action, package, [action] + (["--tidy"] if action == "remove" and package in OWN else []) + [package])

    def _run(self, action, package, args, secret=None, file=None):
        if self._busy or self._refreshing:
            self.failed.emit(_("Wait until the other change is finished."))
            return
        name = (self._file.get("name") if file else "") or self._known(package).get("name") or package
        self._busy, self._action, self._progress, self._step = package, action, 0, ""
        self.stateChanged.emit()

        def finished(ok, err):
            self._busy, self._action, self._progress, self._step = "", "", 0, ""
            self._installed, self._starts = installed_packages(), {}
            self.stateChanged.emit()
            self.changed.emit()
            threading.Thread(target=self._read_own, args=(set(self._by_pkg),), daemon=True).start()
            self.checkUpdates()
            if self._path:
                self.readFile(self._path)
            if ok:
                text = (_("%1 is installed.") if action == "install" else _("%1 is removed.")).replace("%1", name)
                self.done.emit(text + " " + _("This Pi forgets that at the next restart.") if FORGETS else text)
            elif err == "changed":
                self.failed.emit(_("The file has changed or is gone. Choose it again."))
            elif "a password is required" in err or "not allowed" in err:
                self.failed.emit(_("You are not allowed to install software. Ask the owner of this Pi."))
            else:
                self.failed.emit((_("%1 could not be installed: %2") if action == "install"
                                  else _("%1 could not be removed: %2")).replace("%1", name).replace("%2", err.splitlines()[-1] if err else "?"))

        self._helper(args, finished, secret, file)

    # ---- a package file from a disk -----------------------------------------

    file = Property("QVariantMap", lambda self: self._file, notify=fileChanged)
    readingFile = Property(bool, lambda self: self._reading, notify=fileChanged)

    @Slot()
    def chooseFile(self):
        downloads = GLib.get_user_special_dir(GLib.UserDirectory.DIRECTORY_DOWNLOAD)
        self._window.open(_("Choose a file…"), _("Open"), (_("Packages (.deb)"), debfile.MIME),
                          downloads if downloads and os.path.isdir(downloads) else None)

    @Slot(str)
    def readFile(self, path):
        """Looks what is in this package file; nothing is installed."""
        path = os.path.abspath(path)
        if path != self._path:
            self._file = {}
        self._path, self._reading = path, True
        self.fileChanged.emit()

        def work():
            found = debfile.inspect(path, KEEP)
            checksum = found.get("checksum")
            self._file_read.emit(path, {**found, "looks": self._looks.get(checksum, {})})
            if checksum and checksum not in self._looks:
                self._looks = {checksum: debfile.looks(path, self._langs, str(CACHE / "market-file"))}
                self._file_read.emit(path, {**found, "looks": self._looks[checksum]})
        threading.Thread(target=work, daemon=True).start()

    def _take_file(self, path, found):
        if path != self._path:          # another one was chosen meanwhile
            return
        known = self._known(found.get("package"))
        looks = found.get("looks") or {}
        problem, detail = found["problem"], found.get("detail", "")
        self._file = {**found, "file": os.path.basename(path), "name": looks.get("name") or known.get("name") or found.get("package") or os.path.basename(path),
                      "icon": looks.get("icon") or known.get("icon", ""), "versionShort": short_version(found.get("version", "")),
                      "installedShort": short_version(found.get("installed", "")),
                      "keep": found.get("package") in KEEP,
                      "why": {
                          "": "",
                          "file": _("This file is not a package that can be installed."),
                          "processor": _("This package is made for another kind of processor (%1), not for this Pi.").replace("%1", detail),
                          "needs": _("This package needs software that is not available for this Pi: %1").replace("%1", detail),
                          "apt": _("This package does not fit with the software on this Pi."),
                          "lychee": _("This package would remove Lychee Desktop, so it cannot be installed."),
                      }[problem]}
        self._reading = False
        self.fileChanged.emit()

    @Slot(str)
    def installFile(self, secret):
        """Installs the file that is shown. The password goes to sudo only and is not kept."""
        found = self._file
        if self._reading or not found or found["problem"] or (found["askPassword"] and not secret):
            return
        if self._busy or self._refreshing:
            self.failed.emit(_("Wait until the other change is finished."))
            return

        def install():
            try:
                file = open(self._path, "rb")
            except OSError:
                self.failed.emit(_("The file has changed or is gone. Choose it again."))
                return
            self._run("install", found["package"], ["file", found["checksum"]], secret if found["askPassword"] else "", file)

        self._with_password(secret, found["askPassword"], found["package"], "install", install)

    def _with_password(self, secret, ask, busy, action, then):
        """Does then() when the password is right, or at once when sudo asks for none."""
        if not ask:
            then()
            return
        proc = QProcess(self)
        env = QProcessEnvironment.systemEnvironment()
        env.insert("LC_ALL", "C")
        proc.setProcessEnvironment(env)
        # Nothing else may start while sudo thinks about it (a wrong password takes seconds)
        self._busy, self._action, self._progress, self._step = busy, action, 0, ""
        self.stateChanged.emit()

        def checked(code, _status):
            err = bytes(proc.readAllStandardError()).decode(errors="replace")
            proc.deleteLater()
            self._busy = self._action = ""
            self.stateChanged.emit()
            if code == 0:
                then()
            elif "may not run sudo" in err or "not in the sudoers" in err:
                self.failed.emit(_("You are not allowed to install software. Ask the owner of this Pi."))
            else:
                self.failed.emit(_("The password is not right."))
        proc.finished.connect(checked)
        proc.started.connect(lambda: (proc.write((secret + "\n").encode()), proc.closeWriteChannel()))
        proc.start("sudo", ["-k", "-S", "-p", "", "-v"])

    # ---- the sources of software ----------------------------------------------

    sources = Property("QVariantList", lambda self: self._source_rows, notify=sourcesChanged)
    sourcePassword = Property(bool, lambda self: self._ask_password, notify=sourcesChanged)
    newSource = Property("QVariantMap", lambda self: self._new_source, notify=sourcesChanged)
    checkingSource = Property(bool, lambda self: self._checking_source, notify=sourcesChanged)

    @Slot()
    def readSources(self):
        def work():
            # sudo -k: also when it remembers your password
            self._sources_read.emit(sources.read_sources(), debfile.run("sudo", "-n", "-k", "true").returncode != 0)
        threading.Thread(target=work, daemon=True).start()

    def _take_sources(self, rows, ask):
        words = {       # what the parts of a source are, for who does not know their names
            "contrib": (_("Additional software (%1)"), _("Free software that needs software with a limited licence.")),
            "non-free": (_("Software with a limited licence (%1)"), _("It costs nothing, but its makers do not allow everything.")),
            "updates": (_("Updates in between (%1)"), _("Fixes that do not wait for the next version of Debian. Better leave this on.")),
            "proposed": (_("Test updates (%1)"), _("They are still being tested and can contain mistakes. Only for who wants to help testing.")),
            "source": (_("Source code (%1)"), _("To build software yourself, with “apt source” in the Terminal. Looking for updates takes a little longer.")),
        }
        words["beta"] = words["proposed"]
        for row in rows:
            row["options"] = [{**o, "title": words[o["key"]][0].replace("%1", o["word"]), "hint": words[o["key"]][1]}
                              for o in row.get("options", [])]
        self._source_rows, self._ask_password = rows, ask
        self.sourcesChanged.emit()

    @Slot(str)
    def checkSource(self, text):
        """Tries the source in these instructions; nothing is changed. "" forgets the last one."""
        self._source_try += 1
        mine = self._source_try
        self._new_source, self._checking_source = {}, bool(text.strip())
        self.sourcesChanged.emit()
        if text.strip():
            threading.Thread(target=lambda: self._source_checked.emit(mine, sources.check(text)), daemon=True).start()

    def _take_new_source(self, which, found):
        if which != self._source_try:       # another one was tried meanwhile
            return
        detail = found.get("detail", "")
        self._new_source = {**found, "why": {
            "": "",
            "none": _("There is no source of software in this text. Look for a line that starts with “deb”."),
            "have": _("You already have this source."),
            "key": _("The key of this source is missing. Paste its address (https://…) here too."),
            "fetch": _("The key of this source could not be fetched: %1").replace("%1", detail),
            "apt": _("This source does not work: %1").replace("%1", detail),
            "empty": _("This source has nothing for this Pi."),
        }[found["problem"]]}
        self._checking_source = False
        self.sourcesChanged.emit()

    @Slot(str)
    def addSource(self, secret):
        """Adds the source that was checked. The password goes to sudo only and is not kept."""
        found = self._new_source
        if found.get("source"):
            self._change_source("add", [], found["name"], secret, found["source"])

    @Slot(str, str, str)
    def changeSource(self, action, file, secret):
        """action: "on", "off" or "remove"."""
        name = next((r["name"] for r in self._source_rows if r["file"] == file and (action == "on" or not r["keep"])), "")
        if name and action in ("on", "off", "remove"):
            self._change_source(action, [file], name, secret)

    @Slot(str, str, bool, str)
    def setSourceOption(self, file, option, on, secret):
        """Turns a part of the source of Debian or Raspberry Pi on or off."""
        title = next((o["title"] for r in self._source_rows if r["file"] == file for o in r["options"] if o["key"] == option), "")
        if title:
            self._change_source("on" if on else "off", ["set", file, option], title, secret)

    def _change_source(self, action, which, name, secret, data=""):
        """which: [] (add), [file], or ["set", file, option]."""
        args = [*which, action] if which[:1] == ["set"] else [action, *which]
        if self._ask_password and not secret:
            return
        if self._busy or self._refreshing:
            self.failed.emit(_("Wait until the other change is finished."))
            return

        def finished(ok, err):
            self._busy = self._action = ""
            self.stateChanged.emit()
            if ok:
                if action == "add":
                    self.checkSource("")
                text = {"add": _("%1 is added."), "on": _("%1 is turned on."), "off": _("%1 is turned off."),
                        "remove": _("%1 is removed.")}[action].replace("%1", name)
                self.done.emit(text + " " + _("This Pi forgets that at the next restart.") if FORGETS else text)
                self._makers = {}
                self.load()
            else:
                self.failed.emit(_("This source could not be changed: %1").replace("%1", err.splitlines()[-1] if err else "?"))
            self.readSources()

        def change():
            self._busy, self._action, self._progress, self._step = "*", "source", 0, ""
            self.stateChanged.emit()
            self._helper(["source", *args], finished,
                         secret if self._ask_password else "", io.BytesIO(data.encode()))

        self._with_password(secret, self._ask_password, "*", "source", change)

    @Slot(str)
    def install(self, package):
        self._change("install", package)

    @Slot(str)
    def remove(self, package):
        self._change("remove", package)

    @Slot(str)
    def open(self, package):
        f = desktop_file(package)
        if f:
            subprocess.Popen(["gio", "launch", f], start_new_session=True,
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def main():
    app = make_app("Market", "lychee-market", HERE / "market.svg")
    start = next((a[2:] for a in sys.argv[1:] if a.startswith("--")), "")
    file = next((a for a in sys.argv[1:] if not a.startswith("--")), "")
    if file:
        start = "file"
    engine = load_window(app, HERE / "qml" / "Main.qml", {
        "theme": Theme(), "market": Market(file), "startPage": start,
    })
    return run_app(app, engine)


if __name__ == "__main__":
    sys.exit(main())

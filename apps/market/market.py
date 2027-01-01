#!/usr/bin/env python3
"""Market: find, install and remove software.

It shows the apps of the software catalogue (AppStream, from Debian), the picks
in picks.json (Raspberry Pi's own apps and favourites) and, under Advanced, every
package, and it installs a package file (.deb) from a disk (debfile.py).
Installing and removing goes into a queue (jobs.py), which goes on when this window closes, and
through the root helper lychee-packages. What asks for your password (a file, a source) is done here.
Apps from Flathub (flathub.py) are between the others once you turn that on; their package is called
"flatpak:" with their id, and they are for you alone.
The Updates page is the one place for all updates: apt (Lychee Desktop comes
that way too) and the Pi's bootloader (through lychee-boot).
"""

import gzip
import html
import io
import json
import locale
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
from PySide6.QtCore import QFileSystemWatcher, QObject, QProcess, QProcessEnvironment, Property, Signal, Slot  # noqa: E402

import debfile   # noqa: E402
import flathub   # noqa: E402
import jobs   # noqa: E402
import sources   # noqa: E402
import twins   # noqa: E402
from filewindow import FileWindow   # noqa: E402
from jobs import BOOTLOADER_WAITS, bootloader   # noqa: E402
from lychee_app import (HELPERS, Theme, _, forgets_changes, helper_problem, load_window, make_app, system_languages,   # noqa: E402
                        run_app, run_helper, time_format)

CATALOGUE = Path("/var/lib/swcatalog/yaml")
ICONS = Path("/var/lib/swcatalog/icons")
CACHE = Path.home() / ".cache" / "lychee"
LISTS = Path("/var/lib/apt/lists")
REFRESH_AFTER = 24 * 3600   # fetch new lists of software when they are older than this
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


def all_installed():
    """The same, with your apps from Flathub."""
    return {**installed_packages(), **flathub.installed()}


def size_words(size):
    """1234567890 bytes: "1.2 GB"."""
    if size >= 999_500_000:
        return locale.format_string("%.1f", size / 1e9) + " GB"
    return f"{max(1, round(size / 1e6))} MB"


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
    return [langs, [[str(f), f.stat().st_mtime] for f in sorted(CATALOGUE.glob("*.yml.gz"))], 3]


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
                "title": text_for(d.get("Name"), ["C"]),
                "ids": [d.get("ID") or "", *((d.get("Provides") or {}).get("ids") or []), *((d.get("Launchable") or {}).get("desktop-id") or [])],
                "summary": text_for(d.get("Summary"), langs),
                "description": plain(text_for(d.get("Description"), langs)),
                "categories": d.get("Categories") or [],
                "keywords": " ".join(text_for(d.get("Keywords"), langs) or []) if isinstance(d.get("Keywords"), dict) else "",
                "icon": icon,
                "homepage": (d.get("Url") or {}).get("homepage", ""),
                "screenshot": shots[0] if shots else "",
                "pick": False,
            }
    for pkg, home in debfile.homepages([p for p, a in apps.items() if not a["homepage"]]).items():
        apps[pkg]["homepage"] = home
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
    queueChanged = Signal()     # which jobs there are, and how each of them stands
    packagesFound = Signal("QVariantList")
    done = Signal(str)
    failed = Signal(str)
    _loaded = Signal("QVariantList", "QVariantList")
    _checked = Signal("QVariantList", "QVariant")
    updatesChanged = Signal()
    fileChanged = Signal()      # the package file on the page From a file
    _file_read = Signal(str, "QVariantMap")
    _own_read = Signal("QVariantList", "QVariantMap", "QVariantMap")
    costChanged = Signal()      # what an app from Flathub takes, or what removing it gives
    _cost_read = Signal(str, "QVariantMap")
    _flathub_read = Signal()

    sourcesChanged = Signal()   # the page Software sources
    sourceDone = Signal()       # a source was changed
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
        self._busy = ""         # the package being installed or removed ("" = none, "*": updates or a source)
        self._action = ""
        self._progress = 0
        self._step = ""
        self._guard = jobs.Inhibitor()
        self._flathub_shown = False     # whether the list has the apps of Flathub
        self._costs = {}        # app from Flathub: what flathub.py says about it, kept until something changes
        self._turn = None       # held while this window itself changes something (_take_turn)
        self._watched = None
        self._queue = jobs.read()
        self._seen = self._queue["last"] + 1        # jobs from before this window: their news is old
        self._news = {j["id"] for j in self._queue["jobs"] if j["state"] != "failed"}
        jobs.FOLDER.mkdir(mode=0o700, parents=True, exist_ok=True)
        self._watcher = QFileSystemWatcher([str(jobs.FOLDER)], self)
        self._watcher.directoryChanged.connect(self._look_queue)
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
        self._cost_read.connect(self._take_cost)
        self._flathub_read.connect(self.load)
        self._checked.connect(self._take_updates)
        self.load()
        self._show_running()
        if self._active():      # broken off (the power went, or someone stopped it): go on
            jobs.start()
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
            picks = [p for p in picks if p["package"] in names or p["package"].startswith(flathub.PREFIX) and flathub.offered()]
            self._installed = all_installed()
            self._flathub_shown = flathub.chosen()
            more, recent = flathub.kept(self._langs) if self._flathub_shown else ([], True)
            listed = {a["package"] for a in more}
            for a in more:
                if a["package"] in self._installed:
                    a["icon"] = flathub.own_icon(a["package"].removeprefix(flathub.PREFIX)) or a["icon"]
            more += [flathub.own_app(p.removeprefix(flathub.PREFIX)) for p in self._installed
                     if p.startswith(flathub.PREFIX) and p not in listed]

            def show(apps):
                own = [a for a in own_apps() if a["package"] in names]
                self._loaded.emit(self._join([a for a in apps if a["package"] in names], [dict(a) for a in more], picks, names) + own, picks)

            # The kept list first, so the apps are there at once; then a newer one if the
            # lists of software have changed since.
            apps, fresh = kept_catalogue(self._langs)
            if apps is not None:
                show(apps)
            if not fresh:
                apps = read_catalogue(self._langs)
                show(apps)
            self._read_own({a["package"] for a in apps or []} | {p["package"] for p in picks})
            if not recent and flathub.here() and self._flathub("list") is not None:
                self._flathub_read.emit()
        threading.Thread(target=work, daemon=True).start()

    @staticmethod
    def _join(apt, flat, picks, names):
        """The two lists as one. An app that is in both knows the other one as its "twin"."""
        if not flat:
            return apt
        have = {a["package"] for a in apt}
        by_flat = {f["package"]: f for f in flat}
        for p in picks:         # of Raspberry Pi, without an entry in the catalogue; _take fills in the words
            if p["package"] in twins.BY_HAND and p["package"] not in have:
                apt.append({"package": p["package"], "name": p["name"], "summary": _(p["summary"]), "description": _(p["description"]),
                            "categories": p["categories"], "keywords": p["keywords"], "icon": "", "homepage": p["homepage"], "screenshot": "", "pick": False})
                have.add(p["package"])
        for package in twins.SUITES:
            f = by_flat.get(flathub.PREFIX + twins.BY_HAND[package])
            if f and package in names and package not in have:
                apt.append({k: f.get(k, "") for k in ("name", "title", "summary", "description", "categories", "keywords", "icon", "homepage", "screenshot")}
                           | {"package": package, "pick": False})
        found = twins.pairs(apt, flat)
        for a in apt:           # also taken away again: the kept list is used twice
            a["twin"] = found.get(a["package"], "")
            if a["twin"]:
                by_flat[a["twin"]]["twin"] = a["package"]
        return apt + flat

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
            elif p["package"].startswith(flathub.PREFIX):   # in our words, and found by them too
                a.update(summary=_(p["summary"]), description=_(p["description"]), keywords=a["keywords"] + " " + p["keywords"])
            if p["package"].startswith(flathub.PREFIX):
                for key in ("verified", "maker", "download", "size", "reach", "first"):
                    a.setdefault(key, p.get(key))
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
        about = debfile.policy(sorted(a for a in apps if not a.startswith(flathub.PREFIX)))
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

    def _twin(self, a):
        """The same app from the other source, when it is there to choose: {} otherwise."""
        twin = self._by_pkg.get(a.get("twin") or "", {})
        offered = twin and (not twin["package"].startswith(flathub.PREFIX) or twin["package"] in self._installed or flathub.chosen())
        return twin if offered else {}

    @Slot(str, result=str)
    def face(self, package):
        """An app from two sources has one card, by its package of apt. Which of the two its button and a click are for:
        the one you have, or that is coming; else the one of apt."""
        twin = self._twin(self._by_pkg.get(package, {})).get("package", "")
        if twin.startswith(flathub.PREFIX) and package not in self._installed and not self.turn(package) \
                and (twin in self._installed or self.turn(twin)):
            return twin
        return package

    @Slot(str, result=str)
    def origin(self, package):
        """Where an app comes from, for its card: "Debian", "Flathub · 120 MB", or both."""
        a = self._by_pkg.get(package, {})
        if package.startswith(flathub.PREFIX):
            return "Flathub" + (" · " + size_words(a["download"]) if a.get("download") else "")
        return ", ".join(filter(None, (self._sources.get(package, ""), "Flathub" if self._twin(a) else "")))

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
            flat = a["package"].startswith(flathub.PREFIX)
            both = [a]
            if group != "installed":        # there each of the two that you have is listed
                if flat and self._twin(a):
                    continue                # it is on the card of the one of apt
                if flat and not q and not flathub.chosen() and a["package"] not in self._installed:
                    continue                # one of our picks: only under Recommended, and when you search
                both = [a, self._twin(a)] if self._twin(a) else both
            if group in GROUPS and not any(c in GROUPS[group] for b in both for c in b["categories"]):
                continue
            if q:
                score = max(self._score(b, q) for b in both)
                if score == 0:
                    continue
                found.append((-score - (1 if a.get("pick") else 0), a["name"].lower(), a))
            else:
                found.append((0 if a.get("pick") and not flat else 1, a["name"].lower(), a))
        found.sort(key=lambda x: (x[0], x[1]))
        return [self._row(a) for *_k, a in found[:300]]

    @staticmethod
    def _score(a, q):
        """How well an app fits what you search for; 0: not at all."""
        name = a["name"].lower()
        if name.startswith(q):
            return 4
        if q in name or q == a["package"]:
            return 3
        if q in a["keywords"].lower() or q in a["package"]:
            return 2
        return 1 if q in a["summary"].lower() else 0

    @Slot(str, result=str)
    def state(self, package):
        """"install", "open" (installed and it can be started), "installed", or "gone" (it came
        from a file and is removed)."""
        if package not in self._installed:
            return "gone" if package in self._own and package not in self._by_pkg else "install"
        return "open" if self._start_of(package) else "installed"

    @staticmethod
    def _menu_entry(package):
        return flathub.menu_entry(package.removeprefix(flathub.PREFIX)) if package.startswith(flathub.PREFIX) \
            else desktop_file(twins.SUITES.get(package, package))

    def _start_of(self, package):
        if package not in self._starts:
            self._starts[package] = self._menu_entry(package)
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
        # Only what every Pi can have at once: one from Flathub is not put forward like this
        package = week_pick([p for p in self._picks if not p.startswith(flathub.PREFIX)], self._installed, kept, week)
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
        d = self._versions({**a, "installed": package in self._installed})
        twin = self._twin(a)
        if twin:
            other = self._versions({**twin, "installed": twin["package"] in self._installed})
            d["choices"] = [self._choice(c) for c in sorted((d, other), key=lambda c: c["package"].startswith(flathub.PREFIX))]
            if other["installed"] and not d["installed"]:
                d["otherWords"] = _("You have this app from %1. The two do not share their settings; you can have both, or remove the other one.").replace("%1", self._choice(other)["source"])
        return d

    def _choice(self, d):
        """One of the two sources on the page of an app."""
        flat = d["package"].startswith(flathub.PREFIX)
        return {"package": d["package"], "source": "Flathub" if flat else self._sources.get(d["package"]) or d["maker_"] or "apt",
                "installed": d["installed"], "version": d["versionShort"] if d["installed"] and d["versionShort"] else d["candidateShort"]}

    def _versions(self, d):
        """Add the installed version, the version apt offers, and whether it may be removed."""
        package = d["package"]
        d["version"] = self._installed.get(package, "")
        if package.startswith(flathub.PREFIX):
            return self._about_flathub(d)
        about = debfile.policy([package]).get(package)
        d["candidate"] = about["candidate"] if about else ""
        self._makers = self._makers or debfile.source_names()
        d["maker_"] = debfile.source_of(about, self._makers) if about else ""
        d["source"] = self._source_text(package, d["maker_"])
        d["versionShort"] = short_version(d["version"])
        d["candidateShort"] = short_version(d["candidate"])
        d["keep"] = package in KEEP
        return d

    # ---- Flathub (flathub.py) ---------------------------------------------------

    flathubOffered = Property(bool, lambda self: flathub.offered(), constant=True)
    flathubOn = Property(bool, lambda self: flathub.chosen(), notify=changed)

    @Slot(bool)
    def setFlathub(self, on):
        """Shows the apps of Flathub, or not. What you installed from it stays, and keeps its updates."""
        if on:
            self._add(kind="flatpak", action="install", package=flathub.PREFIX, name="Flathub", icon="")
        else:
            flathub.choose(False)
            self.load()

    def _flathub(self, *args):
        """What flathub.py answers, or None. It takes a second, and asks Flathub: never while the window waits."""
        own = os.environ.get("LYCHEE_FLATHUB_PROGRAM") if jobs.TEST else None
        out = subprocess.run([*([own] if own else [sys.executable, "-B", str(HERE / "flathub.py")]), *args], capture_output=True, text=True)
        return out.stdout if out.returncode == 0 else None

    def _about_flathub(self, d):
        """The details of an app from Flathub: who made it, what it takes and what it may reach."""
        names = {
            "everything": _("Everything on this Pi that you can reach yourself"),
            "files": _("All your files"),
            "folders": _("Some of your folders"),
            "network": _("The internet and your network"),
            "devices": _("Devices, such as a camera or what is connected to USB"),
            "sound": _("Sound and the microphone"),
            "printers": _("Your printers"),
            "windows": _("Other windows that are made for X11"),
        }
        new, have = d.get("version_new", ""), d["version"]
        d.update(flathub=True, source=_("From %1").replace("%1", "Flathub"), keep=False, candidate=new, versionShort=have, candidateShort=new,
                 reachWords=[names[r] for r in d.get("reach") or [] if r in names],
                 makerWords="" if d.get("verified") is None else
                 _("Flathub has checked that this app comes from its maker: %1").replace("%1", d.get("maker") or "?") if d["verified"]
                 else _("Flathub has not checked who made this package. It can be by someone else than the maker of the app."))
        return d

    @Slot(str)
    def lookCost(self, package):
        """Finds out what installing this app takes, or what removing it gives; costChanged tells when."""
        if package in self._costs:
            return
        if not package.startswith(flathub.PREFIX):
            return self._look_cost_apt(package)
        a, gone = self._by_pkg.get(package, {}), package in self._installed
        # What is known already: all of it the first time, which the pick in picks.json knows
        self._costs[package] = {} if gone else {"words": self._cost_words(*(a.get("first") or [a.get("download"), a.get("size")])), "fits": True}
        self.costChanged.emit()
        if not flathub.here():
            return

        def work():
            out = self._flathub("unused" if gone else "about", package.removeprefix(flathub.PREFIX))
            if out:
                self._cost_read.emit(package, {"unused": json.loads(out)} if gone else json.loads(out))
        threading.Thread(target=work, daemon=True).start()

    def _look_cost_apt(self, package):
        """The same for one of apt, to compare it with the one of Flathub."""
        self._costs[package] = {}
        if package in self._installed:
            return

        def work():
            download, size = debfile.cost(package)
            if download:
                self._cost_read.emit(package, {"download": download, "own": download, "size": size, "fits": True})
        threading.Thread(target=work, daemon=True).start()

    @staticmethod
    def _cost_words(download, size):
        return _("%1 to download, %2 on the disk.").replace("%1", size_words(download)).replace("%2", size_words(size)) if download and size else ""

    def _take_cost(self, package, found):
        if (package in self._installed) != ("unused" in found):     # it was installed or removed meanwhile
            return
        if "unused" in found:
            self._costs[package] = {"unused": size_words(found["unused"]) if found["unused"] else ""}
        else:
            words = self._cost_words(found["download"], found["size"])
            if found["download"] > 1.2 * found["own"]:
                words += " " + _("That is with parts that apps from Flathub share; the next app needs less.")
            if not found["fits"]:
                words += " " + _("There is not enough room for it: %1 is free.").replace("%1", size_words(found["room"]))
            self._costs[package] = {"words": words, "fits": found["fits"]}
        self.costChanged.emit()

    @Slot(str, result="QVariantMap")
    def cost(self, package):
        return self._costs.get(package, {})

    @Slot(str, result=bool)
    def tellsFirst(self, package):
        """Whether Install on a card first shows the app in full: the first one brings much more than itself."""
        return package.startswith(flathub.PREFIX) and package not in self._installed and flathub.first_time()

    @Slot(str, bool, bool)
    def removeWith(self, package, data, unused):
        """Removes an app from Flathub; data: also what it kept of you, unused: also shared parts nobody needs."""
        self._change("remove", package, data=data, unused=unused)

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
            out = self._flathub("updates") if flathub.installed() else None
            rows += [{**r, "fromShort": r["from"], "toShort": r["to"]} for r in json.loads(out or "[]")]
            auto = automatic_updates()
            self._checked.emit(rows, {"bootloader": bootloader(), "restart": restart_needed(),
                                      "auto": auto["on"], "last": auto["last"]})
        threading.Thread(target=work, daemon=True).start()

    def _take_updates(self, rows, system):
        sources = source_packages()
        for r in rows:
            if r["package"].startswith(flathub.PREFIX):
                r.update(group="apps", name=r["name"] or _("Shared parts of Flathub"), icon=self._by_pkg.get(r["package"], {}).get("icon", ""))
                continue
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
        if jobs.sudo() != "sudo":       # a test
            return self.checkUpdates()
        run_helper(self, ["lychee-packages", "auto", "on" if on else "off"], finished)

    @Slot()
    def upgradeAll(self):
        flat = [r for r in self._updates if r["package"].startswith(flathub.PREFIX)]
        if self._count() > len(flat):
            self._add(kind="apt", action="upgrade", package="*", name=_("Updates"), icon=str(HERE / "market.svg"))
        if flat:
            self._add(kind="flatpak", action="upgrade", package="*", name=_("Updates") + " (Flathub)", icon=str(HERE / "market.svg"))

    # ---- the queue (jobs.py) ---------------------------------------------------

    def _busy_name(self):
        """The name of the app that is busy; the queue knows it also when the apps are not read yet."""
        job = next((j for j in self._active() if j["state"] == "running" and j["package"] == self._busy), None)
        return job["name"] if job else self.details(self._busy)["name"]

    busy = Property(str, lambda self: self._busy, notify=stateChanged)
    busyName = Property(str, _busy_name, notify=stateChanged)
    action = Property(str, lambda self: self._action, notify=stateChanged)
    progress = Property(int, lambda self: self._progress, notify=stateChanged)
    step = Property(str, lambda self: self._step, notify=stateChanged)

    def _active(self):
        """The jobs that wait or are busy, with the lists of software, which nobody asked for."""
        return [j for j in self._queue["jobs"] if j["state"] != "failed"]

    def _shown(self):
        """The queue for the screen: what is busy, what waits and what did not work."""
        return [{"id": j["id"], "package": j["package"], "name": j["name"], "icon": j["icon"], "action": j["action"],
                 "state": j["state"], "error": self._problem(j) if j["state"] == "failed" else ""}
                for j in self._queue["jobs"] if j["kind"] != "refresh"]

    queue = Property("QVariantList", _shown, notify=queueChanged)
    waiting = Property(int, lambda self: sum(j["state"] == "waiting" for j in self._shown()), notify=queueChanged)
    queued = Property(bool, lambda self: bool(self._active()), notify=queueChanged)
    refreshing = Property(bool, lambda self: any(j["kind"] == "refresh" for j in self._active()), notify=queueChanged)
    # another program is installing software: the queue waits for that
    hold = Property(bool, lambda self: bool(self._queue["hold"] and self._shown()), notify=queueChanged)
    leaving = Property(str, lambda self: self._queue["after"], notify=queueChanged)     # "reboot"… after this job

    @Slot(str, result=str)
    def turn(self, package):
        """How this package stands in the queue: "waiting", "running", "failed" or ""."""
        return next((j["state"] for j in reversed(self._shown()) if j["package"] == package), "")

    @Slot(str, result=str)
    def problem(self, package):
        """Why the last job of this package did not work, or ""."""
        return next((j["error"] for j in reversed(self._shown()) if j["package"] == package), "")

    def _problem(self, job):
        err, name = helper_problem(job["error"]), job["name"]
        if "a password is required" in err or "not allowed" in err:
            return _("You are not allowed to install software. Ask the owner of this Pi.")
        why = err.splitlines()[-1] if err else "?"
        # apt's own words say a lot here, and nothing that helps
        if re.search("held broken packages|unmet dependencies|Unable to satisfy dependencies", err):
            why = _("This package does not fit with the software on this Pi.")
        if job.get("kind") == "flatpak":
            code, *more = why.split() or ["?"]
            why = {"offline": _("Flathub cannot be reached. Is there an internet connection?"),
                   "signature": _("The signature is not right, so nothing was installed."),
                   "not-found": _("Flathub does not have this app for a Pi."),
                   "no-room": _("There is not enough room on the disk.")}.get(code, why)
            if code == "no-room" and len(more) == 2 and more[0] != "0":
                why = _("It needs %1 on the disk, and %2 is free.").replace("%1", size_words(int(more[0]))).replace("%2", size_words(int(more[1])))
        if job["action"] == "upgrade":
            return _("Updating did not work: %1").replace("%1", why)
        return (_("%1 could not be removed: %2") if job["action"] == "remove"
                else _("%1 could not be installed: %2")).replace("%1", name).replace("%2", why)

    def _show_running(self):
        """What the line at the bottom says, unless this window itself is changing something."""
        if self._turn:
            return
        job = next((j for j in self._active() if j["state"] == "running" and j["kind"] != "refresh"), {})
        self._busy, self._action = job.get("package", ""), job.get("action", "")
        self._progress, self._step = job.get("progress", 0), job.get("step", "")
        self.stateChanged.emit()

    def _look_queue(self, _path=""):
        before, self._queue = self._queue, jobs.read()
        self._show_running()

        def stands(state):
            return [(j["id"], j["state"]) for j in state["jobs"]], state["hold"], state["after"]
        if stands(before) == stands(self._queue):
            return          # only the progress
        ready = [j for j in self._queue["done"] + self._queue["jobs"] if j["state"] in ("done", "failed")
                 and (j["id"] >= self._seen or j["id"] in self._news)]
        self._seen = max([self._seen, *(j["id"] + 1 for j in ready)])
        self._news -= {j["id"] for j in ready}
        self._news |= {j["id"] for j in self._active()}
        self.queueChanged.emit()
        for job in ready:
            self._finished(job)
        if ready and not self._active():
            self._look_again()

    def _finished(self, job):
        if job["kind"] == "refresh":
            if job["state"] == "done":
                self.load()
            if self._path:          # what it needs may be known now
                self.readFile(self._path)
            return
        self._installed, self._starts, self._costs = all_installed(), {}, {}
        self.changed.emit()
        if job["kind"] == "flatpak" and job["state"] == "done" and job["action"] == "install" and \
                self._flathub_shown != flathub.chosen():
            self.load()         # Flathub was turned on with it
        if job["state"] == "failed":
            self.failed.emit(self._problem(job))
        elif job["package"] == flathub.PREFIX:
            self.done.emit(_("%1 is turned on.").replace("%1", "Flathub"))
        elif job["action"] == "upgrade":
            if any(j["action"] == "upgrade" for j in self._active()):       # those of Flathub come after these
                return
            text = _("Everything is up to date.")
            self.done.emit(text + " " + _("Restart the Pi to finish.") if restart_needed() else text)
        else:
            self._say_done(job["action"], job["name"])

    def _say_done(self, action, name):
        text = (_("%1 is removed.") if action == "remove" else _("%1 is installed.")).replace("%1", name)
        self.done.emit(text + " " + _("This Pi forgets that at the next restart.") if FORGETS else text)

    def _look_again(self):
        """After a change: the updates, where apps came from, and the file that is shown."""
        threading.Thread(target=self._read_own, args=(set(self._by_pkg),), daemon=True).start()
        self.checkUpdates()
        if self._path:
            self.readFile(self._path)

    def _add(self, **job):
        jobs.add(**job)
        self._look_queue()      # the button changes at once

    @Slot(int)
    def takeOut(self, number):
        job = next((j for j in self._queue["jobs"] if j["id"] == number), None)
        # The second half of a double click on Install is not meant to take it out again
        if job and (job["state"] == "failed" or time.time() - job["since"] > 0.6):
            jobs.take_out(number)
            self._look_queue()

    @Slot(str)
    def cancel(self, package):
        """Takes the job of this package out of the queue, when it still waits."""
        for job in self._active():
            if job["package"] == package and job["state"] == "waiting":
                self.takeOut(job["id"])

    @Slot(int)
    def tryAgain(self, number):
        job = next((j for j in self._queue["jobs"] if j["id"] == number and j["state"] == "failed"), None)
        if job:
            self._add(**{k: v for k, v in job.items() if k in ("kind", "action", "package", "name", "icon", "tidy", "data", "unused")})

    @Slot()
    def stay(self):
        """Do not restart, turn off or log out after this job after all."""
        with jobs.change() as state:
            state["after"] = ""

    @Slot(bool)
    def watch(self, on):
        """This window is in front: what is done shows here, so the queue sends no notification."""
        if not on and self._watched:
            self._watched.close()
        self._watched = (self._watched or jobs.hold_lock("watching", shared=True)) if on else None

    def _take_turn(self):
        """Before this window changes something itself, with your password: nothing of the queue starts
        meanwhile. That job itself cannot wait, or the password would have to be kept."""
        if self._turn or self._active():
            self.failed.emit(_("This can start when the queue is finished."))
            return False
        self._turn = jobs.hold_lock("turn")
        if not self._turn:      # another window of Market
            self.failed.emit(_("Wait until the other change is finished."))
            return False
        self._guard.on()
        return True

    def _end_turn(self):
        if self._turn:
            self._turn.close()
        self._guard.off()
        self._turn, self._busy, self._action, self._progress, self._step = None, "", "", 0, ""
        self._show_running()

    # ---- installing and removing --------------------------------------------

    def _helper(self, args, finished, secret, file):
        """Runs lychee-packages for what has no sudo rule without a password. secret: yours ("" when sudo
        asks for none). file: an open file that the helper reads."""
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
        proc.start(jobs.sudo(), ["-k", "-S", "-p", "", "--", helper, *args] if secret else ["-n", helper, *args])
        return proc

    @Slot()
    def refresh(self):
        self._add(kind="refresh", action="refresh", package="")

    def _change(self, action, package, **more):
        # With one of ours also goes what was only there for it (the engine of Pit Crew is large)
        app = self._known(package)
        ours = {"tidy": True} if action == "remove" and package in OWN else {}
        self._add(kind="flatpak" if package.startswith(flathub.PREFIX) else "apt", action=action, package=package,
                  name=app.get("name") or package, icon=app.get("icon") or "", **ours, **more)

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
        if not self._take_turn():
            return

        def finished(ok, err):
            self._installed, self._starts = all_installed(), {}
            self._end_turn()
            self.changed.emit()
            self._look_again()
            if ok:
                self._say_done("install", found["name"])
            elif err == "changed":
                self.failed.emit(_("The file has changed or is gone. Choose it again."))
            else:
                self.failed.emit(self._problem({"action": "install", "name": found["name"], "error": err}))

        def install():
            try:
                file = open(self._path, "rb")
            except OSError:
                self._end_turn()
                self.failed.emit(_("The file has changed or is gone. Choose it again."))
                return
            self._begin(found["package"], "install")
            self._helper(["file", found["checksum"]], finished, secret if found["askPassword"] else "", file)

        self._with_password(secret, found["askPassword"], found["package"], "install", install)

    def _begin(self, busy, action):
        self._busy, self._action, self._progress, self._step = busy, action, 0, ""
        self.stateChanged.emit()

    def _with_password(self, secret, ask, busy, action, then):
        """Does then() when the password is right, or at once when sudo asks for none. After _take_turn()."""
        if not ask:
            then()
            return
        proc = QProcess(self)
        env = QProcessEnvironment.systemEnvironment()
        env.insert("LC_ALL", "C")
        proc.setProcessEnvironment(env)
        # Nothing else may start while sudo thinks about it (a wrong password takes seconds)
        self._begin(busy, action)

        def checked(code, _status):
            err = bytes(proc.readAllStandardError()).decode(errors="replace")
            proc.deleteLater()
            if code == 0:
                then()
                return
            self._end_turn()
            if "may not run sudo" in err or "not in the sudoers" in err:
                self.failed.emit(_("You are not allowed to install software. Ask the owner of this Pi."))
            else:
                self.failed.emit(_("The password is not right."))
        proc.finished.connect(checked)
        proc.started.connect(lambda: (proc.write((secret + "\n").encode()), proc.closeWriteChannel()))
        proc.start(jobs.sudo(), ["-k", "-S", "-p", "", "-v"])

    # ---- the sources of software ----------------------------------------------

    sources = Property("QVariantList", lambda self: self._source_rows, notify=sourcesChanged)
    sourcePassword = Property(bool, lambda self: self._ask_password, notify=sourcesChanged)
    newSource = Property("QVariantMap", lambda self: self._new_source, notify=sourcesChanged)
    checkingSource = Property(bool, lambda self: self._checking_source, notify=sourcesChanged)

    @Slot()
    def readSources(self):
        def work():
            # sudo -k: also when it remembers your password
            self._sources_read.emit(sources.read_sources(), debfile.run(jobs.sudo(), "-n", "-k", "true").returncode != 0)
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
        if not self._take_turn():
            return

        def finished(ok, err):
            self._end_turn()
            if ok:
                if action == "add":
                    self.checkSource("")
                text = {"add": _("%1 is added."), "on": _("%1 is turned on."), "off": _("%1 is turned off."),
                        "remove": _("%1 is removed.")}[action].replace("%1", name)
                self.done.emit(text + " " + _("This Pi forgets that at the next restart.") if FORGETS else text)
                self.sourceDone.emit()
                self._makers = {}
                self.load()
            else:
                self.failed.emit(_("This source could not be changed: %1").replace("%1", err.splitlines()[-1] if err else "?"))
            self.readSources()

        def change():
            self._begin("*", "source")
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
        f = self._menu_entry(package)
        if f:
            subprocess.Popen(["gio", "launch", f], start_new_session=True,
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def main():
    app = make_app("Market", "lychee-market", HERE / "market.svg")
    start = next((a[2:] for a in sys.argv[1:] if a.startswith("--")), "")
    file = next((a for a in sys.argv[1:] if not a.startswith("--")), "")
    if file:
        start = "file"
    market = Market(file)
    # The small pictures of Flathub's apps come from the internet: keep them
    keep = {"pictures": CACHE / "market-pictures"} if flathub.chosen() else {}
    engine = load_window(app, HERE / "qml" / "Main.qml", {"theme": Theme(), "market": market, "startPage": start}, **keep)
    return run_app(app, engine)


if __name__ == "__main__":
    sys.exit(main())

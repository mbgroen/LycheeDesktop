"""Internet radio from radio-browser.info: a free, open list of some 50,000
stations, kept up by its users. Popular stations of your country, searching by
name, and your favourites (kept in ~/.config/lychee/music.json).

The service asks clients to say who they are, and to count a click when a
station is played (that keeps the list of popular stations right).
"""

import json
import locale
import os
import threading
import urllib.parse
import urllib.request
from pathlib import Path

from PySide6.QtCore import QObject, Property, Signal, Slot

from lychee_app import _

SERVERS = ["https://all.api.radio-browser.info", "https://de1.api.radio-browser.info",
           "https://nl1.api.radio-browser.info", "https://at1.api.radio-browser.info"]
AGENT = "LycheeDesktop-Music/1.0"
SETTINGS = Path.home() / ".config" / "lychee" / "music.json"
KEEP = ("uuid", "name", "url", "favicon", "country", "countrycode", "tags", "codec", "bitrate", "homepage")


def zone_country():
    """The country of the time zone (Europe/Amsterdam → NL), or ""."""
    # /etc/localtime is what the system uses; /etc/timezone can be an old leftover
    try:
        zone = os.path.realpath("/etc/localtime").split("zoneinfo/", 1)[1]
    except IndexError:
        try:
            zone = Path("/etc/timezone").read_text().strip()
        except OSError:
            return ""
    for table in ("/usr/share/zoneinfo/zone1970.tab", "/usr/share/zoneinfo/zone.tab"):
        try:
            for line in Path(table).read_text().splitlines():
                cols = line.split("\t")
                if len(cols) > 2 and cols[2] == zone and not line.startswith("#"):
                    return cols[0].split(",")[0].upper()
        except OSError:
            continue
    return ""


def my_country():
    """The country for the popular stations: the time zone tells it best (English
    is often chosen in countries where it is not spoken); else the language (nl_NL → NL)."""
    zone = zone_country()
    if zone:
        return zone
    for var in ("LC_ALL", "LC_MESSAGES", "LANG"):
        v = os.environ.get(var, "")
        if "_" in v:
            return v.split("_")[1][:2].upper()
    loc = locale.getlocale()[0] or ""
    return loc.split("_")[1][:2].upper() if "_" in loc else "GB"


def station(raw):
    s = {k: raw.get(k, "") for k in KEEP}
    s["uuid"] = raw.get("stationuuid", s["uuid"])
    s["url"] = raw.get("url_resolved") or raw.get("url", "")
    s["tags"] = ", ".join(t for t in (raw.get("tags") or "").split(",")[:3] if t)
    try:
        s["bitrate"] = int(raw.get("bitrate") or 0)
    except ValueError:
        s["bitrate"] = 0
    return s


def ask(path, params=None):
    """A GET on the first server that answers. Returns the parsed JSON."""
    query = ("?" + urllib.parse.urlencode(params)) if params else ""
    last = None
    for server in SERVERS:
        req = urllib.request.Request(server + path + query, headers={"User-Agent": AGENT})
        try:
            with urllib.request.urlopen(req, timeout=8) as r:
                return json.loads(r.read().decode("utf-8", "replace"))
        except (OSError, ValueError) as e:
            last = e
    raise OSError(str(last) if last else "no server")


class Radio(QObject):
    changed = Signal()
    failed = Signal(str)

    def __init__(self):
        super().__init__()
        self._country = my_country()
        self._popular = []
        self._results = []
        self._loading = ""
        self._query = ""
        self._favourites = self._load()
        self.loadPopular()

    # -- favourites -------------------------------------------------------------------
    def _load(self):
        try:
            return json.loads(SETTINGS.read_text()).get("favourites", [])
        except (OSError, ValueError, AttributeError):
            return []

    def _save(self):
        try:
            data = json.loads(SETTINGS.read_text()) if SETTINGS.exists() else {}
        except (OSError, ValueError):
            data = {}
        data["favourites"] = self._favourites
        try:
            SETTINGS.parent.mkdir(parents=True, exist_ok=True)
            SETTINGS.write_text(json.dumps(data, indent=1))
        except OSError:
            pass

    @Slot(str, result=bool)
    def isFavourite(self, uuid):
        return any(f.get("uuid") == uuid for f in self._favourites)

    @Slot("QVariantMap")
    def toggleFavourite(self, st):
        if self.isFavourite(st.get("uuid", "")):
            self._favourites = [f for f in self._favourites if f.get("uuid") != st.get("uuid")]
        else:
            self._favourites.append({k: st.get(k, "") for k in KEEP})
        self._save()
        self.changed.emit()

    @Slot(int, int)
    def moveFavourite(self, i, j):
        if 0 <= i < len(self._favourites) and 0 <= j < len(self._favourites):
            self._favourites.insert(j, self._favourites.pop(i))
            self._save()
            self.changed.emit()

    # -- the list of stations ---------------------------------------------------------
    def _fetch(self, what, path, params, done):
        self._loading = what
        self.changed.emit()

        def work():
            try:
                found = [station(r) for r in ask(path, params) if r.get("url_resolved") or r.get("url")]
            except OSError:
                found = None
            if found is None:
                self.failed.emit(_("The list of radio stations cannot be reached. Is the computer on the internet?"))
                found = []
            done(found)
            self._loading = ""
            self.changed.emit()
        threading.Thread(target=work, daemon=True).start()

    @Slot()
    def loadPopular(self):
        def done(found):
            self._popular = found
        self._fetch("popular", "/json/stations/search",
                    {"countrycode": self._country, "order": "clickcount", "reverse": "true",
                     "hidebroken": "true", "limit": 100}, done)

    @Slot(str)
    def search(self, text):
        text = text.strip()
        self._query = text
        if len(text) < 2:
            self._results = []
            self.changed.emit()
            return

        def done(found):
            if self._query == text:     # only the newest search counts
                self._results = found
        self._fetch("search", "/json/stations/search",
                    {"name": text, "order": "clickcount", "reverse": "true",
                     "hidebroken": "true", "limit": 100}, done)

    @Slot(str)
    def countClick(self, uuid):
        """Tells radio-browser this station was played (it counts popularity this way)."""
        if uuid:
            threading.Thread(target=lambda: self._quiet(f"/json/url/{uuid}"), daemon=True).start()

    def _quiet(self, path):
        try:
            ask(path)
        except OSError:
            pass

    popular = Property("QVariantList", lambda self: self._popular, notify=changed)
    results = Property("QVariantList", lambda self: self._results, notify=changed)
    favourites = Property("QVariantList", lambda self: self._favourites, notify=changed)
    loading = Property(str, lambda self: self._loading, notify=changed)
    country = Property(str, lambda self: self._country, constant=True)

"""Your own music: the songs in your Music folder, by album, with their covers.

The tags are read with mutagen and kept in ~/.cache/lychee/music-library.json,
so a second start only reads the files that are new or changed. Covers come
from the file itself or from cover.jpg / folder.jpg next to it.
"""

import hashlib
import json
import subprocess
import threading
from pathlib import Path

from PySide6.QtCore import QObject, Property, Signal, Slot

try:
    import mutagen
except ImportError:      # the package depends on python3-mutagen; without it: file names only
    mutagen = None

CACHE = Path.home() / ".cache" / "lychee"
INDEX = CACHE / "music-library.json"
COVERS = CACHE / "music-covers"
SONGS = {".mp3", ".flac", ".ogg", ".oga", ".opus", ".m4a", ".aac", ".wav", ".wma", ".aiff", ".aif", ".alac"}
COVER_FILES = ("cover.jpg", "cover.png", "folder.jpg", "folder.png", "front.jpg", "album.jpg")


def music_dir():
    out = subprocess.run(["xdg-user-dir", "MUSIC"], capture_output=True, text=True).stdout.strip()
    d = Path(out) if out else Path.home() / "Music"
    return d if d != Path.home() else Path.home() / "Music"


def first(tags, *keys):
    for k in keys:
        v = tags.get(k)
        if v:
            return str(v[0] if isinstance(v, list) else v).strip()
    return ""


def number(text):
    try:
        return int(str(text).split("/")[0])
    except ValueError:
        return 0


def embedded_cover(path):
    """The picture inside a song file, as bytes, or None."""
    try:
        f = mutagen.File(path)
    except Exception:   # mutagen raises many kinds of errors for broken files
        return None
    if f is None:
        return None
    pics = getattr(f, "pictures", None)          # FLAC
    if pics:
        return pics[0].data
    tags = getattr(f, "tags", None)
    if tags is None:
        return None
    if hasattr(tags, "getall"):                  # MP3 (ID3)
        apic = tags.getall("APIC")
        if apic:
            return apic[0].data
    covr = tags.get("covr") if hasattr(tags, "get") else None    # M4A
    if covr:
        return bytes(covr[0])
    return None


def read_song(path):
    song = {"path": str(path), "uri": path.as_uri(), "title": path.stem, "artist": "", "album": "",
            "albumartist": "", "track": 0, "disc": 0, "year": "", "length": 0.0}
    if mutagen is None:
        return song
    try:
        f = mutagen.File(path, easy=True)
    except Exception:
        return song
    if f is None:
        return song
    tags = f.tags or {}
    song.update({
        "title": first(tags, "title") or path.stem,
        "artist": first(tags, "artist"),
        "album": first(tags, "album"),
        "albumartist": first(tags, "albumartist"),
        "track": number(first(tags, "tracknumber")),
        "disc": number(first(tags, "discnumber")),
        "year": first(tags, "date", "year")[:4],
        "length": float(getattr(f.info, "length", 0) or 0),
    })
    return song


class Library(QObject):
    changed = Signal()

    def __init__(self):
        super().__init__()
        self._albums = []
        self._scanning = False
        self._folder = str(music_dir())
        self._load_index()
        self.rescan()

    def _load_index(self):
        try:
            self._songs = json.loads(INDEX.read_text())
        except (OSError, ValueError):
            self._songs = {}
        self._albums = self._group(list(self._songs.values()))

    @Slot()
    def rescan(self):
        if self._scanning:
            return
        self._scanning = True
        self.changed.emit()
        threading.Thread(target=self._scan, daemon=True).start()

    def _scan(self):
        root = Path(self._folder)
        known = self._songs
        songs = {}
        if root.is_dir():
            for p in sorted(root.rglob("*")):
                if p.suffix.lower() not in SONGS or not p.is_file():
                    continue
                try:
                    stamp = p.stat().st_mtime
                except OSError:
                    continue
                old = known.get(str(p))
                if old and old.get("mtime") == stamp:
                    songs[str(p)] = old
                    continue
                s = read_song(p)
                s["mtime"] = stamp
                songs[str(p)] = s
        try:
            CACHE.mkdir(parents=True, exist_ok=True)
            INDEX.write_text(json.dumps(songs))
        except OSError:
            pass
        albums = self._group(list(songs.values()))
        # Back to the Qt thread through a queued signal
        self._songs = songs
        self._albums = albums
        self._scanning = False
        self.changed.emit()

    def _group(self, songs):
        albums = {}
        for s in songs:
            folder = str(Path(s["path"]).parent)
            artist = s.get("albumartist") or s.get("artist") or ""
            name = s.get("album") or Path(folder).name
            key = (artist.lower(), name.lower()) if s.get("album") else ("", folder)
            a = albums.setdefault(key, {"key": "|".join(key), "name": name, "artist": artist,
                                        "year": s.get("year", ""), "folder": folder, "songs": []})
            a["songs"].append(s)
        out = []
        for a in albums.values():
            a["songs"].sort(key=lambda s: (s.get("disc", 0), s.get("track", 0), s.get("title", "").lower()))
            artists = {s.get("artist") for s in a["songs"] if s.get("artist")}
            if not a["artist"]:
                a["artist"] = artists.pop() if len(artists) == 1 else ""
            a["cover"] = self._cover(a)
            for s in a["songs"]:
                s["art"] = a["cover"]
                s["kind"] = "song"
            out.append(a)
        out.sort(key=lambda a: (a["artist"].lower(), a["year"], a["name"].lower()))
        return out

    def _cover(self, album):
        folder = Path(album["folder"])
        for name in COVER_FILES:
            for p in (folder / name, folder / name.capitalize()):
                if p.is_file():
                    return p.as_uri()
        if mutagen is None or not album["songs"]:
            return ""
        out = COVERS / (hashlib.sha1(album["key"].encode()).hexdigest() + ".img")
        if out.is_file():
            return out.as_uri()
        data = embedded_cover(album["songs"][0]["path"])
        if not data:
            return ""
        try:
            COVERS.mkdir(parents=True, exist_ok=True)
            out.write_bytes(data)
        except OSError:
            return ""
        return out.as_uri()

    @Slot(str, result="QVariantList")
    def search(self, text):
        """Songs whose title, artist or album has these words."""
        words = text.lower().split()
        if not words:
            return []
        hits = []
        for a in self._albums:
            for s in a["songs"]:
                hay = " ".join((s.get("title", ""), s.get("artist", ""), s.get("album", ""))).lower()
                if all(w in hay for w in words):
                    hits.append(s)
        return hits[:300]

    @Slot()
    def openFolder(self):
        Path(self._folder).mkdir(parents=True, exist_ok=True)
        subprocess.Popen(["pcmanfm", self._folder], start_new_session=True,
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    albums = Property("QVariantList", lambda self: self._albums, notify=changed)
    scanning = Property(bool, lambda self: self._scanning, notify=changed)
    folder = Property(str, lambda self: self._folder, notify=changed)
    count = Property(int, lambda self: len(self._songs), notify=changed)

"""The library: every photo and video of the user, newest first, with favourites and albums.

The list comes from scan.py and is kept in ~/.cache/lychee/photos.json, so the window is there at once.
What the user chose (folders, favourites, albums) is in ~/.config/lychee/photos.json, by the path of the
photo; a photo that was moved to another folder is found again by its size and time.
"""
import hashlib
import json
import os
import unicodedata
from pathlib import Path

from PySide6.QtCore import QDate, QLocale, QStandardPaths

import reading

CHOICES = Path.home() / ".config/lychee/photos.json"
INDEX = Path.home() / ".cache/lychee/photos.json"
SMALL = Path.home() / ".cache/lychee/photos"
PATH, MTIME, SIZE, TAKEN, WIDTH, HEIGHT, LENGTH = range(7)


def standard(where, name):
    """Pictures or Videos of this user; never the whole home folder, which it is when there is none."""
    folder = Path(QStandardPaths.writableLocation(where) or Path.home() / name)
    return folder if folder != Path.home() else Path.home() / name


PICTURES = standard(QStandardPaths.StandardLocation.PicturesLocation, "Pictures")
VIDEOS = standard(QStandardPaths.StandardLocation.MoviesLocation, "Videos")


def plain(text):
    """Small letters without accents, for searching."""
    return "".join(c for c in unicodedata.normalize("NFD", text.lower()) if not unicodedata.combining(c))


def small_of(photo):
    """Where the small picture of a photo is; a changed photo gets another one."""
    name = hashlib.sha1(f"{photo[PATH]}\n{photo[MTIME]}\n{photo[SIZE]}".encode(errors="surrogateescape")).hexdigest()
    return SMALL / name[:2] / (name + ".jpg")


class Library:
    def __init__(self):
        self.photos, self.by_path, self.folders_seen = [], {}, []
        self._words, self._months = {}, {}
        self._read_choices()
        self.load(whole=False)

    # ---- what the user chose ----

    def _read_choices(self):
        try:
            saved = json.loads(CHOICES.read_text())
        except (OSError, ValueError):
            saved = {}
        saved = saved if isinstance(saved, dict) else {}

        def paths(value):
            return [p for p in value if isinstance(p, str)] if isinstance(value, list) else []
        self.folders = paths(saved.get("folders"))
        self.favourites = dict.fromkeys(paths(saved.get("favourites")))      # a set that keeps its order
        self.albums = [{"id": str(a["id"]), "name": a["name"], "photos": dict.fromkeys(paths(a.get("photos")))}
                       for a in saved.get("albums") or [] if isinstance(a, dict) and a.get("id") and isinstance(a.get("name"), str)]

    def save(self):
        CHOICES.parent.mkdir(parents=True, exist_ok=True)
        part = CHOICES.with_suffix(".part")
        part.write_text(json.dumps({"folders": self.folders, "favourites": list(self.favourites),
                                    "albums": [{**a, "photos": list(a["photos"])} for a in self.albums]},
                                   indent=1))
        part.replace(CHOICES)

    def wanted(self):
        """The folders for scan.py. Of Videos only the videos: a timelapse keeps its photos there meanwhile."""
        return [[str(PICTURES), "all"], [str(VIDEOS), "video"], *([f, "all"] for f in self.folders)]

    def holds(self, path):
        """Whether a file lies in one of the folders of the library."""
        return any(Path(path).is_relative_to(f) and (w == "all" or reading.kind(path) == w) for f, w in self.wanted()) \
            and not any(part.startswith(".") for part in Path(path).parts[1:-1])

    # ---- the list ----

    def load(self, whole=True):
        """Reads what scan.py found. whole: it has seen everything, so what is gone may have moved."""
        try:
            found = json.loads(INDEX.read_text())
            rows = [(p, *v) for p, v in found["photos"].items() if len(v) == 6]
        except (OSError, ValueError, KeyError, TypeError, AttributeError):
            return
        before = self.by_path
        self.folders_seen = found.get("folders", [])
        self._take(rows)
        if whole and before:
            self._follow(before)

    def _take(self, rows):
        rows.sort(key=lambda r: (r[TAKEN], r[PATH]), reverse=True)
        self.photos, self.by_path = rows, {r[PATH]: r for r in rows}
        self._words = {}

    def _follow(self, before):
        """Favourites and albums go along with photos that were moved or got another name."""
        gone = [p for p in self.marked() if p not in self.by_path and p in before and not os.path.exists(p)]
        if not gone:
            return
        fresh = {}
        for path, row in self.by_path.items():
            if path not in before:
                fresh.setdefault((row[MTIME], row[SIZE]), []).append(path)
        moves = {p: fresh[key][0] for p in gone if len(fresh.get(key := before[p][MTIME:SIZE + 1], [])) == 1}
        if moves:
            self.rename(moves)

    def marked(self):
        return [*self.favourites, *(p for a in self.albums for p in a["photos"])]

    def rename(self, moves):
        """{old path: new path}, in the favourites and albums."""
        self.favourites = dict.fromkeys(moves.get(p, p) for p in self.favourites)
        for album in self.albums:
            album["photos"] = dict.fromkeys(moves.get(p, p) for p in album["photos"])
        self.save()

    def put(self, path):
        """Adds one file, or reads it again after a change."""
        path = Path(path)
        state = path.stat()
        row = (str(path), state.st_mtime, state.st_size, *reading.info(path))
        self._take([r for r in self.photos if r[PATH] != row[PATH]] + [row])
        return row

    def drop(self, paths):
        """Files the user deleted: out of the list, favourites and albums."""
        paths = set(paths)
        self._take([r for r in self.photos if r[PATH] not in paths])
        self.favourites = {p: None for p in self.favourites if p not in paths}
        for album in self.albums:
            album["photos"] = {p: None for p in album["photos"] if p not in paths}
        self.save()

    def bring_back(self, rows, favourites, albums):
        """Undoes drop(): the rows, favourites and {album: paths} as they were."""
        self._take([r for r in self.photos if r[PATH] not in {row[PATH] for row in rows}] + rows)
        self.favourites.update(dict.fromkeys(favourites))
        for key, paths in albums.items():
            if album := self.album(key):
                album["photos"].update(dict.fromkeys(paths))
        self.save()

    # ---- albums and favourites ----

    def album(self, key):
        return next((a for a in self.albums if a["id"] == key), None)

    def new_album(self, name):
        key = str(max([int(a["id"]) for a in self.albums if a["id"].isdigit()], default=0) + 1)
        self.albums.append({"id": key, "name": name, "photos": {}})
        self.albums.sort(key=lambda a: plain(a["name"]))
        self.save()
        return key

    # ---- looking ----

    def show(self, page, query=""):
        """The photos of a page: all, favourites, videos or album:<id>, with every word of the query."""
        rows = self.photos
        if page == "favourites":
            rows = [r for r in rows if r[PATH] in self.favourites]
        elif page == "videos":
            rows = [r for r in rows if r[LENGTH] or reading.kind(r[PATH]) == "video"]
        elif page.startswith("album:"):
            album = self.album(page[6:])
            rows = [r for r in rows if album and r[PATH] in album["photos"]]
        words = plain(query).split()
        if words:
            names = {}
            for album in self.albums:
                for path in album["photos"]:
                    names[path] = names.get(path, "") + " " + plain(album["name"])
            rows = [r for r in rows if self._matches(r, words, names)]
        return rows

    def _matches(self, row, words, names):
        path = row[PATH]
        text = self._words.get(path)
        if text is None:
            text = self._words[path] = f"{plain(self.short(path))} {self._month(row[TAKEN][:7])} {row[TAKEN][:10]}"
        days = {row[TAKEN][8:10], row[TAKEN][8:10].lstrip("0")}
        text += names.get(path, "")
        # A short number is a day, not a piece of IMG_1234: "12 july"
        return all(w in days if w.isdigit() and len(w) < 3 else w in text for w in words)

    def _month(self, month):
        """"2025-07" as "july 2025 juli", in English and the language of the system."""
        if month not in self._months:
            try:
                year, number = int(month[:4]), int(month[5:7])
                own, english = QLocale.system(), QLocale(QLocale.Language.English)
                self._months[month] = plain(f"{english.standaloneMonthName(number)} {own.standaloneMonthName(number)} {own.monthName(number)} {year}")
            except ValueError:
                self._months[month] = ""
        return self._months[month]

    def short(self, path):
        """A path inside its library folder, for searching: not the folders above it."""
        for folder, _wanted in self.wanted():
            if path.startswith(folder + "/"):
                return Path(folder).name + path[len(folder):] if folder in self.folders else path[len(folder) + 1:]
        return os.path.basename(path)


def month_title(month):
    """"2025-07" as "July 2025", as the language writes it."""
    try:
        date = QDate(int(month[:4]), int(month[5:7]), 1)
    except ValueError:
        return month
    name = QLocale.system().standaloneMonthName(date.month())
    return f"{name[:1].upper()}{name[1:]} {date.year()}"

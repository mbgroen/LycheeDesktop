#!/usr/bin/env python3
"""Photos: all photos and videos of the user in one library, by date, with favourites, albums and searching.
Also looks at one photo (the app that opens pictures), edits it, and copies photos from a stick, card or phone.

    photos.py [photo…]

The list is library.py; the slow work is done by programs beside the window: scan.py (looking for photos),
thumbs.py (small pictures) and bring.py (copying). edit.py edits, and always keeps the original.
Nothing leaves the Pi.
"""
import json
import os
import subprocess
import sys
import threading
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))
from lychee_app import Theme, _, load_window, make_app, run_app, time_format   # noqa: E402

from gi.repository import Gio, GLib   # noqa: E402
from PySide6.QtCore import (QDate, QFileSystemWatcher, QLocale, QObject, QProcess, Property, QTimer, QUrl,   # noqa: E402
                            Signal, Slot)
from PySide6.QtGui import QImage, QImageReader   # noqa: E402
from PySide6.QtQuick import QQuickImageProvider   # noqa: E402

import edit   # noqa: E402
import reading   # noqa: E402
import wastebasket   # noqa: E402
from filewindow import FileWindow   # noqa: E402
from library import (HEIGHT, INDEX, LENGTH, PATH, PICTURES, SIZE, SMALL, TAKEN, VIDEOS, WIDTH, Library,   # noqa: E402
                     month_title, small_of)

WATCHED = 500           # folders; each one takes a little of the system
WAITING = 150           # small pictures; what scrolled by long ago does not have to be made
LARGEST = 1400          # pixels of the photo while editing
CAMERAS = ("gphoto2", "mtp", "afc")


def url(path):
    return QUrl.fromLocalFile(str(path)).toString(QUrl.ComponentFormattingOption.FullyEncoded)


def date_text(taken):
    """"Saturday 12 July 2025, 14:03", as the language writes it."""
    try:
        when = datetime.fromisoformat(taken)
    except ValueError:
        return ""
    return f"{QLocale.system().toString(QDate(when.year, when.month, when.day), QLocale.FormatType.LongFormat)}, {when.strftime(time_format()).lstrip('0') or '0'}"


def length_text(seconds):
    seconds = round(seconds)
    h, m, s = seconds // 3600, seconds // 60 % 60, seconds % 60
    return f"{h}:{m:02d}:{s:02d}" if h else f"{m}:{s:02d}" if seconds else ""


class Small(QObject):
    """The small pictures: two programs that make them, the ones asked last first."""
    ready = Signal(str)         # the path of the photo

    def __init__(self, parent):
        super().__init__(parent)
        self._wait, self._bad, self._there = {}, set(), set()
        self._workers = [None, None]
        self._jobs = [None, None]

    def of(self, photo):
        """Its address, or "" while it is being made."""
        small = small_of(photo)
        if small in self._there or small.exists():
            self._there.add(small)
            return url(small)
        if small not in self._bad and not any(j and j[1] == small for j in self._jobs):
            self._wait.pop(small, None)
            self._wait[small] = photo[PATH]
            while len(self._wait) > WAITING:
                del self._wait[next(iter(self._wait))]
            QTimer.singleShot(0, self._go)
        return ""

    def is_bad(self, photo):
        return small_of(photo) in self._bad

    def _go(self):
        for n in range(len(self._workers)):
            if self._jobs[n] or not self._wait:
                continue
            small, path = self._wait.popitem()
            if self._workers[n] is None:
                self._workers[n] = self._start(n)
            self._jobs[n] = (path, small)
            self._workers[n].write(json.dumps({"path": path, "small": str(small)}).encode() + b"\n")
            self._workers[n].clock.start(20_000)

    def _start(self, n):
        worker = QProcess(self)
        worker.setStandardErrorFile(QProcess.nullDevice())
        worker.readyReadStandardOutput.connect(lambda: self._answer(n))
        worker.finished.connect(lambda *_: self._died(n, worker))
        worker.clock = QTimer(worker, singleShot=True)              # a video that never answers
        worker.clock.timeout.connect(worker.kill)
        worker.start(sys.executable, ["-B", str(HERE / "thumbs.py")])
        return worker

    def _end(self, n, ok):
        self._workers[n].clock.stop()
        (path, small), self._jobs[n] = self._jobs[n], None
        (self._there if ok else self._bad).add(small)
        self.ready.emit(path)

    def _answer(self, n):
        while self._workers[n] and self._workers[n].canReadLine():
            ok = bytes(self._workers[n].readLine().data()).strip() == b"ok"
            if self._jobs[n]:
                self._end(n, ok)
        self._go()

    def _died(self, n, worker):
        if self._workers[n] is not worker:
            return
        if self._jobs[n]:
            self._end(n, False)
        self._workers[n] = None
        worker.deleteLater()
        self._go()

    def stop(self):
        self._wait.clear()
        for n, worker in enumerate(self._workers):
            if worker:
                self._workers[n] = None
                worker.kill()
                worker.waitForFinished(1000)


class Photos(QObject):
    changed = Signal()          # what is shown
    listsChanged = Signal()     # albums and folders
    smallReady = Signal(str)
    said = Signal(str)
    failed = Signal(str)
    deleted = Signal(str, bool, bool)       # what to tell, whether it is bad news, whether it can be undone

    def __init__(self):
        super().__init__()
        self._library = Library()
        self._small = Small(self)
        self._small.ready.connect(self.smallReady)
        self._page, self._query, self._rows, self._outside = "all", "", [], []
        self._chosen, self._version, self._groups = {}, 0, []
        self._undo = []                                     # what was deleted last
        self._scan, self._again = None, False
        self._window = FileWindow(self, self._add_folder, self.failed.emit)
        self._watch = QFileSystemWatcher(self)
        self._soon = QTimer(self, singleShot=True, interval=1500)
        self._soon.timeout.connect(self.refresh)
        self._watch.directoryChanged.connect(lambda _p: self._soon.start())
        self._show()
        self.refresh()

    # ---- looking for photos ----

    @Slot()
    def refresh(self):
        if self._scan:
            self._again = True
            return
        self._scan = QProcess(self)
        self._scan.setStandardErrorFile(QProcess.nullDevice())
        self._scan.readyReadStandardOutput.connect(self._scanned)
        self._scan.finished.connect(self._scan_ended)
        self._scan.start(sys.executable, ["-B", str(HERE / "scan.py"), str(INDEX), str(SMALL), json.dumps(self._library.wanted())])
        self.changed.emit()

    def _scanned(self):
        for line in bytes(self._scan.readAllStandardOutput().data()).split():
            self._library.load(whole=line == b"done")
            self._show()
            if line == b"done":
                self._watch_folders()

    def _scan_ended(self, *_):
        self._scan.deleteLater()
        self._scan = None
        self.changed.emit()
        self.listsChanged.emit()
        if self._again:
            self._again = False
            self._soon.start()

    def _watch_folders(self):
        wanted = [f for f, _w in self._library.wanted()] + self._library.folders_seen
        # Of a folder that is not there (yet) the one above it: a drive that comes back
        wanted = {f if os.path.isdir(f) else str(Path(f).parent) for f in wanted[:WATCHED]}
        now = set(self._watch.directories())
        if gone := now - wanted:
            self._watch.removePaths(list(gone))
        if new := [f for f in wanted - now if os.path.isdir(f)]:
            self._watch.addPaths(new)

    # ---- what is shown ----

    def _show(self):
        self._rows = self._outside if self._page == "outside" else self._library.show(self._page, self._query)
        groups = []
        if self._page == "outside":
            groups = [{"title": "", "first": 0, "count": len(self._rows)}] if self._rows else []
        else:
            month = None
            for i, row in enumerate(self._rows):
                if row[TAKEN][:7] != month:
                    month = row[TAKEN][:7]
                    groups.append({"title": month_title(month), "first": i, "count": 0})
                groups[-1]["count"] += 1
        self._groups = groups
        there = {r[PATH] for r in self._rows}
        self._chosen = {p: None for p in self._chosen if p in there}
        self._touch()

    def _touch(self):
        self._version += 1
        self.changed.emit()

    @Slot(str)
    def show(self, page):
        self._page, self._query, self._chosen = page, "", {}
        self._show()

    @Slot(str)
    def search(self, query):
        if query != self._query:
            self._query = query
            self._show()

    @Slot()
    def again(self):
        """After looking at a photo: what is no favourite any more leaves the favourites."""
        self._show()

    def _row(self, i):
        return self._rows[i] if 0 <= i < len(self._rows) else None

    @Slot(int, result="QVariantMap")
    def at(self, i):
        row = self._row(i)
        if not row:
            return {}
        path = row[PATH]
        return {"path": path, "url": url(path), "name": os.path.basename(path), "small": self._small.of(row), "bad": self._small.is_bad(row),
                "video": reading.kind(path) == "video", "length": length_text(row[LENGTH]), "date": date_text(row[TAKEN]),
                "favourite": path in self._library.favourites, "chosen": path in self._chosen,
                "ours": path in self._library.by_path, "editable": Path(path).suffix.lower() in edit.EDITABLE}

    @Slot(str, result=int)
    def indexOf(self, path):
        return next((i for i, r in enumerate(self._rows) if r[PATH] == path), -1)

    @Slot(int, result="QVariantList")
    def about(self, i):
        """What there is to know about a photo, as [what, text]."""
        row = self._row(i)
        if not row:
            return []
        try:
            camera = reading.camera(row[PATH])
        except OSError:
            camera = ""
        size = QLocale.system().formattedDataSize(row[SIZE], 1, QLocale.DataSizeFormat.DataSizeTraditionalFormat)
        albums = ", ".join(a["name"] for a in self._library.albums if row[PATH] in a["photos"])
        return [[what, text] for what, text in (
            (_("Name"), os.path.basename(row[PATH])), (_("Date"), date_text(row[TAKEN])), (_("Camera"), camera),
            (_("Size"), f"{row[WIDTH]} × {row[HEIGHT]}  ·  {size}" if row[WIDTH] else size), (_("Length"), length_text(row[LENGTH])),
            (_("Albums"), albums), (_("Folder"), str(Path(row[PATH]).parent).replace(str(Path.home()), "~", 1))) if text]

    # ---- choosing several ----

    @Slot(int)
    def choose(self, i):
        if row := self._row(i):
            if row[PATH] in self._chosen:
                del self._chosen[row[PATH]]
            else:
                self._chosen[row[PATH]] = None
            self._touch()

    @Slot(int, int)
    def chooseRange(self, a, b):
        self._chosen.update({r[PATH]: None for r in self._rows[max(0, min(a, b)):max(a, b) + 1]})
        self._touch()

    @Slot()
    def chooseNone(self):
        self._chosen = {}
        self._touch()

    def _targets(self, i):
        """The photo that is looked at, or with -1 the chosen ones."""
        row = self._row(i)
        return [row[PATH]] if row else [p for p in self._chosen] if i < 0 else []

    @Slot(int, result=bool)
    def allFavourite(self, i):
        paths = self._targets(i)
        return bool(paths) and all(p in self._library.favourites for p in paths)

    # ---- favourites and albums ----

    @Slot(int)
    def favourite(self, i):
        """Makes it a favourite, or not any more. Of several: all of them, unless they all were."""
        paths, marks = self._targets(i), self._library.favourites
        if all(p in marks for p in paths):
            for p in paths:
                del marks[p]
        else:
            marks.update(dict.fromkeys(paths))
        self._library.save()
        if i < 0:
            self._chosen = {}
            self._show()
        else:
            self._touch()

    @Slot(str, int)
    def addToAlbum(self, key, i):
        if album := self._library.album(key):
            paths = self._targets(i)
            album["photos"].update(dict.fromkeys(paths))
            self._library.save()
            self.listsChanged.emit()
            self.said.emit(_("Added to %s.").replace("%s", album["name"]))
            if i < 0:
                self.chooseNone()

    @Slot(str, int)
    def newAlbum(self, name, i):
        """i: the photo to put in it, -1 the chosen ones, -2 none."""
        if name := " ".join(name.split()):
            key = self._library.new_album(name)
            self.listsChanged.emit()
            if i > -2 and self._targets(i):
                self.addToAlbum(key, i)
            else:
                self.show(f"album:{key}")

    @Slot(str, str)
    def renameAlbum(self, key, name):
        name, album = " ".join(name.split()), self._library.album(key)
        if name and album:
            album["name"] = name
            self._library.save()
            self.listsChanged.emit()

    @Slot(str)
    def deleteAlbum(self, key):
        self._library.albums = [a for a in self._library.albums if a["id"] != key]
        self._library.save()
        self.listsChanged.emit()
        self.show("all")

    @Slot(int)
    def takeOut(self, i):
        """Out of the album that is open; the photo itself stays."""
        if album := self._library.album(self._page[6:]) if self._page.startswith("album:") else None:
            for p in self._targets(i):
                album["photos"].pop(p, None)
            self._library.save()
            self.listsChanged.emit()
            self._show()

    # ---- the files ----

    @Slot(int)
    def trash(self, i):
        gone, stay, undo = [], 0, []
        for path in self._targets(i):
            kept = edit.folder_of(path) if edit.original(path) else None
            entry = originals = None
            try:
                entry = wastebasket.put(path)
                gone.append(path)
            except GLib.Error as e:
                if e.matches(Gio.io_error_quark(), Gio.IOErrorEnum.NOT_FOUND):
                    gone.append(path)
                else:
                    stay += 1
                continue
            if kept:                                        # the original of an edited photo goes along
                try:
                    originals = wastebasket.put(str(kept))
                except GLib.Error:
                    pass
            if entry:                                       # all that is needed to bring it back
                undo.append({"path": path, "entry": entry, "originals": originals, "row": self._library.by_path.get(path),
                             "outside": next(((n, r) for n, r in enumerate(self._outside) if r[PATH] == path), None),
                             "favourite": path in self._library.favourites,
                             "albums": [a["id"] for a in self._library.albums if path in a["photos"]]})
        if gone:
            self._undo = undo
        self._outside = [r for r in self._outside if r[PATH] not in gone]
        self._library.drop(gone)
        self.listsChanged.emit()
        self._show()
        if stay:
            self.deleted.emit(_("This drive has no Wastebasket. Delete it in Files."), True, bool(gone and undo))
        else:
            self.deleted.emit(_("In the Wastebasket."), False, bool(undo))

    @Slot()
    def undoTrash(self):
        """Back from the Wastebasket, with favourite, albums and the original of an edited photo."""
        back, lost, rows, outside, favourites, albums = 0, 0, [], [], [], {}
        for item in self._undo:
            path = item["path"]
            new = str(edit.free_name(path)) if os.path.lexists(path) else path     # never over another file
            if not wastebasket.back(item["entry"], new):
                lost += 1
                continue
            back += 1
            if item["originals"] and not wastebasket.back(item["originals"], str(edit.folder_of(new))):
                lost += 1
            if item["row"]:
                rows.append((new, *item["row"][1:]))
            if item["outside"]:
                outside.append((item["outside"][0], (new, *item["outside"][1][1:])))
            if item["favourite"]:
                favourites.append(new)
            for key in item["albums"]:
                albums.setdefault(key, []).append(new)
        self._undo = []
        self._library.bring_back(rows, favourites, albums)
        for n, row in sorted(outside):
            self._outside.insert(n, row)
        self.listsChanged.emit()
        self._show()
        self._soon.start()                                  # a scan that was running has not seen them
        if lost:
            self.failed.emit(_("Not everything could be put back. Look in the Wastebasket."))
        elif back:
            self.said.emit(_("Put back."))

    @Slot(int)
    def showInFiles(self, i):
        if row := self._row(i):
            subprocess.Popen(["nemo", row[PATH]], start_new_session=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    @Slot(str, str)
    def edited(self, old, new):
        """The editor saved a photo, maybe as another file."""
        if old in self._library.by_path or self._library.holds(new):
            if old != new:
                self._library._take([r for r in self._library.photos if r[PATH] != old])
                self._library.rename({old: new})
            self._library.put(new)
        self._outside = [self._read(new) if r[PATH] == old else r for r in self._outside]
        self._show()

    @staticmethod
    def _read(path):
        state = os.stat(path)
        return (str(path), state.st_mtime, state.st_size, *reading.info(path))

    def taken(self, path):
        row = self._library.by_path.get(path) or next((r for r in self._outside if r[PATH] == path), None)
        return row[TAKEN] if row else ""

    def open(self, paths):
        """Files from the command line. Returns which one to show. From the library: between all photos;
        from another folder: between the photos there."""
        paths = [os.path.realpath(p) for p in paths if os.path.isfile(p) and reading.kind(p)]
        if not paths:
            return -1
        first = paths[0]
        if len(paths) == 1 and self._library.holds(first):
            if first not in self._library.by_path:
                self._library.put(first)
            self.show("all")
            return self.indexOf(first)
        if len(paths) == 1:
            folder = os.path.dirname(first)
            paths = [os.path.join(folder, n) for n in sorted(os.listdir(folder), key=str.lower) if reading.is_ours(n) or n == os.path.basename(first)]
        self._outside = []
        for path in paths[:5000]:
            try:
                self._outside.append(self._read(path))
            except OSError:
                continue
        self.show("outside")
        return self.indexOf(first)

    # ---- folders of the library ----

    def _folders(self):
        out = []
        for folder, _w in self._library.wanted():
            out.append({"path": folder, "name": Path(folder).name, "own": folder in self._library.folders, "there": os.path.isdir(folder),
                        "where": folder.replace(str(Path.home()), "~", 1),
                        "count": sum(p.startswith(folder + "/") for p in self._library.by_path)})
        return out

    @Slot()
    def addFolder(self):
        self._window.folder(_("Add a folder"), _("Add"))

    def _add_folder(self, folder):
        folder = os.path.realpath(folder)
        if Path.home().is_relative_to(folder):
            self.failed.emit(_("Choose a folder with photos, not the whole home folder or system."))
        elif folder == str(VIDEOS) or folder in self._library.folders or Path(folder).is_relative_to(PICTURES):
            self.failed.emit(_("That folder is in the library already."))
        else:
            self._library.folders.append(folder)
            self._library.save()
            self.listsChanged.emit()
            self.refresh()

    @Slot(str)
    def removeFolder(self, folder):
        self._library.folders = [f for f in self._library.folders if f != folder]
        self._library.save()
        self.listsChanged.emit()
        self.refresh()

    def stop(self):
        self._small.stop()
        if self._scan:
            self._scan.finished.disconnect()
            self._scan.kill()
            self._scan.waitForFinished(1000)

    version = Property(int, lambda self: self._version, notify=changed)
    page = Property(str, lambda self: self._page, notify=changed)
    query = Property(str, lambda self: self._query, notify=changed)
    count = Property(int, lambda self: len(self._rows), notify=changed)
    total = Property(int, lambda self: len(self._library.photos), notify=changed)
    groups = Property("QVariantList", lambda self: self._groups, notify=changed)
    chosen = Property(int, lambda self: len(self._chosen), notify=changed)
    canUndo = Property(bool, lambda self: bool(self._undo), notify=changed)
    scanning = Property(bool, lambda self: self._scan is not None, notify=changed)
    albums = Property("QVariantList", lambda self: [{"id": a["id"], "name": a["name"]} for a in self._library.albums], notify=listsChanged)
    folders = Property("QVariantList", _folders, notify=listsChanged)


class Preview(QQuickImageProvider):
    """The photo while it is edited, as image://edit/<number>."""
    def __init__(self):
        super().__init__(QQuickImageProvider.ImageType.Image)
        self.picture = QImage()

    def requestImage(self, _id, size, _wanted):
        return self.picture


class Editor(QObject):
    changed = Signal()
    opened = Signal(bool)
    saved = Signal(str, str)            # the old and the new path
    failed = Signal(str)
    _loaded = Signal(object)
    _written = Signal(object)

    def __init__(self, photos):
        super().__init__()
        self.preview, self._photos = Preview(), photos
        self._path, self._photo, self._edit, self._begin = "", None, edit.clean({}), edit.clean({})
        self._number, self._size, self._framing, self._busy, self._again = 0, (1, 1), True, False, False
        self._soon = QTimer(self, singleShot=True, interval=15)      # a slider moves faster than a photo is made
        self._soon.timeout.connect(self._draw)
        self._loaded.connect(self._ready)
        self._written.connect(self._kept)
        self.saved.connect(photos.edited)

    @Slot(str)
    def open(self, path):
        self._path, self._photo, self._busy, self._framing = path, None, True, True
        self._again = edit.original(path) is not None
        self._edit = edit.earlier(path) if self._again else edit.clean({})
        self._begin = edit.clean(self._edit)
        self.changed.emit()

        def work():
            try:
                self._loaded.emit((path, edit.open_photo(edit.original(path) or path, LARGEST)[0]))
            except Exception:                      # Pillow and Qt have many kinds of errors for broken files
                self._loaded.emit((path, None))
        threading.Thread(target=work, daemon=True).start()

    def _ready(self, result):
        path, photo = result
        if path != self._path:
            return
        self._busy, self._photo = False, photo
        if photo is None:
            self.failed.emit(_("This photo cannot be edited."))
        else:
            self._draw()
        self.changed.emit()
        self.opened.emit(photo is not None)

    def _draw(self):
        if self._photo is None:
            return
        im = edit.lit(edit.shaped(self._photo, self._edit, crop=not self._framing), self._edit).convert("RGBA")
        self.preview.picture = QImage(im.tobytes(), im.width, im.height, im.width * 4, QImage.Format.Format_RGBA8888).copy()
        self._size = im.size
        self._number += 1
        self.changed.emit()

    def _change(self, new):
        self._edit = edit.clean(new)
        self._soon.start() if not self._soon.isActive() else None
        self.changed.emit()

    @Slot(str, float)
    def set(self, key, value):
        if key in edit.LIGHT or key == "angle":
            # The middle is easy to find again
            near = 0.3 if key == "angle" else 0.03
            self._change({**self._edit, key: 0.0 if abs(value) < near else value})

    @Slot(float, float, float, float)
    def crop(self, x, y, w, h):
        """Only the frame moves: the picture stays as it is."""
        self._edit = edit.clean({**self._edit, "crop": [x, y, w, h]})
        self.changed.emit()

    @Slot()
    def turn(self):
        self._change(edit.turned(self._edit))

    @Slot()
    def mirror(self):
        self._change(edit.mirrored(self._edit))

    @Slot()
    def reset(self):
        self._change({})

    @Slot(bool)
    def frame(self, on):
        if on != self._framing:
            self._framing = on
            self._draw()

    @Slot()
    def save(self):
        self._write(lambda path, now, taken: edit.save(path, now, taken))

    @Slot()
    def restore(self):
        self._write(lambda path, _now, _taken: edit.restore(path))

    def _write(self, what):
        if self._busy or not self._path:
            return
        self._busy = True
        self.changed.emit()
        path, now, taken = self._path, edit.clean(self._edit), self._photos.taken(self._path)

        def work():
            try:
                self._written.emit((path, str(what(path, now, taken))))
            except Exception as e:
                print(e, file=sys.stderr)
                self._written.emit((path, None))
        self._thread = threading.Thread(target=work)        # not a daemon: closing the window waits for it
        self._thread.start()

    def _kept(self, result):
        path, new = result
        self._busy = False
        if new is None:
            self.failed.emit(_("The photo could not be saved. Is the drive full, or can it only be read?"))
        else:
            self._photo, self._path = None, ""
            self.saved.emit(path, new)
        self.changed.emit()

    source = Property(str, lambda self: f"image://edit/{self._number}" if self._photo is not None else "", notify=changed)
    width = Property(int, lambda self: self._size[0], notify=changed)
    height = Property(int, lambda self: self._size[1], notify=changed)
    values = Property("QVariantMap", lambda self: self._edit, notify=changed)
    busy = Property(bool, lambda self: self._busy, notify=changed)
    different = Property(bool, lambda self: self._edit != self._begin, notify=changed)
    before = Property(bool, lambda self: self._again, notify=changed)
    steepest = Property(float, lambda self: edit.STEEPEST, constant=True)


class Bring(QObject):
    """Copying from a stick, card, camera or phone (bring.py)."""
    changed = Signal()
    done = Signal()
    said = Signal(str)
    failed = Signal(str)

    def __init__(self, photos):
        super().__init__()
        self._photos, self._run = photos, None
        self._state, self._where, self._new, self._known, self._bytes, self._copied = "", "", 0, 0, 0, 0
        self._sources, self._volumes = [], {}
        self._monitor = Gio.VolumeMonitor.get()
        for what in ("mount-added", "mount-removed", "volume-added", "volume-removed"):
            self._monitor.connect(what, lambda *_: self.look())
        self.look()

    def _found(self):
        """[(address, name, is a camera or phone, what has to be mounted first)]"""
        out = []
        for mount in self._monitor.get_mounts():
            root = mount.get_root()
            if mount.is_shadowed():
                continue
            if root.get_uri_scheme() in CAMERAS:
                out.append((root.get_uri(), mount.get_name(), True, None))
            elif (root.get_path() or "").startswith(("/media/", "/run/media/")):
                out.append((root.get_uri(), mount.get_name(), False, None))
        for volume in self._monitor.get_volumes():
            root = volume.get_activation_root()
            if not volume.get_mount() and root and root.get_uri_scheme() in CAMERAS:
                out.append((root.get_uri(), volume.get_name(), True, volume))
        return out

    @Slot()
    def look(self):
        found = self._found()
        self._volumes = {uri: volume for uri, _n, _c, volume in found if volume}
        self._sources = [{"uri": uri, "name": name, "camera": camera} for uri, name, camera, _v in found]
        if self._where and self._where not in [s["uri"] for s in self._sources] and self._state != "copying":
            self.stop()
        self.changed.emit()

    @Slot(str)
    def choose(self, uri):
        """Looks what is new there."""
        self.stop()
        self._where, self._state = uri, "looking"
        self.changed.emit()
        volume = self._volumes.get(uri)
        if not volume:
            self._start()
            return

        def mounted(volume, result):
            try:
                volume.mount_finish(result)
            except GLib.Error as e:
                if not e.matches(Gio.io_error_quark(), Gio.IOErrorEnum.ALREADY_MOUNTED):
                    self.stop()
                    self.failed.emit(_("The Pi cannot get in. Unlock the phone, allow access on its screen and try again."))
                    return
            if self._where == uri and self._state == "looking":
                self._start()
        volume.mount(Gio.MountMountFlags.NONE, None, None, mounted)

    def _start(self):
        self._run = QProcess(self)
        self._run.setStandardErrorFile(QProcess.nullDevice())
        self._run.readyReadStandardOutput.connect(self._read)
        run = self._run
        run.finished.connect(lambda *_: self._ended(run))
        folders = [f for f, _w in self._photos._library.wanted()]
        self._run.start(sys.executable, ["-B", str(HERE / "bring.py"), self._where, str(PICTURES), json.dumps(folders)])

    def _read(self):
        while self._run and self._run.canReadLine():
            try:
                told = json.loads(bytes(self._run.readLine().data()))
            except ValueError:
                continue
            if "new" in told:
                self._new, self._known, self._bytes = told["new"], told["known"], told["bytes"]
                self._state = "ready"
            elif "copied" in told:
                self._copied = told["copied"]
            elif "done" in told:
                if told["failed"]:
                    self.failed.emit(_("Copied: %1. Not copied: %2. Try again to get the rest.").replace("%1", str(told["done"])).replace("%2", str(told["failed"])))
                else:
                    self.said.emit(_("The photos are in the library."))
                self._finish(told["done"] > 0)
                return
            elif "error" in told:
                self.failed.emit(_("There is not enough room on this Pi for these photos.") if told["error"] == "full"
                                 else _("This device cannot be read any more."))
                self._finish(False)
                return
        self.changed.emit()

    def _ended(self, run):
        self._read()                    # what it said last
        if self._run is run:
            was = self._state
            self._finish(False)
            if was in ("looking", "copying"):
                self.failed.emit(_("This device cannot be read any more."))

    def _finish(self, copied):
        self._drop()
        self._state, self._where, self._copied = "", "", 0
        self.changed.emit()
        if copied:
            self._photos.refresh()
            self.done.emit()

    def _drop(self):
        run, self._run = self._run, None
        if run:
            run.finished.disconnect()
            run.closeWriteChannel()
            run.terminate()
            if not run.waitForFinished(3000):
                run.kill()
                run.waitForFinished(1000)
            run.deleteLater()

    @Slot()
    def go(self):
        if self._state == "ready" and self._new:
            self._state = "copying"
            self._run.write(b"go\n")
            self.changed.emit()

    @Slot()
    def stop(self):
        copied = self._copied > 0
        self._finish(False)
        if copied:                      # what is there already stays
            self._photos.refresh()

    sources = Property("QVariantList", lambda self: self._sources, notify=changed)
    state = Property(str, lambda self: self._state, notify=changed)
    where = Property(str, lambda self: self._where, notify=changed)
    new = Property(int, lambda self: self._new, notify=changed)
    known = Property(int, lambda self: self._known, notify=changed)
    size = Property(str, lambda self: QLocale.system().formattedDataSize(self._bytes, 1, QLocale.DataSizeFormat.DataSizeTraditionalFormat), notify=changed)
    copied = Property(int, lambda self: self._copied, notify=changed)


def main(run=run_app):
    app = make_app("Photos", "lychee-photos", HERE / "photos.svg")
    QImageReader.setAllocationLimit(1024)           # MB; a panorama is larger than Qt expects
    photos = Photos()
    first = photos.open(sys.argv[1:])
    editor, bring = Editor(photos), Bring(photos)
    engine = load_window(app, HERE / "qml" / "Main.qml",
                         {"theme": Theme(), "photos": photos, "editor": editor, "bring": bring, "firstPhoto": first})
    if engine:
        engine.addImageProvider("edit", editor.preview)
    code = run(app, engine)
    bring._drop()
    photos.stop()
    return code


if __name__ == "__main__":
    sys.exit(main())

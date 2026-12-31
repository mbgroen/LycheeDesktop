"""Copies photos and videos of a USB stick, memory card, camera or phone to Pictures. A program of its own:
a phone can be slow, and can be unplugged halfway.

    bring.py <where: a file:// or gphoto2:// address> <Pictures> '["/home/…/Pictures", …]'

It looks first and prints {"new": 12, "known": 3, "bytes": 123}. After a line "go" it copies, printing
{"copied": 1}, and at the end {"done": 12, "failed": 0}. What is in the folders of the library already is
left out: the same size and the same beginning. Nothing on the camera or stick is changed.
"""
import hashlib
import json
import os
import signal
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gi.repository import Gio, GLib   # noqa: E402

import reading   # noqa: E402
from edit import KEPT, free_name   # noqa: E402

BEGIN = 65536
ABOUT = "standard::name,standard::type,standard::size,standard::is-hidden,standard::is-symlink,time::modified"
SPARE = 200_000_000         # bytes that stay free


def tell(**what):
    print(json.dumps(what), flush=True)


def files(folder):
    """Every photo and video under a folder: (file, name, size, time). What cannot be read is skipped."""
    try:
        inside = list(folder.enumerate_children(ABOUT, Gio.FileQueryInfoFlags.NOFOLLOW_SYMLINKS))
    except GLib.Error:
        return
    for about in sorted(inside, key=lambda a: a.get_name()):
        name = about.get_name()
        if name.startswith(".") or about.get_is_hidden() or about.get_is_symlink():
            continue
        child = folder.get_child(name)
        if about.get_file_type() == Gio.FileType.DIRECTORY:
            yield from files(child)
        elif reading.is_ours(name) and about.get_size() > 0:
            yield child, name, about.get_size(), about.get_attribute_uint64("time::modified")


def begin_of(file):
    """A mark of the first part of a file: the date and camera are in it."""
    try:
        stream = file.read()
        data = stream.read_bytes(BEGIN).get_data()
        while len(data) < BEGIN:
            more = stream.read_bytes(BEGIN - len(data)).get_data()
            if not more:
                break
            data += more
        stream.close()
    except GLib.Error:
        return None
    return hashlib.sha1(data).digest()


class Known:
    """What is in the library, the kept originals too: an edited photo is not brought again."""

    def __init__(self, folders):
        self.sizes, self.marks = {}, {}
        for folder in folders:
            for where, inside, names in os.walk(folder):
                inside[:] = [d for d in inside if not d.startswith(".") or d == KEPT]
                for name in names:
                    if reading.is_ours(name):
                        path = os.path.join(where, name)
                        try:
                            self.sizes.setdefault(os.stat(path).st_size, set()).add(path)
                        except OSError:
                            continue

    def has(self, file, size):
        """Is it there? If not, it is from now on: the same photo twice on a card comes once."""
        there = self.sizes.get(size)
        if there is None:
            self.sizes[size] = {file}
            return False
        mark = begin_of(file)
        for other in there:
            if other not in self.marks:
                self.marks[other] = begin_of(Gio.File.new_for_path(other) if isinstance(other, str) else other)
            if mark is not None and self.marks[other] == mark:
                return True
        there.add(file)
        return False


def copy(file, name, when, pictures):
    """Into Pictures/2025/2025-07, by the date it was taken."""
    pictures.mkdir(parents=True, exist_ok=True)
    part = pictures / f".{os.getpid()}.part{Path(name).suffix}"
    try:
        file.copy(Gio.File.new_for_path(str(part)), Gio.FileCopyFlags.OVERWRITE | Gio.FileCopyFlags.TARGET_DEFAULT_PERMS, None, None)
        if when:
            os.utime(part, (when, when))
        taken = reading.date_in_name(name) if reading.date_in_name(name) and reading.kind(name) == "video" else reading.info(part)[0]
        folder = pictures / taken[:4] / taken[:7]
        folder.mkdir(parents=True, exist_ok=True)
        part.rename(free_name(folder / name))
    finally:
        part.unlink(missing_ok=True)


def main(where, pictures, folders):
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))       # so a half copy is taken away
    root = Gio.File.new_for_uri(where)
    try:
        root.query_info("standard::type", Gio.FileQueryInfoFlags.NONE)
    except GLib.Error:
        tell(error="away")
        return
    known = Known(folders)
    new, old = [], 0
    for file, name, size, when in files(root):
        if known.has(file, size):
            old += 1
        else:
            new.append((file, name, size, when))
    total = sum(n[2] for n in new)
    tell(new=len(new), known=old, bytes=total)
    if sys.stdin.readline().strip() != "go":
        return
    home = pictures if pictures.exists() else pictures.parent
    room = os.statvfs(home)
    if room.f_bavail * room.f_frsize < total + SPARE:
        tell(error="full")
        return
    done = failed = 0
    for file, name, _size, when in new:
        try:
            copy(file, name, when, pictures)
            done += 1
        except (GLib.Error, OSError):
            failed += 1
            if not root.query_exists(None):
                failed = len(new) - done                       # taken out
                break
        tell(copied=done + failed)
    tell(done=done, failed=failed)


if __name__ == "__main__":
    os.nice(5)
    main(sys.argv[1], Path(sys.argv[2]), json.loads(sys.argv[3]))

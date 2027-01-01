"""Putting files in the Wastebasket and back again, so that deleting in Photos can be undone.

Gio does the deleting, but does not say where the file went. So it is looked up: the entry that appears in one of
the wastebaskets the file can go to (freedesktop.org Trash specification), of which the note names the file.
Nothing here ever deletes a file for good.
"""
import os
from pathlib import Path
from urllib.parse import unquote

from gi.repository import Gio, GLib


def bins(path):
    """[(wastebasket, the folder its notes count from)] that a file can go to: the one of the home folder, and those at
    the top of the drive it is on."""
    top = Path(os.path.realpath(path)).parent
    device = top.stat().st_dev
    while top != top.parent and top.parent.stat().st_dev == device:
        top = top.parent
    return [(Path(GLib.get_user_data_dir()) / "Trash", None), (top / ".Trash" / str(os.getuid()), top), (top / f".Trash-{os.getuid()}", top)]


def notes(folder):
    try:
        return set(os.listdir(folder / "info"))
    except OSError:
        return set()


def real(path):
    return os.path.join(os.path.realpath(os.path.dirname(path)), os.path.basename(path))


def put(path):
    """Puts a file or folder in the Wastebasket. Returns (its place there, its note), or None when that cannot be found
    (then it can only be put back from the Wastebasket). Raises GLib.Error when it did not go there."""
    try:
        before = [(folder, base, notes(folder)) for folder, base in bins(path)]
    except OSError:
        before = []
    Gio.File.new_for_path(path).trash(None)
    for folder, base, had in before:
        for name in notes(folder) - had:
            note = folder / "info" / name
            try:
                lines = note.read_text(errors="surrogateescape").splitlines()
            except OSError:
                continue
            was = next((unquote(line[5:], errors="surrogateescape") for line in lines if line.startswith("Path=")), "")
            if was and real(os.path.join(base or "/", was)) == real(path):
                return folder / "files" / name.removesuffix(".trashinfo"), note
    return None


def back(entry, target):
    """Out of the Wastebasket to target, which must be free. Returns whether it is there now."""
    there, note = entry
    if os.path.lexists(target):
        return False
    try:
        os.makedirs(os.path.dirname(target), exist_ok=True)
        os.rename(there, target)
    except OSError:
        return False
    note.unlink(missing_ok=True)
    return True

"""Looks for the photos and videos in the folders of the library. A program of its own, so the window
stays fluid. It reads only the files that are new or changed since the last time.

    scan.py <index file> <folder for small pictures> '[["/home/…/Pictures", "all"], ["/home/…/Videos", "video"]]'

It prints "part" when there is something to show already (the first time), and "done".
"""
import json
import os
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import reading   # noqa: E402

UNUSED = 90 * 86400        # seconds a small picture of a photo that is not there is kept (a drive that is away)


def load(index):
    try:
        found = json.loads(index.read_text())
        return found if isinstance(found.get("photos"), dict) else {"photos": {}, "folders": []}
    except (OSError, ValueError, AttributeError):
        return {"photos": {}, "folders": []}


def save(index, photos, folders):
    index.parent.mkdir(parents=True, exist_ok=True)
    part = index.with_suffix(".part")
    part.write_text(json.dumps({"photos": photos, "folders": folders}))
    part.replace(index)


def walk(folder, wanted):
    """The files of a folder and everything in it, without hidden folders (the originals are in one)."""
    for where, inside, names in os.walk(folder):
        inside[:] = sorted(d for d in inside if not d.startswith("."))
        yield where, [n for n in names if reading.is_ours(n) and wanted in ("all", reading.kind(n))]


def scan(index, folders, say=print):
    known = load(index)["photos"]
    photos, seen, last = {}, [], time.monotonic()
    for folder, wanted in folders:
        for where, names in walk(folder, wanted):
            seen.append(where)
            for name in names:
                path = os.path.join(where, name)
                try:
                    state = os.stat(path)
                    old = known.get(path)
                    if old and old[0] == state.st_mtime and old[1] == state.st_size:
                        photos[path] = old
                    elif state.st_size:
                        photos[path] = [state.st_mtime, state.st_size, *reading.info(path)]
                except (OSError, UnicodeError):
                    continue
                if not known and time.monotonic() - last > 2:     # the first time: show what there is
                    save(index, photos, seen)
                    say("part", flush=True)
                    last = time.monotonic()
    save(index, photos, seen)
    say("done", flush=True)


def tidy(small):
    """Small pictures that were not used for a long time."""
    before = time.time() - UNUSED
    for path in small.glob("*/*.jpg"):
        try:
            if max(path.stat().st_atime, path.stat().st_mtime) < before:
                path.unlink()
        except OSError:
            continue


if __name__ == "__main__":
    os.nice(5)
    scan(Path(sys.argv[1]), json.loads(sys.argv[3]))
    tidy(Path(sys.argv[2]))

"""What a photo or video file says about itself: when it was taken, its size, its length.
Used by the window and by the programs beside it (scan.py, thumbs.py, bring.py)."""

import re
import struct
from datetime import datetime, timedelta, timezone
from pathlib import Path

from PIL import Image, ImageOps

PHOTOS = {".jpg", ".jpeg", ".png", ".gif", ".webp", ".bmp", ".tif", ".tiff", ".heic", ".heif", ".avif"}
VIDEOS = {".mp4", ".mov", ".m4v", ".mkv", ".webm", ".avi", ".mpg", ".mpeg", ".3gp"}
ORIENTATION, MADE, MODEL, TAKEN, TAKEN_ALSO = 0x0112, 0x010F, 0x0110, 0x9003, 0x0132
EXIF = 0x8769
Image.MAX_IMAGE_PIXELS = 400_000_000       # a panorama is not an attack

# "IMG_20250712_140322", "Photo 2025-07-12 14.03.22", "2025-07-12"
IN_NAME = re.compile(r"(?<!\d)((?:19|20)\d\d)([-_.]?)(\d\d)\2(\d\d)(?:[ _T-]+(\d\d)[-_.:]?(\d\d)[-_.:]?(\d\d))?(?!\d)")


def kind(path):
    ending = Path(path).suffix.lower()
    return "photo" if ending in PHOTOS else "video" if ending in VIDEOS else ""


def is_ours(name):
    """A photo or video that is no hidden or half-copied file."""
    return not name.startswith(".") and kind(name) != ""


def stamp(text):
    """"2025:07:12 14:03:22" of a camera as "2025-07-12T14:03:22"; "" when it is no date."""
    try:
        when = datetime.strptime(str(text).strip("\0 ")[:19], "%Y:%m:%d %H:%M:%S")
    except ValueError:
        return ""
    return when.isoformat() if when.year > 1900 else ""


def date_in_name(name):
    m = IN_NAME.search(name)
    if not m:
        return ""
    year, _sep, month, day, *time = m.groups()
    try:
        return datetime(int(year), int(month), int(day), *(int(t or 0) for t in time)).isoformat()
    except ValueError:
        return ""


def heif_exif(path):
    """The camera's notes in a HEIC photo: they lie somewhere in it as in a JPEG."""
    with open(path, "rb") as f:
        head = f.read(2_000_000)
    for order in (b"Exif\0\0II*\0", b"Exif\0\0MM\0*"):
        at = head.find(order)
        if at >= 0:
            notes = Image.Exif()
            try:
                notes.load(head[at:at + 65_000])
                dict(notes), notes.get_ifd(EXIF)
            except Exception:       # broken notes raise many kinds of errors
                return Image.Exif()
            return notes
    return Image.Exif()


def boxes(f, start, end):
    """The parts of an MP4 or MOV file between two places: (name, where its content begins, its end)."""
    while start + 8 <= end:
        f.seek(start)
        size, name = struct.unpack(">I4s", f.read(8))
        begin = start + 8
        if size == 1:
            size, begin = struct.unpack(">Q", f.read(8))[0], start + 16
        elif size == 0:
            size = end - start
        if size < 8:
            return
        yield name, begin, min(start + size, end)
        start += size


def film(path):
    """When a video was recorded and how many seconds it takes, from its own notes."""
    try:
        with open(path, "rb") as f:
            for name, begin, end in boxes(f, 0, path.stat().st_size):
                if name != b"moov":
                    continue
                for inner, at, _end in boxes(f, begin, end):
                    if inner != b"mvhd":
                        continue
                    f.seek(at)
                    data = f.read(32)
                    if data[0] == 1:
                        made, _changed, scale, length = struct.unpack(">QQIQ", data[4:32])
                    else:
                        made, _changed, scale, length = struct.unpack(">IIII", data[4:20])
                    when = datetime(1904, 1, 1, tzinfo=timezone.utc) + timedelta(seconds=made)
                    taken = when.astimezone().replace(tzinfo=None).isoformat() if when.year > 1980 else ""
                    return taken, round(length / scale, 1) if scale else 0
    except (OSError, struct.error, OverflowError, ValueError):
        pass
    return "", 0


def notes_of(path):
    """(width, height, the camera's notes) of a photo; the size as you see it, upright."""
    if path.suffix.lower() in (".heic", ".heif", ".avif"):
        from PySide6.QtGui import QImageReader
        size = QImageReader(str(path)).size()
        return max(0, size.width()), max(0, size.height()), heif_exif(path)
    try:
        with Image.open(path) as im:
            notes = im.getexif()
            w, h = im.size
            return (h, w, notes) if notes.get(ORIENTATION, 1) in (5, 6, 7, 8) else (w, h, notes)
    except Exception:               # Pillow raises many kinds of errors for broken files
        return 0, 0, Image.Exif()


def info(path):
    """[taken, width, height, seconds] of a file."""
    path = Path(path)
    if kind(path) == "video":
        taken, length = film(path)
        return [date_in_name(path.name) or taken or changed(path), 0, 0, length]
    w, h, notes = notes_of(path)
    try:
        taken = stamp(notes.get_ifd(EXIF).get(TAKEN, "")) or stamp(notes.get(TAKEN_ALSO, ""))
    except Exception:
        taken = ""
    return [taken or date_in_name(path.name) or changed(path), w, h, 0]


def changed(path):
    return datetime.fromtimestamp(int(path.stat().st_mtime)).isoformat()


def camera(path):
    """The camera a photo was taken with, "" when it does not say."""
    path = Path(path)
    if kind(path) != "photo":
        return ""
    notes = notes_of(path)[2]
    made, model = (str(notes.get(tag, "")).strip("\0 ") for tag in (MADE, MODEL))
    return model if model.lower().startswith(made.lower().split(" ")[0]) else f"{made} {model}".strip()


def upright(im):
    return ImageOps.exif_transpose(im)

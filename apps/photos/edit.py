"""Editing a photo: turning, mirroring, straightening, cropping and its light.

The original is always kept, in the hidden folder .originals beside the photo:

    Pictures/Beach.jpg                          the photo as you made it
    Pictures/.originals/Beach.jpg/Beach.jpg     as it came from the camera
    Pictures/.originals/Beach.jpg/edit.json     what was changed

So it goes along when the folder is moved, editing again starts from the original (nothing gets worse
by it), and it can always go back. A photo that programs can hardly read (HEIC) becomes a JPEG.
"""
import json
import math
import os
from pathlib import Path

from PIL import Image

import reading

KEPT = ".originals"
PLAIN = {"turn": 0, "flip": False, "angle": 0.0, "crop": [0.0, 0.0, 1.0, 1.0],
         "light": 0.0, "contrast": 0.0, "colour": 0.0, "warmth": 0.0}
LIGHT = ("light", "contrast", "colour", "warmth")
STEEPEST = 15.0             # degrees of straightening
EDITABLE = reading.PHOTOS - {".gif"}        # a GIF can move
SAME = {".jpg": "JPEG", ".jpeg": "JPEG", ".png": "PNG"}
TURNS = {1: Image.Transpose.ROTATE_270, 2: Image.Transpose.ROTATE_180, 3: Image.Transpose.ROTATE_90}   # Pillow counts the other way


def clean(edit):
    """Only values that make sense, whatever is in the file."""
    out = dict(PLAIN, crop=list(PLAIN["crop"]))
    if not isinstance(edit, dict):
        return out
    try:
        out["turn"] = int(edit.get("turn", 0)) % 4
        out["flip"] = edit.get("flip") is True
        out["angle"] = max(-STEEPEST, min(STEEPEST, float(edit.get("angle", 0))))
        x, y, w, h = (max(0.0, min(1.0, float(n))) for n in edit.get("crop", PLAIN["crop"]))
        w, h = max(0.02, w), max(0.02, h)
        out["crop"] = [min(x, 1 - w), min(y, 1 - h), w, h]
        for key in LIGHT:
            out[key] = max(-1.0, min(1.0, float(edit.get(key, 0))))
    except (TypeError, ValueError):
        return dict(PLAIN, crop=list(PLAIN["crop"]))
    return out


def turned(edit):
    """A quarter to the right of what you see, with the frame."""
    x, y, w, h = edit["crop"]
    return {**edit, "turn": (edit["turn"] + 1) % 4, "crop": [1 - y - h, x, h, w]}


def mirrored(edit):
    """What you see, mirrored: turning comes after mirroring, so it goes the other way round."""
    x, y, w, h = edit["crop"]
    return {**edit, "flip": not edit["flip"], "turn": -edit["turn"] % 4, "angle": -edit["angle"], "crop": [1 - x - w, y, w, h]}


# ---- the picture ----------------------------------------------------------------

def open_photo(path, largest=0):
    """(the photo upright, its camera notes, its colour profile). largest: read it smaller, for the window."""
    path = Path(path)
    if path.suffix.lower() in (".heic", ".heif", ".avif"):
        from PySide6.QtGui import QImage, QImageReader
        reader = QImageReader(str(path))
        reader.setAutoTransform(True)
        picture = reader.read()
        if picture.isNull():
            raise OSError(reader.errorString())
        profile = bytes(picture.colorSpace().iccProfile().data()) or None
        picture = picture.convertToFormat(QImage.Format.Format_RGB888)
        im = Image.frombytes("RGB", (picture.width(), picture.height()), bytes(picture.constBits()), "raw", "RGB", picture.bytesPerLine())
        notes = reading.heif_exif(path)
    else:
        with Image.open(path) as im:
            notes, profile = im.getexif(), im.info.get("icc_profile")
            if largest:
                im.draft("RGB", (largest, largest))
            if im.mode not in ("RGB", "RGBA"):
                profile = None                       # it is about the colours it had
                clear = im.mode in ("LA", "PA") or "transparency" in im.info
                if im.mode.startswith("I"):          # 16 bits of grey
                    im = im.convert("I").point(lambda v: v / 256).convert("L")
                im = im.convert("RGBA" if clear else "RGB")
            im.load()
            im = reading.upright(im)
    if largest and max(im.size) > largest:
        im.thumbnail((largest, largest), Image.Resampling.LANCZOS, reducing_gap=2.0)
    return im, notes, profile


def shaped(im, edit, crop=True):
    """Mirrored, turned, straightened and (crop) cut out."""
    if edit["flip"]:
        im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    if edit["turn"]:
        im = im.transpose(TURNS[edit["turn"]])
    if edit["angle"]:
        # Turned a little and made so much larger that no empty corners show
        w, h = im.size
        a = math.radians(edit["angle"])
        larger = math.cos(abs(a)) + max(w / h, h / w) * math.sin(abs(a))
        c, s = math.cos(a) / larger, math.sin(a) / larger
        im = im.transform((w, h), Image.Transform.AFFINE,
                          (c, s, w / 2 - c * w / 2 - s * h / 2, -s, c, h / 2 + s * w / 2 - c * h / 2), Image.Resampling.BICUBIC)
    if crop and edit["crop"] != PLAIN["crop"]:
        w, h = im.size
        x, y, cw, ch = edit["crop"]
        left, top = round(x * w), round(y * h)
        im = im.crop((left, top, max(left + 1, min(w, round((x + cw) * w))), max(top + 1, min(h, round((y + ch) * h)))))
    return im


def curve(light, contrast, gain):
    """What becomes of each of the 256 values of a colour."""
    out = []
    for i in range(256):
        v = min(1.0, i / 255 * gain) ** (2 ** -light)
        if contrast > 0:                             # steeper in the middle, still soft at the ends
            s = v * v * (3 - 2 * v)
            v += (s - v) * contrast * 1.4
        elif contrast < 0:
            v += (0.5 - v) * -contrast * 0.6
        out.append(max(0, min(255, round(v * 255))))
    return out


def lit(im, edit):
    """Its light and colours."""
    if not any(edit[key] for key in LIGHT):
        return im
    clear = im.getchannel("A") if im.mode == "RGBA" else None
    rgb = im.convert("RGB")
    warm = edit["warmth"] * 0.22
    if edit["light"] or edit["contrast"] or warm:
        rgb = rgb.point([v for gain in (1 + warm, 1 + warm * 0.15, 1 - warm) for v in curve(edit["light"], edit["contrast"], gain)])
    if edit["colour"]:
        k = 1 + edit["colour"]
        r, g, b = 0.299 * (1 - k), 0.587 * (1 - k), 0.114 * (1 - k)
        rgb = rgb.convert("RGB", (r + k, g, b, 0, r, g + k, b, 0, r, g, b + k, 0))
    if clear is not None:
        rgb.putalpha(clear)
    return rgb


# ---- keeping it -------------------------------------------------------------------

def folder_of(path):
    path = Path(path)
    return path.parent / KEPT / path.name


def original(path):
    """The kept original of a photo, or None."""
    try:
        return next((p for p in sorted(folder_of(path).iterdir()) if reading.kind(p) == "photo" and not p.name.startswith(".")), None)
    except OSError:
        return None


def earlier(path):
    """What was changed on this photo before."""
    try:
        return clean(json.loads((folder_of(path) / "edit.json").read_text()))
    except (OSError, ValueError):
        return clean({})


def free_name(path):
    """The same name, with a number when it is taken."""
    path, n = Path(path), 2
    out = path
    while out.exists():
        out = path.with_name(f"{path.stem} {n}{path.suffix}")
        n += 1
    return out


def save(path, edit, taken=""):
    """Writes the edited photo in the place of the old one and keeps the original. Returns its path,
    which differs when it became a JPEG. taken: its date in the library, for a photo that has none."""
    path, edit = Path(path), clean(edit)
    if edit == clean({}):
        return restore(path) if original(path) else path
    source = original(path)
    im, notes, profile = open_photo(source or path)
    im = lit(shaped(im, edit), edit)
    kind = SAME.get(path.suffix.lower())
    target = path if kind else free_name(path.with_suffix(".jpg"))
    kind = kind or "JPEG"
    if kind == "JPEG" and im.mode == "RGBA":
        flat = Image.new("RGB", im.size, "white")
        flat.paste(im, mask=im.getchannel("A"))
        im = flat
    notes[reading.ORIENTATION] = 1                   # it stands upright now
    if taken and not reading.stamp(notes.get_ifd(reading.EXIF).get(reading.TAKEN, "")):
        notes.get_ifd(reading.EXIF)[reading.TAKEN] = taken.replace("-", ":").replace("T", " ")[:19]
    part = target.with_name(f".{target.name}.part")
    kept = folder_of(target)
    try:
        options = {"quality": 93, "subsampling": 0} if kind == "JPEG" else {}
        if profile:
            options["icc_profile"] = profile
        with open(part, "wb") as f:
            try:
                im.save(f, kind, exif=notes.tobytes(), **options)
            except Exception:                        # notes that cannot be written again: without them
                f.seek(0)
                f.truncate()
                im.save(f, kind, **options)
            f.flush()
            os.fsync(f.fileno())
        kept.mkdir(parents=True, exist_ok=True)
        if not source:
            os.rename(path, kept / path.name)
        try:
            os.replace(part, target)
        except OSError:
            if not source:                           # the photo never stays away
                os.rename(kept / path.name, path)
            raise
    finally:
        part.unlink(missing_ok=True)
    (kept / "edit.json").write_text(json.dumps(edit))
    return target


def restore(path):
    """Back to the original. Returns the path it has now."""
    path = Path(path)
    source = original(path)
    if not source:
        return path
    target = path if source.name == path.name else free_name(path.with_name(source.name))
    os.replace(source, target)
    if target != path:
        path.unlink(missing_ok=True)
    kept = folder_of(path)
    (kept / "edit.json").unlink(missing_ok=True)
    for folder in (kept, kept.parent):
        try:
            folder.rmdir()
        except OSError:                              # the originals of other photos
            break
    return target

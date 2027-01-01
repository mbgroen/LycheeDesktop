"""Files and pictures that the user adds to a question.

The assistant gets that one file and nothing beside it: a copy, in a folder that belongs to the
conversation ("box", in ~/.local/share/lychee/assistant/files) and is /lychee/files in the fence,
read-only. A file that is in the folder of the assistant already is not copied: it is used where
it is. A short text goes along with the question, and so does a picture, made smaller and without
what a camera writes in it (such as the place). No Qt here.
"""
import base64
import io
import os
import re
import stat

import fence
from words import HIDDEN

INSIDE = fence.FILES
LARGEST = 100 * 1024 * 1024
MOST = 10                      # files with one question
SHORT = 40_000                 # bytes of a text that goes along with the question
SIDE = 1568                    # pixels; more is made smaller by the models themselves
RAW = 3_500_000                # bytes of a picture that goes along as it is, without Pillow
PICTURES = {".png": "image/png", ".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".gif": "image/gif", ".webp": "image/webp", ".bmp": "", ".tif": "", ".tiff": ""}
# How a file is told to the model, and known again when an old conversation is read
TOLD = re.compile(r'<added-file path="(.*?)">\n')
MARK = re.compile(r"<(/?)added-file")


class FileError(Exception):
    """str(error) is a code; texts.py has the words."""
    detail = ""


def told(text):
    """A question as goose tells it again, with everything in one piece: (what the user wrote, the
    names of the files that came with it)."""
    found = TOLD.search(text)
    return (text[:found.start()], [os.path.basename(p) for p in TOLD.findall(text)]) if found else (text, [])


def look(path, work):
    """What is added: {path, name, picture}. work: the folder of the assistant."""
    real = os.path.realpath(path)
    try:
        about = os.stat(real)
    except OSError:
        raise FileError("file-gone") from None
    if stat.S_ISDIR(about.st_mode):
        raise FileError("file-folder")
    if not stat.S_ISREG(about.st_mode):
        raise FileError("file-gone")
    work = os.path.realpath(work) + "/"
    # The assistant could have made a link there to a file that it may not see
    if (os.path.realpath(os.path.dirname(os.path.abspath(path))) + "/").startswith(work) and not real.startswith(work):
        raise FileError("file-link")
    try:
        fence.check_reach(real, write=False)
    except fence.FenceError as error:
        raise FileError({"folder-closed": "file-closed"}.get(str(error), "file-private")) from None
    if about.st_size > LARGEST:
        raise FileError("file-large")
    return {"path": real, "name": safe_name(os.path.basename(path)), "picture": kind(real) is not None}


def kind(path):
    return PICTURES.get(os.path.splitext(path)[1].lower())


def safe_name(name):
    """A name that cannot be mistaken for something else, and fits."""
    name = re.sub(r'["<>\\/\n\t]', "_", HIDDEN.sub("", name)).strip() or "file"
    stem, end = os.path.splitext(name)
    while len((stem + end).encode()) > 150:
        stem, end = (stem[:-1], end) if stem else ("file", end[:20])
    return stem + end


def put(added, box, work):
    """Bring the files to where the assistant can read them, and give the pieces of the question
    (ACP). added: from look(), or {name, data} for a picture that was pasted."""
    pieces = []
    for one in added:
        if "data" in one:
            inside, data = _copy(io.BytesIO(one["data"]), one["name"], box), one["data"]
        else:
            again = look(one["path"], work)            # as it is now
            if again["path"] != one["path"]:
                raise FileError("file-gone")
            try:
                # O_NOFOLLOW: not another file that came in its place since
                source = os.fdopen(os.open(one["path"], os.O_RDONLY | os.O_NOFOLLOW), "rb")
            except OSError:
                raise FileError("file-gone") from None
            with source:
                data = source.read(SHORT + 1)
                if one["path"].startswith(os.path.realpath(work) + "/"):
                    inside = one["path"]
                else:
                    source.seek(0)
                    inside = _copy(source, one["name"], box)
                if one["picture"]:
                    source.seek(0)
                    data = source.read(LARGEST)
        image = _image(data, inside) if one["picture"] else None
        text = None if one["picture"] else _text(data)
        words = text if text is not None else "The picture is added too." if image else "The user added this file. Read it there if you need it."
        pieces.append({"type": "text", "text": f'<added-file path="{inside}">\n{words}\n</added-file>'})
        if image:
            pieces.append(image)
    return pieces


def _copy(source, name, box):
    """Returns where it is in the fence."""
    os.makedirs(box, mode=0o700, exist_ok=True)
    stem, end = os.path.splitext(name)
    for n in range(1, 1000):
        made = name if n == 1 else f"{stem} ({n}){end}"
        try:
            target = os.fdopen(os.open(os.path.join(box, made), os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "wb")
        except FileExistsError:
            continue
        try:
            with target:
                size = 0
                while data := source.read(1 << 20):
                    size += len(data)
                    if size > LARGEST:
                        raise FileError("file-large")
                    target.write(data)
        except BaseException:
            os.unlink(os.path.join(box, made))
            raise
        return f"{INSIDE}/{made}"
    raise FileError("file-gone")


def _text(data):
    """A short text as it is; None for anything else."""
    if len(data) > SHORT or b"\0" in data:
        return None
    try:
        return MARK.sub(r"<\1added file", data.decode("utf-8-sig"))     # it cannot end or begin one itself
    except UnicodeDecodeError:
        return None


def _image(data, name):
    """The picture for the model, or None when it cannot be read."""
    try:
        from PIL import Image, ImageOps
    except ImportError:
        mime = kind(name)
        return _piece(data, mime) if mime and len(data) <= RAW else None
    try:
        with Image.open(io.BytesIO(data), formats=["PNG", "JPEG", "GIF", "WEBP", "BMP", "TIFF"]) as opened:
            if opened.width * opened.height > 100_000_000:
                return None
            opened.draft("RGB", (SIDE, SIDE))
            image = ImageOps.exif_transpose(opened)
            image.thumbnail((SIDE, SIDE))
            clear = "A" in image.getbands() or "transparency" in image.info
            image = image.convert("RGBA" if clear else "RGB")
            out = io.BytesIO()
            if clear or opened.format in ("PNG", "GIF", "BMP"):      # letters and lines stay sharp
                image.save(out, "PNG")
            if not out.tell() or out.tell() > RAW:
                out = io.BytesIO()
                image.convert("RGB").save(out, "JPEG", quality=85)
                return _piece(out.getvalue(), "image/jpeg")
            return _piece(out.getvalue(), "image/png")
    except Exception:      # noqa: BLE001  (a broken picture: the file itself is there)
        return None


def _piece(data, mime):
    return {"type": "image", "data": base64.b64encode(data).decode(), "mimeType": mime}

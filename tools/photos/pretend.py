"""Pretend photos for the app Photos: drawn landscapes with dates of a camera, and a short video.

    python3 pretend.py <lychee folder> [all|viewer|editor|light|import|favourites]     fills Pictures and Videos of
                                                     this HOME (never of a real person) and starts the app there
"""
import math
import random
import sys
from pathlib import Path

code = Path(sys.argv[1]).resolve()
sys.path[:0] = [str(code / "apps/photos"), str(code / "apps/common")]
MODE = sys.argv[2] if len(sys.argv) > 2 else "all"
from PIL import Image   # noqa: E402
from PySide6.QtCore import QPointF, Qt, QTimer   # noqa: E402
from PySide6.QtGui import QColor, QImage, QLinearGradient, QPainter, QPolygonF   # noqa: E402

LOOKS = [("#7FB6E6", "#FCE3C8", "#FFD27A", "#8DB59A", "#5C8C74", "#5E93B8"), ("#3E4A7A", "#F2A07B", "#FFE0A3", "#6D5A7E", "#3F3A5C", "#59608F"),
         ("#A9D3EC", "#F4F7F2", "#FFF3C4", "#C9D8B0", "#7FA36B", "#84B9C9"), ("#F6C7A6", "#FBEBD3", "#F2784B", "#C98B6B", "#8A5A4C", "#D9A98A"),
         ("#8FA8C8", "#DDE6EE", "#FFFFFF", "#B9C7D6", "#6F8299", "#A7BBCF")]
NAMES = ["Beach", "Boat", "Hills", "Lake", "Morning", "Evening", "Holiday", "Garden", "Walk", "Island", "Harbour", "Summer"]


def scene(width, height, seed):
    """A sky with a sun, mountains, hills, water and a boat; every number another one."""
    r = random.Random(seed)
    sky, low, sun, far, near, water = (QColor(c) for c in LOOKS[seed % len(LOOKS)])
    image = QImage(width, height, QImage.Format.Format_RGB32)
    p = QPainter(image)
    p.setRenderHint(QPainter.RenderHint.Antialiasing)
    p.setPen(Qt.PenStyle.NoPen)
    line = height * r.uniform(0.5, 0.7)
    fade = QLinearGradient(QPointF(0, 0), QPointF(0, line))
    fade.setColorAt(0, sky)
    fade.setColorAt(1, low)
    p.fillRect(0, 0, width, height, fade)
    p.setBrush(sun)
    size = height * r.uniform(0.05, 0.1)
    p.drawEllipse(QPointF(width * r.uniform(0.15, 0.85), line * r.uniform(0.3, 0.75)), size, size)
    for colour, high, tops in ((far, 0.32, 3), (near, 0.16, 5)):
        p.setBrush(colour)
        shift = r.uniform(0, 6)
        p.drawPolygon(QPolygonF([QPointF(0, height)] + [QPointF(x * width / 60, line - height * high * (0.5 + 0.35 * math.sin(x * tops / 9 + shift) + 0.15 * math.sin(x * tops / 3.5 + shift * 2)))
                                                       for x in range(61)] + [QPointF(width, height)]))
    p.setBrush(water)
    p.drawRect(0, int(line), width, height)
    if seed % 3 != 1:
        x, u = width * r.uniform(0.2, 0.7), height * 0.012
        y = line + height * 0.12
        p.setBrush(QColor("#B8304F"))
        p.drawPolygon(QPolygonF([QPointF(x - 8 * u, y), QPointF(x + 9 * u, y), QPointF(x + 6 * u, y + 4 * u), QPointF(x - 5 * u, y + 4 * u)]))
        p.setBrush(QColor("white"))
        p.drawPolygon(QPolygonF([QPointF(x, y - u), QPointF(x, y - 16 * u), QPointF(x + 7 * u, y - u)]))
    p.end()
    return image


def photo(path, seed, taken="", size=(1600, 1200), turned=1, camera="Pretend Camera 1"):
    """A photo with the notes of a camera. turned: how it was held (EXIF)."""
    path.parent.mkdir(parents=True, exist_ok=True)
    picture = scene(*size, seed).convertToFormat(QImage.Format.Format_RGB888)
    im = Image.frombytes("RGB", (picture.width(), picture.height()), bytes(picture.constBits()), "raw", "RGB", picture.bytesPerLine())
    if turned == 6:
        im = im.transpose(Image.Transpose.ROTATE_90)
    notes = Image.Exif()
    notes[0x0112] = turned
    if camera:
        notes[0x010F], notes[0x0110] = camera.split()[0], camera
    if taken:
        notes.get_ifd(0x8769)[0x9003] = taken
    im.save(path, quality=88, **({"exif": notes} if path.suffix != ".png" else {}))
    return path


def film(path, seconds=4, still=None):
    """Test bars, or a drawn landscape (its number)."""
    path.parent.mkdir(parents=True, exist_ok=True)
    import gi
    gi.require_version("Gst", "1.0")
    from gi.repository import Gst
    Gst.init(None)
    source = "videotestsrc pattern=smpte75"
    if still is not None:
        drawn = path.with_suffix(".png")
        scene(640, 360, still).save(str(drawn))
        source = f"filesrc location=\"{drawn}\" ! pngdec ! videoconvert ! imagefreeze"
    line = Gst.parse_launch(f"{source} ! identity eos-after={seconds * 15 + 1} ! video/x-raw,format=I420,width=640,height=360,framerate=15/1 ! "
                            f"x264enc speed-preset=ultrafast ! mp4mux ! filesink name=end")
    line.get_by_name("end").set_property("location", str(path))
    line.set_state(Gst.State.PLAYING)
    said = line.get_bus().timed_pop_filtered(30 * Gst.SECOND, Gst.MessageType.EOS | Gst.MessageType.ERROR)
    line.set_state(Gst.State.NULL)
    if still is not None:
        drawn.unlink()
    return bool(said) and said.type == Gst.MessageType.EOS


def fill(pictures, videos, count=30):
    """Photos of a year, newest in December 2026."""
    for n in range(count):
        month, day = 12 - n // 8, 27 - (n % 8) * 3
        name = NAMES[n % len(NAMES)] + (f" {n // len(NAMES) + 1}" if n >= len(NAMES) else "")
        tall = n % 5 == 3
        photo(pictures / ("Holiday" if month == 11 else "") / f"{name}.jpg", n, f"2026:{month:02d}:{day:02d} {9 + n % 9:02d}:{n * 7 % 60:02d}:00",
              (1200, 1600) if tall else (1600, 1200))
    film(videos / "Video 2026-12-20 15.10.00.mp4", still=14)


MARK = ".pretend"     # we filled this folder ourselves, for an earlier picture


def real_home():
    """Never between the photos of a real person."""
    pictures = Path.home() / "Pictures"
    return "/tmp/" not in str(Path.home()) or (any(pictures.glob("*")) and not (pictures / MARK).exists())


if __name__ == "__main__":
    sys.argv = [str(code / "apps/photos/photos.py")]
    if real_home():
        sys.exit("only with a HOME of its own, in /tmp")
    import json
    from library import CHOICES, PICTURES, VIDEOS   # noqa: E402
    if not (PICTURES / MARK).exists():
        fill(PICTURES, VIDEOS)
        (PICTURES / MARK).touch()
    CHOICES.parent.mkdir(parents=True, exist_ok=True)
    CHOICES.write_text(json.dumps({"folders": [], "favourites": [str(PICTURES / f"{n}.jpg") for n in ("Boat", "Hills", "Evening")],
                                   "albums": [{"id": "1", "name": "Birthday", "photos": []}, {"id": "2", "name": "Holiday 2026", "photos": [str(p) for p in sorted((PICTURES / "Holiday").glob("*.jpg"))]}]}))
    import photos   # noqa: E402

    def run(app, engine):
        win, context = engine.rootObjects()[0], engine._context

        def find(name):
            todo = [win.contentItem()]
            while todo:
                i = todo.pop()
                if i.objectName() == name:
                    return i
                todo += i.childItems()

        def go():
            if MODE == "favourites":
                win.choose("favourites")
            elif MODE == "import":
                bring = context["bring"]
                bring._sources = [{"uri": "file:///pretend", "name": "Memory card", "camera": False}, {"uri": "mtp://phone", "name": "Phone", "camera": True}]
                bring._where, bring._state, bring._new, bring._known, bring._bytes = "file:///pretend", "ready", 48, 12, 214_000_000
                win.choose("import")
                bring.look = lambda: None
                bring.changed.emit()
            elif MODE in ("viewer", "editor", "light"):
                at = context["photos"].indexOf(str(PICTURES / "Hills.jpg"))
                win.look(at)
                if MODE == "viewer":
                    find("viewer").setProperty("details", True)
                else:
                    win.edit(str(PICTURES / "Hills.jpg"))
                    QTimer.singleShot(1200, lambda: (context["editor"].set("angle", -2.0), context["editor"].crop(0.12, 0.1, 0.78, 0.78)))
                    if MODE == "light":
                        QTimer.singleShot(1500, lambda: (find("editor").setProperty("part", "light"), context["editor"].frame(False),
                                                         context["editor"].set("light", 0.15), context["editor"].set("colour", 0.35), context["editor"].set("warmth", 0.25)))
        QTimer.singleShot(2500, go)
        return photos.run_app(app, engine)
    sys.exit(photos.main(run))

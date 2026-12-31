"""Makes the small pictures of the library. A program of its own: a broken file or video can never
take the window along. It reads lines of JSON, {"path": …, "small": …}, and answers "ok" or "no"."""
import json
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from PySide6.QtCore import QCoreApplication, QSize, Qt   # noqa: E402
from PySide6.QtGui import QColor, QImage, QImageReader, QPainter   # noqa: E402

import reading   # noqa: E402

SHORT = 320         # the short side; the grid shows squares


def fitting(size):
    """Small, but with a short side that fills a square; a panorama is not made endless."""
    if size.isEmpty():
        return size
    small = size.scaled(SHORT, SHORT, Qt.AspectRatioMode.KeepAspectRatioByExpanding)
    small = small.boundedTo(QSize(SHORT * 4, SHORT * 4))
    return size if small.width() >= size.width() else size.scaled(small, Qt.AspectRatioMode.KeepAspectRatio)


def photo(path):
    reader = QImageReader(path)
    reader.setAutoTransform(True)
    if not reader.canRead():
        reader.setDecideFormatFromContent(True)     # a name with the wrong ending
    size = reader.size()
    if size.isValid():
        reader.setScaledSize(fitting(size))         # a JPEG is read small at once: ten times as fast
    return reader.read()


def video(path):
    """A picture of the first seconds."""
    import gi
    gi.require_version("Gst", "1.0")
    from gi.repository import Gst
    Gst.init(None)
    line = Gst.parse_launch("uridecodebin name=file ! videoconvert ! videoflip video-direction=auto ! videoscale ! "
                            "video/x-raw,format=RGB,pixel-aspect-ratio=1/1 ! fakesink name=end sync=false enable-last-sample=true")
    line.get_by_name("file").set_property("uri", Path(path).as_uri())
    try:
        line.set_state(Gst.State.PAUSED)
        if line.get_state(10 * Gst.SECOND)[0] != Gst.StateChangeReturn.SUCCESS:
            return QImage()
        there, length = line.query_duration(Gst.Format.TIME)
        if there and length > 0:                    # the very first picture is often black
            line.seek_simple(Gst.Format.TIME, Gst.SeekFlags.FLUSH | Gst.SeekFlags.KEY_UNIT, min(Gst.SECOND, length // 3))
            line.get_state(5 * Gst.SECOND)
        sample = line.get_by_name("end").get_property("last-sample")
        if not sample:
            return QImage()
        shape = sample.get_caps().get_structure(0)
        w, h = shape.get_value("width"), shape.get_value("height")
        data = sample.get_buffer().extract_dup(0, sample.get_buffer().get_size())
        picture = QImage(data, w, h, (w * 3 + 3) // 4 * 4, QImage.Format.Format_RGB888).copy()
    finally:
        line.set_state(Gst.State.NULL)
    return picture.scaled(fitting(picture.size()), Qt.AspectRatioMode.KeepAspectRatio, Qt.TransformationMode.SmoothTransformation)


def make(path, small):
    picture = video(path) if reading.kind(path) == "video" else photo(path)
    if picture.isNull():
        return False
    if picture.hasAlphaChannel():
        flat = QImage(picture.size(), QImage.Format.Format_RGB32)
        flat.fill(QColor("white"))
        p = QPainter(flat)
        p.drawImage(0, 0, picture)
        p.end()
        picture = flat
    small.parent.mkdir(parents=True, exist_ok=True)
    part = small.with_suffix(f".{os.getpid()}")
    if not picture.convertToFormat(QImage.Format.Format_RGB32).save(str(part), "JPG", 82):
        part.unlink(missing_ok=True)
        return False
    part.replace(small)
    return True


def main():
    os.nice(5)
    app = QCoreApplication(sys.argv)            # where Qt finds how to read HEIC and WebP
    QImageReader.setAllocationLimit(1024)
    for line in sys.stdin:
        job = json.loads(line)
        try:
            ok = make(job["path"], Path(job["small"]))
        except Exception as e:                  # one broken file: on with the next
            print(e, file=sys.stderr)
            ok = False
        print("ok" if ok else "no", flush=True)
    del app


if __name__ == "__main__":
    main()

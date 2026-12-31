"""A pretend camera for Camera Studio: a little landscape that moves, and controls that only remember.

    python3 pretend.py <lychee folder> [photo|video|timelapse|busy|none]     starts the app with it
"""
import os
import sys
from pathlib import Path

code = Path(sys.argv[1]).resolve()
sys.path[:0] = [str(code / "apps/camera"), str(code / "apps/common")]
MODE = sys.argv[2] if len(sys.argv) > 2 else ""
if __name__ == "__main__":
    sys.argv = [str(code / "apps/camera/camera.py")]
from PySide6.QtCore import QBuffer, QIODevice, QPointF, QTimer   # noqa: E402
from PySide6.QtGui import QColor, QImage, QLinearGradient, QPainter   # noqa: E402
from PySide6.QtMultimedia import QVideoFrame, QVideoFrameFormat, QVideoFrameInput   # noqa: E402

real = sys.argv
sys.argv = [str(code / "apps/camera/camera.py")]     # lychee_app finds the texts and help beside it
import camera   # noqa: E402
sys.argv = real


def scene(width, height, step):
    """Sky, sun, hills and a boat; the sun and boat move."""
    image = QImage(width, height, QImage.Format.Format_RGB32)
    p = QPainter(image)
    p.setRenderHint(QPainter.RenderHint.Antialiasing)
    p.scale(width / 1280, height / 720)
    sky = QLinearGradient(QPointF(0, 0), QPointF(0, 460))
    sky.setColorAt(0, QColor("#7FB6E6"))
    sky.setColorAt(1, QColor("#FCE3C8"))
    p.fillRect(0, 0, 1280, 460, sky)
    p.setPen(QColor(0, 0, 0, 0))
    p.setBrush(QColor("#FFD27A"))
    p.drawEllipse(QPointF(960, 170 + step % 100), 58, 58)
    for colour, x, y, w, h in (("#8DB59A", 260, 470, 520, 190), ("#6FA083", 900, 480, 620, 150), ("#5C8C74", 520, 490, 460, 110)):
        p.setBrush(QColor(colour))
        p.drawEllipse(QPointF(x, y), w, h)
    p.fillRect(0, 460, 1280, 260, QColor("#5E93B8"))
    x = 200 + step * 4 % 900
    p.setBrush(QColor("#B8304F"))
    p.drawChord(x, 510, 200, 100, 180 * 16, 180 * 16)
    p.setBrush(QColor("#FFFFFF"))
    p.drawPolygon([QPointF(x + 105, 540), QPointF(x + 105, 400), QPointF(x + 185, 540)])
    p.end()
    return image


class Pretend:
    """In the place of camera.Source."""
    plugged = [{"id": "/dev/pretend0", "name": "USB camera", "sizes": [(1920, 1080), (1280, 720), (640, 480)]}]
    fps, jpeg, grain = 30, False, False

    def __init__(self, parent, session, failed):
        self.session, self.failed, self.input, self.step, self.frames = session, failed, None, 0, []
        self.timer = QTimer(parent)
        self.timer.timeout.connect(self.send)

    def cameras(self):
        return [dict(c) for c in self.plugged]

    def rate(self, _camera, _size):
        return self.fps

    def controls(self, camera_id):
        return camera.controls.controls(camera_id)

    def set_control(self, camera_id, key, value):
        return camera.controls.set_control(camera_id, key, value)

    def start(self, _camera, size):
        self.stop()
        if MODE == "busy":
            QTimer.singleShot(0, self.failed)
            return
        self.pictures = [scene(*size, n) for n in range(0, 24 if self.grain else 60)]
        if self.grain:
            for n, picture in enumerate(self.pictures):
                self.add_grain(picture, n)
        if self.jpeg:
            self.pictures = [self.packed(p) for p in self.pictures]
        self.input = QVideoFrameInput()
        self.session.setVideoFrameInput(self.input)
        self.timer.start(1000 // self.fps)

    def add_grain(self, picture, n):
        width, height = picture.width(), picture.height()
        if n == 0:
            self.noise = QImage(width + 64, height + 64, QImage.Format.Format_ARGB32)
            bits = self.noise.bits()
            grey, data = os.urandom(len(bits) // 4), bytearray(len(bits))
            data[0::4] = data[1::4] = data[2::4] = grey
            data[3::4] = b"\x18" * len(grey)
            bits[:] = data
        p = QPainter(picture)
        p.drawImage(-(n * 37 % 64), -(n * 23 % 64), self.noise)
        p.end()

    def packed(self, picture):
        data = QBuffer()
        data.open(QIODevice.OpenModeFlag.WriteOnly)
        picture.save(data, "JPG", 85)
        return bytes(data.data()), picture.size()

    def send(self):
        self.step += 1
        picture = self.pictures[self.step % len(self.pictures)]
        if self.jpeg:
            data, size = picture
            frame = QVideoFrame(QVideoFrameFormat(size, QVideoFrameFormat.PixelFormat.Format_Jpeg))
            frame.map(QVideoFrame.MapMode.WriteOnly)
            frame.bits(0)[:len(data)] = data
            frame.unmap()
        else:
            frame = QVideoFrame(picture)
        self.input.sendVideoFrame(frame)

    def stop(self):
        self.timer.stop()
        if self.input is not None:
            self.session.setVideoFrameInput(None)
            self.input = None


KNOBS = {"brightness": (133, 30, 255, 133), "contrast": (5, 0, 10, 5), "sharpness": (25, 0, 50, 25), "zoom": (0, 0, 10, 0),
         "autofocus": (1, 0, 1, 1), "focus": (10, 0, 40, 0)}
now = {k: v[0] for k, v in KNOBS.items()}


def pretend_controls(device):
    return [{"key": k, "kind": "switch" if k == "autofocus" else "slider", "value": now[k], "low": low, "high": high,
             "step": 1, "default": default, "active": k != "focus" or not now["autofocus"]}
            for k, (_v, low, high, default) in KNOBS.items()] if device else []


def pretend_set(_device, key, value):
    now[key] = value
    return True


camera.controls.controls, camera.controls.set_control = pretend_controls, pretend_set

if __name__ == "__main__":
    if MODE == "none":
        Pretend.plugged = []
    elif MODE in camera.MODES:
        camera.SETTINGS.parent.mkdir(parents=True, exist_ok=True)
        camera.SETTINGS.write_text('{"mode": "%s"}' % MODE)
    code = camera.main(Pretend)
    sys.stdout.flush()
    os._exit(code)

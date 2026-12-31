"""The camera modules on the flat cable of the Pi, with libcamera through GStreamer (libcamerasrc).

Such a camera sends raw pictures that libcamera makes into a photo (light, colour, sharpness), so Qt cannot
open it as it does a USB camera. GStreamer gives us finished pictures, and we hand them to Qt; from there on
everything is the same as with a USB camera.

    cameras()          [{id, name, sizes}]
    PiCamera(...)      start(), stop(), controls() and set_control()
"""
import re
import sys
from pathlib import Path

import gi
gi.require_version("Gst", "1.0")
from gi.repository import GLib, Gst   # noqa: E402
from PySide6.QtCore import QObject, QSize, Qt, QTimer   # noqa: E402
from PySide6.QtMultimedia import QVideoFrame, QVideoFrameFormat, QVideoFrameInput   # noqa: E402

DEVICES = Path("/sys/class/video4linux")
RECEIVERS = ("rp1-cfe", "unicam")             # the camera connector of a Pi 5, and of the ones before it
LENSES = ("dw97", "dw98", "ak73", "ad5398")   # the motors that move a lens: only then it can focus
NAMES = {"ov5647": "Camera Module 1", "imx219": "Camera Module 2", "imx708": "Camera Module 3",
         "imx477": "HQ Camera", "imx296": "Global Shutter Camera", "imx500": "AI Camera"}
SIZES = ((1920, 1080), (1440, 1080), (1280, 720), (640, 480))
FPS = 30
SOURCE = 'libcamerasrc name=camera camera-name="{}"'
# I420 with the usual colours is what the recorder and Qt both take as it is
PICTURES = (" ! video/x-raw,width={},height={}{} ! videoconvert n-threads=2 ! video/x-raw,format=I420,colorimetry=bt709"
            " ! appsink name=pictures sync=false max-buffers=1 drop=true")
# What it can set: (lowest, highest, usual, how many of our steps are 1 for libcamera). The distance is in
# dioptres: 0 is far away, 10 is 10 cm.
KNOBS = {"brightness": (-100, 100, 0, 100), "contrast": (0, 200, 100, 100), "saturation": (0, 200, 100, 100),
         "sharpness": (0, 400, 100, 100)}
FOCUS = (0, 100, 10, 10)


def _parts():
    """The names of the parts for video that the kernel knows."""
    names = []
    for file in DEVICES.glob("*/name"):
        try:
            names.append(file.read_text().strip())
        except OSError:
            pass
    return names


def _largest(caps):
    """The largest (width, height) in the description of a camera."""
    def most(what):
        return max((int(n) for part in re.findall(what + r"=\(int\)(\[[^\]]*\]|\{[^}]*\}|\d+)", caps)
                    for n in re.findall(r"\d+", part)), default=0)
    return most("width"), most("height")


def _devices():
    """[(id, description of the sizes)] of what libcamera finds."""
    Gst.init(None)
    provider = Gst.DeviceProviderFactory.get_by_name("libcameraprovider")
    if provider is None:
        print("pi camera: gstreamer1.0-libcamera is not installed", file=sys.stderr, flush=True)
        return []
    return [(d.get_display_name(), d.get_caps().to_string() if d.get_caps() else "") for d in provider.get_devices() or []]


_found = None


def cameras():
    """The cameras on the flat cables. They cannot be plugged in while the Pi is on, so it looks once."""
    global _found
    if _found is None:
        _found = []
        # libcamera is only started when there is something on the connector
        if any(name.startswith(RECEIVERS) for name in _parts()):
            for camera_id, caps in _devices():
                if "usb" in camera_id.lower():          # libcamera knows USB cameras too; Qt shows those
                    continue
                sensor = camera_id.rsplit("/", 1)[-1].split("@")[0]
                name = NAMES.get(sensor, f"Pi Camera ({sensor})")
                same = sum(c["name"].split(" · ")[0] == name for c in _found)
                width, height = _largest(caps)
                _found.append({"id": camera_id, "name": f"{name} · {same + 1}" if same else name,
                               "sizes": [s for s in SIZES if not width or (s[0] <= width and s[1] <= height)] or [SIZES[-1]]})
    return [dict(c) for c in _found]


def is_pi_camera(camera_id):
    return any(c["id"] == camera_id for c in _found or [])


class PiCamera(QObject):
    """Shows one camera at a time in the session of Qt."""

    def __init__(self, parent, session, failed):
        super().__init__(parent)
        self._session, self._failed = session, failed
        self._pipe = self._pictures = self._element = self._input = None
        self._started = None              # (id, size, whether it asks for FPS), until the first picture
        self._values = {}                 # {id: {key: value}}: this camera forgets them when it stops
        self._look = QTimer(self, interval=8, timerType=Qt.TimerType.PreciseTimer)
        self._look.timeout.connect(self._next)

    def start(self, camera_id, size, exact=True):
        self.stop()
        try:
            self._pipe = Gst.parse_launch(SOURCE.format(camera_id)
                                          + PICTURES.format(*size, f",framerate={FPS}/1" if exact else ""))
        except GLib.Error as error:
            print("pi camera:", error.message, file=sys.stderr, flush=True)
            QTimer.singleShot(0, self._failed)
            return
        self._started = (camera_id, size, exact)
        self._pictures, self._element = self._pipe.get_by_name("pictures"), self._pipe.get_by_name("camera")
        for control in self.controls(camera_id):
            self._apply(control["key"], control["value"])
        self._input = QVideoFrameInput()
        self._session.setVideoFrameInput(self._input)
        self._pipe.set_state(Gst.State.PLAYING)          # when that fails there is an error on the bus
        self._look.start()

    def stop(self):
        self._look.stop()
        if self._pipe is not None:
            self._pipe.set_state(Gst.State.NULL)
            self._pipe = self._pictures = self._element = None
        if self._input is not None:
            self._session.setVideoFrameInput(None)
            self._input = None

    def _next(self):
        error = self._pipe.get_bus().pop_filtered(Gst.MessageType.ERROR | Gst.MessageType.EOS)
        if error:
            if error.type == Gst.MessageType.ERROR:
                print("pi camera:", error.parse_error()[0].message, file=sys.stderr, flush=True)
            self.stop()
            if self._started and self._started[2]:       # perhaps this camera is slower than FPS
                self.start(*self._started[:2], exact=False)
            else:
                self._failed()
            return
        sample = self._pictures.emit("try-pull-sample", 0)
        if sample is not None:
            self._started = None
            self._show(sample)

    def _show(self, sample):
        about = sample.get_caps().get_structure(0)
        width, height = about.get_int("width")[1], about.get_int("height")[1]
        kind = QVideoFrameFormat(QSize(width, height), QVideoFrameFormat.PixelFormat.Format_YUV420P)
        kind.setColorSpace(QVideoFrameFormat.ColorSpace.ColorSpace_BT709)
        kind.setColorRange(QVideoFrameFormat.ColorRange.ColorRange_Video)
        frame = QVideoFrame(kind)
        ok, data = sample.get_buffer().map(Gst.MapFlags.READ)
        if not ok:
            return
        try:
            if not frame.map(QVideoFrame.MapMode.WriteOnly):
                return
            at = 0
            for part in range(3):                         # the lines of all SIZES are as long in GStreamer as in Qt
                size = width * height // (4 if part else 1)
                frame.bits(part)[:size] = data.data[at:at + size]
                at += size
            frame.unmap()
        finally:
            sample.get_buffer().unmap(data)
        self._input.sendVideoFrame(frame)

    # ---- what it can set ----

    def controls(self, camera_id):
        """As controls.controls() gives them for a USB camera."""
        kept = self._values.setdefault(camera_id, {})
        found = [{"key": key, "kind": "slider", "value": kept.get(key, usual), "low": low, "high": high, "step": 5,
                  "default": usual, "active": True} for key, (low, high, usual, _one) in KNOBS.items()]
        if any(name.startswith(LENSES) for name in _parts()):
            by_itself = kept.get("autofocus", 1)
            found.append({"key": "autofocus", "kind": "switch", "value": by_itself, "low": 0, "high": 1, "step": 1,
                          "default": 1, "active": True})
            low, high, usual, _one = FOCUS
            found.append({"key": "focus", "kind": "slider", "value": kept.get("focus", usual), "low": low, "high": high,
                          "step": 1, "default": usual, "active": not by_itself})
        return found

    def set_control(self, camera_id, key, value):
        self._values.setdefault(camera_id, {})[key] = value
        self._apply(key, value)
        if key == "autofocus" and not value:
            self._apply("focus", self._values[camera_id].get("focus", FOCUS[2]))
        return True

    def _apply(self, key, value):
        if self._element is None:
            return
        if key == "autofocus":
            put(self._element, "af-mode", "continuous" if value else "manual")
        elif key == "focus":
            put(self._element, "lens-position", str(value / FOCUS[3]))
        else:
            put(self._element, key, str(value / KNOBS[key][3]))


def put(element, name, value):
    """As text, through GStreamer: Python crashes on reading af-mode ("buffer overflow detected")."""
    Gst.util_set_object_arg(element, name, value)

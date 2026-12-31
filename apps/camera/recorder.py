"""Writes the videos of Camera Studio, with GStreamer: H.264 and sound in MP4, which plays on every
phone, computer and television.

Not with the recorder of Qt: that uses a setting of x264 that is too heavy for a Pi (at 1280 x 720 some
11 pictures a second of a webcam, and 14 seconds of waiting afterwards; this one does 30 at 1920 x 1080).
"""
import time

import gi
gi.require_version("Gst", "1.0")
from gi.repository import GLib, Gst   # noqa: E402
from PySide6.QtCore import QObject, QTimer, Signal   # noqa: E402
from PySide6.QtGui import QImage   # noqa: E402
from PySide6.QtMultimedia import QVideoFrame, QVideoFrameFormat   # noqa: E402

F = QVideoFrameFormat.PixelFormat
# What a camera sends that can go to GStreamer as it is: its name there, and the bytes of a line per part
RAW = {F.Format_YUYV: ("YUY2", lambda w: [w * 2]), F.Format_UYVY: ("UYVY", lambda w: [w * 2]),
       F.Format_NV12: ("NV12", lambda w: [w, w]), F.Format_YUV420P: ("I420", lambda w: [w, w // 2, w // 2]),
       F.Format_BGRX8888: ("BGRx", lambda w: [w * 4])}
BT709 = QVideoFrameFormat.ColorSpace.ColorSpace_BT709
# Plain 4:2:0 with the usual colours: many webcams send 4:2:2, and a phone does not play that
ENCODE = ("videoconvert n-threads=2 ! video/x-raw,format=I420,colorimetry=bt709 ! queue ! "
          "x264enc speed-preset={} pass=qual quantizer=23 key-int-max=60 ! video/x-h264,stream-format=avc,alignment=au ! mux. ")
WAIT = 10        # seconds for the end of the file to be written


def describe(frame):
    """(caps, the bytes) of a picture of the camera."""
    width, height = frame.width(), frame.height()
    kind = frame.pixelFormat()
    if (kind == F.Format_Jpeg or kind in RAW) and frame.map(QVideoFrame.MapMode.ReadOnly):
        try:
            parts = range(frame.planeCount())
            if kind == F.Format_Jpeg:
                return f"image/jpeg,width={width},height={height},framerate=0/1", bytes(frame.bits(0))
            name, lines = RAW[kind]
            if width % 4 == 0 and [frame.bytesPerLine(p) for p in parts] == lines(width):
                colours = ",colorimetry=bt709" if name == "I420" and frame.surfaceFormat().colorSpace() == BT709 else ""
                return f"video/x-raw,format={name},width={width},height={height},framerate=0/1{colours}", b"".join(bytes(frame.bits(p)) for p in parts)
        finally:
            frame.unmap()
    image = frame.toImage().convertToFormat(QImage.Format.Format_RGB32)
    return f"video/x-raw,format=BGRx,width={image.width()},height={image.height()},framerate=0/1", bytes(image.constBits())


def sound_encoder():
    return next((e for e in ("avenc_aac", "voaacenc", "lamemp3enc") if Gst.ElementFactory.find(e)), None)


class Recorder(QObject):
    """One video at a time: record() and add() what the camera sends, or film() of photos."""
    finished = Signal(bool)
    progressed = Signal(float)

    def __init__(self, parent=None):
        super().__init__(parent)
        Gst.init(None)
        self._pipe = self._source = None
        self._caps, self._seconds, self._until = "", 0, 0
        self._look = QTimer(self, interval=100)
        self._look.timeout.connect(self._bus)

    def _run(self, line, path):
        self._until = 0
        try:
            self._pipe = Gst.parse_launch(line + "mp4mux name=mux ! filesink name=file")
        except GLib.Error as error:          # a part of GStreamer is not installed
            print("recording:", error.message, flush=True)
            self._pipe = None
            self.finished.emit(False)
            return False
        self._pipe.get_by_name("file").set_property("location", str(path))
        return True

    def _go(self):
        if self._pipe.set_state(Gst.State.PLAYING) == Gst.StateChangeReturn.FAILURE:
            self._end(False)
            return
        self._look.start()

    def record(self, path, frame, microphone):
        """Starts a video that begins with this picture; microphone: its name in PulseAudio, or None."""
        self._caps, data = describe(frame)
        # When the Pi cannot keep up it leaves out pictures, and does not fill its memory with them
        line = ("appsrc name=camera is-live=true do-timestamp=true format=time max-buffers=15 leaky-type=downstream ! "
                + ("jpegdec ! " if self._caps.startswith("image/jpeg") else "") + ENCODE.format("superfast" if frame.width() * frame.height() <= 1280 * 720 else "ultrafast"))
        encoder = sound_encoder()
        if microphone and encoder:
            line += ("pulsesrc name=microphone client-name=\"Camera Studio\" ! queue max-size-time=3000000000 max-size-bytes=0 max-size-buffers=0 ! "
                     f"audioconvert ! audioresample ! {encoder} ! queue ! mux. ")
        self._seconds = 0
        if not self._run(line, path):
            return
        self._source = self._pipe.get_by_name("camera")
        self._source.set_property("caps", Gst.Caps.from_string(self._caps))
        if microphone and encoder:
            self._pipe.get_by_name("microphone").set_property("device", microphone)
        self._go()
        self._push(data)

    def add(self, frame):
        if self._source is not None and not self._until and frame.isValid():
            caps, data = describe(frame)
            if caps == self._caps:
                self._push(data)

    def _push(self, data):
        if self._source is not None:
            self._source.emit("push-buffer", Gst.Buffer.new_wrapped(data))

    def film(self, path, folder, photos, rate):
        """A video of 000001.jpg up to this many photos."""
        self._seconds = photos / rate
        if not self._run("multifilesrc name=photos ! jpegdec ! " + ENCODE.format("veryfast"), path):
            return
        source = self._pipe.get_by_name("photos")
        source.set_property("location", str(folder).replace("%", "%%") + "/%06d.jpg")
        source.set_property("start-index", 1)
        source.set_property("index", 1)
        source.set_property("stop-index", photos)
        source.set_property("caps", Gst.Caps.from_string(f"image/jpeg,framerate={rate}/1"))
        self._go()

    def stop(self):
        """Ends the video; finished() comes when the file is complete."""
        if self._pipe is not None and not self._until:
            self._until = time.monotonic() + WAIT
            self._pipe.send_event(Gst.Event.new_eos())

    def _bus(self):
        bus = self._pipe.get_bus()
        while self._pipe is not None and (m := bus.pop_filtered(Gst.MessageType.EOS | Gst.MessageType.ERROR)):
            if m.type == Gst.MessageType.EOS:
                self._end(True)
                return
            # A microphone that was taken out, for example: what there is becomes a good file. When the
            # writing itself went wrong the end never comes, and WAIT is over
            print("recording:", m.parse_error()[0].message, flush=True)
            self.stop()
        if self._until and time.monotonic() > self._until:
            self._end(False)
        elif self._seconds:
            known, at = self._pipe.query_position(Gst.Format.TIME)
            if known:
                self.progressed.emit(min(1.0, at / Gst.SECOND / self._seconds))

    def _end(self, ok):
        self._look.stop()
        self._pipe.set_state(Gst.State.NULL)
        self._pipe = self._source = None
        self.finished.emit(ok)

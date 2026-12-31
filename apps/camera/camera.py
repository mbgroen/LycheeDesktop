#!/usr/bin/env python3
"""Camera Studio: photos, videos and timelapses with a USB camera or a camera module of the Pi.

Qt Multimedia shows the picture, recorder.py writes the videos, and what a USB camera itself can set is
in controls.py. The cameras on the flat cable of the Pi are in pi_camera.py.
Photos go to Pictures and videos to Videos. Nothing leaves the Pi, and the camera is only on
while the app is open.
"""
import base64
import json
import shutil
import subprocess
import sys
import threading
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))
from lychee_app import Computer, Theme, _, load_window, make_app, run_app   # noqa: E402

import shiboken6   # noqa: E402
from PySide6.QtCore import (QBuffer, QElapsedTimer, QIODevice, QObject, Property, QStandardPaths, Qt,   # noqa: E402
                            QTimer, Signal, Slot)
from PySide6.QtGui import QImage   # noqa: E402
from PySide6.QtMultimedia import (QCamera, QCameraDevice, QMediaCaptureSession, QMediaDevices, QVideoFrame,   # noqa: E402
                                  QVideoFrameFormat)

import controls   # noqa: E402
import ejected   # noqa: E402
import pi_camera   # noqa: E402
from recorder import Recorder   # noqa: E402

SETTINGS = Path.home() / ".config/lychee/camera.json"
MODES = ("photo", "video", "timelapse")
COUNTDOWNS = (0, 3, 10)
EVERY = (1, 2, 5, 10, 30, 60, 300, 600)                       # seconds between two photos of a timelapse
LASTS = (0, 600, 1800, 3600, 4 * 3600, 12 * 3600, 24 * 3600)  # seconds; 0: until you stop it
START_SPACE, STOP_SPACE = 500_000_000, 200_000_000            # bytes that have to be free


def on_usb(device):
    """Whether /dev/videoN is a USB camera. A Pi has more than ten of them that are no camera
    (parts of its graphics chip), and its own camera needs other software (pi_camera.py)."""
    name = Path(device).name
    return "/usb" in str((Path("/sys/class/video4linux") / name / "device").resolve())


def film_rate(photos):
    """Pictures per second of a timelapse: 25, slower when there are only a few, so there is something to see."""
    return max(5, min(25, photos // 4))


class Source:
    """The real cameras. The tests put a pretend one in its place (tools/camera/pretend.py)."""

    def __init__(self, parent, session, failed):
        self._session, self._failed, self._camera = session, failed, None
        self._parent = parent
        self._pi = pi_camera.PiCamera(parent, session, failed)

    def cameras(self):
        """[{id, name, sizes: [(width, height)]}]"""
        found = []
        for device in QMediaDevices.videoInputs():
            path = bytes(device.id().data()).decode(errors="replace")
            sizes = {(f.resolution().width(), f.resolution().height()) for f in device.videoFormats()}
            sizes = sorted((s for s in sizes if s[0] >= 320 and s[1] >= 240), key=lambda s: (-s[0] * s[1], -s[0]))
            if sizes and on_usb(path):
                found.append({"id": path, "name": device.description(), "sizes": sizes})
        return found + pi_camera.cameras()

    def _format(self, device, size):
        """The way of sending this size that is the most fluid; if equal, the one that needs no unpacking."""
        fits = [f for f in device.videoFormats() if (f.resolution().width(), f.resolution().height()) == size]
        return max(fits, key=lambda f: (min(round(f.maxFrameRate()), 30),
                                        f.pixelFormat() != QVideoFrameFormat.PixelFormat.Format_Jpeg), default=None)

    def rate(self, camera_id, size):
        if pi_camera.is_pi_camera(camera_id):
            return pi_camera.FPS
        device = self._device(camera_id)
        best = self._format(device, size) if device else None
        return min(round(best.maxFrameRate()), 30) if best else 0

    def _device(self, camera_id):
        return next((d for d in QMediaDevices.videoInputs()
                     if bytes(d.id().data()).decode(errors="replace") == camera_id), None)

    def start(self, camera_id, size):
        self.stop()
        if pi_camera.is_pi_camera(camera_id):
            self._pi.start(camera_id, size)
            return
        device = self._device(camera_id)
        if device is None:
            return
        self._camera = QCamera(QCameraDevice(device), self._parent)
        best = self._format(device, size)
        if best is not None:
            self._camera.setCameraFormat(best)
        self._camera.errorOccurred.connect(lambda error, _text: error != QCamera.Error.NoError and self._failed())
        self._session.setCamera(self._camera)
        self._camera.start()

    def stop(self):
        self._pi.stop()
        if self._camera is not None:
            self._camera.stop()
            self._session.setCamera(None)
            shiboken6.delete(self._camera)      # not deleteLater: until it is gone, the camera is "in use" for the next one
            self._camera = None

    def controls(self, camera_id):
        return self._pi.controls(camera_id) if pi_camera.is_pi_camera(camera_id) else controls.controls(camera_id)

    def set_control(self, camera_id, key, value):
        return (self._pi if pi_camera.is_pi_camera(camera_id) else controls).set_control(camera_id, key, value)


def folder(where):
    path = Path(QStandardPaths.writableLocation(where) or Path.home())
    path.mkdir(parents=True, exist_ok=True)
    return path


def new_path(where, name, ending):
    """A name with the date and time that is not used yet."""
    stem = f"{name} {time.strftime('%Y-%m-%d %H.%M.%S')}"
    path, n = where / (stem + ending), 2
    while path.exists():
        path, n = where / f"{stem} ({n}){ending}", n + 1
    return path


def space(path):
    try:
        return shutil.disk_usage(path).free
    except OSError:
        return 0


class Studio(QObject):
    """The camera for QML. `doing` is what happens now: "", countdown, video, timelapse or saving."""
    changed = Signal()             # the cameras, the choices, or what is going on
    ticked = Signal()              # the time and the number of photos
    controlsChanged = Signal()
    snapped = Signal()
    saved = Signal(str)            # what to say
    failed = Signal(str)
    closeNow = Signal()
    _searched = Signal(str)        # from the thread: "", or what went wrong

    def __init__(self, source=Source):
        super().__init__()
        self._session = QMediaCaptureSession(self)
        self._source = source(self, self._session, self._camera_failed)
        self._recorder = Recorder(self)
        self._recorder.finished.connect(self._recorded, Qt.ConnectionType.QueuedConnection)
        self._recorder.progressed.connect(self._film_progress)
        self._sink = None
        self._devices = QMediaDevices(self)
        self._devices.videoInputsChanged.connect(self.refresh)
        self._devices.audioInputsChanged.connect(self.changed)

        self._searched.connect(self._after_search)
        self._searching = False

        self._cameras, self._controls = [], []
        self._camera, self._size, self._problem = "", (0, 0), False
        self._doing, self._closing = "", False
        self._count, self._shots, self._progress = 0, 0, 0.0
        self._path, self._first, self._photos, self._shot_folder, self._target = None, None, [], None, None
        self._last, self._last_picture = None, ""
        self._clock = QElapsedTimer()
        self._second = QTimer(self, interval=1000)
        self._second.timeout.connect(self._tick)
        self._every = QTimer(self, timerType=Qt.TimerType.PreciseTimer)
        self._every.timeout.connect(self._shoot)
        self._read()

    # ---- what you chose, kept for the next time ----

    def _read(self):
        try:
            kept = json.loads(SETTINGS.read_text())
        except (OSError, ValueError):
            kept = {}
        kept = kept if isinstance(kept, dict) else {}

        def one(key, allowed, otherwise):
            return kept[key] if kept.get(key) in allowed else otherwise
        self._mode = one("mode", MODES, "photo")
        self._countdown = one("countdown", COUNTDOWNS, 0)
        self._interval = one("every", EVERY, 5)
        self._lasts = one("lasts", LASTS, 0)
        self._mirror = kept.get("mirror") is not False
        self._sizes = {k: tuple(v) for k, v in kept.get("sizes", {}).items() if isinstance(v, list) and len(v) == 2} \
            if isinstance(kept.get("sizes"), dict) else {}
        self._wanted = kept.get("camera") if isinstance(kept.get("camera"), str) else ""      # by name: /dev/video0 changes
        self._microphone = kept.get("microphone") if isinstance(kept.get("microphone"), str) else ""

    def _keep(self):
        try:
            SETTINGS.parent.mkdir(parents=True, exist_ok=True)
            SETTINGS.write_text(json.dumps({
                "mode": self._mode, "countdown": self._countdown, "every": self._interval, "lasts": self._lasts,
                "mirror": self._mirror, "sizes": self._sizes, "camera": self._wanted, "microphone": self._microphone}))
        except OSError:
            pass
        self.changed.emit()

    # ---- the camera ----

    @Slot(QObject)
    def show(self, output):
        """The VideoOutput of the window."""
        self._session.setVideoOutput(output)
        self._sink = self._session.videoSink()
        self._sink.videoFrameChanged.connect(self._frame)
        self.refresh()

    @Slot()
    def refresh(self):
        """A camera was plugged in or taken out."""
        self._cameras = self._source.cameras()
        if any(c["id"] == self._camera for c in self._cameras):
            self.changed.emit()
            return
        if self._camera:                # the one we used is gone: keep what there is
            self.stop()
            self._source.stop()
        chosen = next((c for c in self._cameras if c["name"] == self._wanted), self._cameras[0] if self._cameras else None)
        self._start(chosen)

    def _start(self, camera):
        self._camera, self._problem = camera["id"] if camera else "", False
        if camera:
            size = self._sizes.get(camera["name"])
            if size not in camera["sizes"]:
                # HD at most: fluid on every Pi. Else the smallest there is
                size = next((s for s in camera["sizes"] if s[0] <= 1280 and s[1] <= 720), camera["sizes"][-1])
            self._size = size
            self._source.start(self._camera, size)
        self._look()
        self.changed.emit()

    def _look(self):
        self._controls = self._source.controls(self._camera) if self._camera else []
        self.controlsChanged.emit()

    def _camera_failed(self):
        self._problem = True
        self.stop()
        self.changed.emit()

    @Slot()
    def again(self):
        """Try again a camera that another program used."""
        self._start(next((c for c in self._cameras if c["id"] == self._camera), None))

    @Slot()
    def search(self):
        """A USB camera is not seen: turn the empty USB ports off and on, as if it was plugged in again."""
        if self._searching:
            return
        self._searching = True
        self.changed.emit()

        def work():
            try:
                ports = ejected.empty_ports()
                self._searched.emit(ejected.turn_off_and_on(*ports) if ports else "gone")
            except Exception:                # never leave the window waiting
                self._searched.emit("gone")
        threading.Thread(target=work, daemon=True).start()

    def _after_search(self, problem):
        """Something came back: a camera needs a moment more before it is in the list."""
        def ready():
            self._searching = False
            self.refresh()
            if not self._cameras:
                self.failed.emit(_("No USB camera found. Check the plug, or try another USB port."))
        QTimer.singleShot(0 if problem or self._cameras else 3000, self, ready)

    @Slot(str)
    def chooseCamera(self, camera_id):
        camera = next((c for c in self._cameras if c["id"] == camera_id), None)
        if camera and not self._doing and camera_id != self._camera:
            self._wanted = camera["name"]
            self._start(camera)
            self._keep()

    @Slot(str)
    def chooseSize(self, size):
        camera = next((c for c in self._cameras if c["id"] == self._camera), None)
        size = tuple(int(n) for n in size.split("x"))
        if camera and not self._doing and size in camera["sizes"]:
            self._sizes[camera["name"]] = size
            self._start(camera)
            self._keep()

    @Slot(str, int)
    def setControl(self, key, value):
        if self._source.set_control(self._camera, key, value):
            for c in self._controls:
                if c["key"] == key:
                    c["value"] = value
        if key == "autofocus":          # the distance can only be set without it
            self._look()
        else:
            self.controlsChanged.emit()

    @Slot()
    def resetControls(self):
        for c in self._controls:
            self._source.set_control(self._camera, c["key"], c["default"])
        self._look()

    # ---- choices ----

    @Slot(str)
    def chooseMode(self, mode):
        if mode in MODES and not self._doing:
            self._mode = mode
            self._keep()

    @Slot(int)
    def chooseCountdown(self, seconds):
        self._countdown = seconds
        self._keep()

    @Slot(int)
    def chooseEvery(self, seconds):
        self._interval = seconds
        self._keep()

    @Slot(int)
    def chooseLasts(self, seconds):
        self._lasts = seconds
        self._keep()

    @Slot(str)
    def chooseMicrophone(self, microphone):
        self._microphone = microphone
        self._keep()

    @Slot()
    def toggleMirror(self):
        self._mirror = not self._mirror
        self._keep()

    # ---- the button ----

    @Slot()
    def press(self):
        """The large button: take, start or stop."""
        if self._doing == "countdown":
            self._set("")
        elif self._doing in ("video", "timelapse"):
            self.stop()
        elif not self._doing and self._camera and not self._problem:
            if self._mode == "photo" and self._countdown:
                self._count = self._countdown
                self._set("countdown")
            else:
                {"photo": self._photo, "video": self._video, "timelapse": self._timelapse}[self._mode]()

    @Slot()
    def stop(self):
        if self._doing == "countdown":
            self._set("")
        elif self._doing == "video":
            self._set("saving")
            self._recorder.stop()
        elif self._doing == "timelapse":
            self._every.stop()
            self._make_film()

    @Slot(result=bool)
    def mayClose(self):
        """Closing the window ends a recording, and waits until it is saved."""
        if not self._doing or self._doing == "countdown":
            self._source.stop()
            return True
        self._closing = True
        self.stop()
        return not self._doing

    def _set(self, doing):
        self._doing = doing
        if doing in ("countdown", "video", "timelapse"):
            self._clock.start()
            self._second.start()
        else:
            self._second.stop()
        self.changed.emit()
        self.ticked.emit()
        if not doing and self._closing:
            self._source.stop()
            self.closeNow.emit()

    def _tick(self):
        if self._doing == "countdown":
            self._count -= 1
            if self._count <= 0:
                self._set("")
                self._photo()
                return
        elif self._path and space(self._path.parent) < STOP_SPACE:
            self.failed.emit(_("The disk is almost full, so the recording has stopped."))
            self.stop()
        elif self._doing == "timelapse" and self._lasts and self._clock.elapsed() >= self._lasts * 1000:
            self.stop()
        self.ticked.emit()

    def _room(self, where):
        if space(where) >= START_SPACE:
            return True
        self.failed.emit(_("There is too little space left on the disk."))
        return False

    def _frame(self, frame):
        if self._doing == "video":
            self._recorder.add(frame)

    def _picture(self):
        """What the camera sees now; an empty picture before the first one."""
        frame = self._sink.videoFrame() if self._sink else QVideoFrame()
        return frame.toImage() if frame.isValid() else QImage()

    def _remember(self, path, picture):
        """The last one, for the small picture beside the button."""
        self._last = path
        if not picture.isNull():
            small = picture.scaled(192, 128, Qt.AspectRatioMode.KeepAspectRatio, Qt.TransformationMode.SmoothTransformation)
            data = QBuffer()
            data.open(QIODevice.OpenModeFlag.WriteOnly)
            small.convertToFormat(QImage.Format.Format_RGB32).save(data, "JPG", 85)
            self._last_picture = "data:image/jpeg;base64," + base64.b64encode(bytes(data.data())).decode()

    # ---- photo ----

    def _photo(self):
        picture = self._picture()
        if picture.isNull():
            self.failed.emit(_("The camera gives no picture yet. Try again in a moment."))
            return
        self.snapped.emit()
        try:
            path = new_path(folder(QStandardPaths.StandardLocation.PicturesLocation), _("Photo"), ".jpg")
            ok = picture.convertToFormat(QImage.Format.Format_RGB32).save(str(path), "JPG", 92)
        except OSError:
            ok = False
        if ok:
            self._remember(path, picture)
            self.saved.emit(_("The photo is in Pictures."))
        else:
            self.failed.emit(_("The photo could not be saved."))
        self.changed.emit()

    # ---- video ----

    def _microphones(self):
        return [(bytes(d.id().data()).decode(errors="replace"), d) for d in QMediaDevices.audioInputs()
                if not bytes(d.id().data()).endswith(b".monitor")]       # what a speaker plays is no microphone

    def _microphone_now(self):
        """The id of the microphone: the chosen one, else that of the camera, else the usual one of the Pi."""
        found = self._microphones()
        if self._microphone == "none" or not found:
            return "none"
        ids = [i for i, _d in found]
        if self._microphone in ids:
            return self._microphone
        camera = next((c["name"] for c in self._cameras if c["id"] == self._camera), "")
        words = {w for w in camera.lower().replace(":", " ").split() if len(w) > 3 and w not in ("camera", "webcam")}
        own = [i for i, d in found if words & set(d.description().lower().split())]
        usual = bytes(QMediaDevices.defaultAudioInput().id().data()).decode(errors="replace")
        return own[0] if own else usual if usual in ids else ids[0]

    def _video(self):
        picture = self._picture()
        if picture.isNull():
            self.failed.emit(_("The camera gives no picture yet. Try again in a moment."))
            return
        try:
            where = folder(QStandardPaths.StandardLocation.MoviesLocation)
        except OSError:
            self.failed.emit(_("The video could not be saved."))
            return
        if not self._room(where):
            return
        microphone = self._microphone_now()
        self._path, self._first = new_path(where, _("Video"), ".mp4"), picture
        self._set("video")
        self._recorder.record(self._path, self._sink.videoFrame(), None if microphone == "none" else microphone)

    def _recorded(self, ok):
        """The file is complete, or it went wrong."""
        if self._target is not None:
            self._film_ready(ok)
            return
        path, self._path = self._path, None
        if ok and path.exists() and path.stat().st_size > 0:
            self._remember(path, self._first)
            self.saved.emit(_("The video is in Videos."))
        else:
            path.unlink(missing_ok=True)        # without its end no program can play it
            self.failed.emit(_("The video could not be saved."))
        self._first = None
        self._set("")

    # ---- timelapse: photos in a folder in Videos, and a video of them at the end.
    # When the Pi stops halfway, the photos are still there.

    def _timelapse(self):
        if self._picture().isNull():
            self.failed.emit(_("The camera gives no picture yet. Try again in a moment."))
            return
        try:
            where = folder(QStandardPaths.StandardLocation.MoviesLocation)
            if not self._room(where):
                return
            self._shot_folder = new_path(where, _("Timelapse"), "")
            self._shot_folder.mkdir()
        except OSError:
            self.failed.emit(_("The video could not be saved."))
            return
        self._path, self._photos, self._shots = self._shot_folder, [], 0
        self._set("timelapse")
        self._every.start(self._interval * 1000)
        self._shoot()

    def _shoot(self):
        picture = self._picture()
        if picture.isNull():
            return
        path = self._shot_folder / f"{len(self._photos) + 1:06d}.jpg"
        if not picture.convertToFormat(QImage.Format.Format_RGB32).save(str(path), "JPG", 90):
            self.failed.emit(_("The photo could not be saved."))
            self.stop()
            return
        self._photos.append(path)
        self._shots = len(self._photos)
        self.ticked.emit()

    def _make_film(self):
        self._path = None
        if len(self._photos) < 2:
            self.failed.emit(_("That was too short for a video. The photo is in Videos."))
            self._set("")
            return
        self._progress = 0.0
        self._set("saving")
        self._target = self._shot_folder.with_name(self._shot_folder.name + ".mp4")
        self._recorder.film(self._target, self._shot_folder, len(self._photos), film_rate(len(self._photos)))

    def _film_progress(self, part):
        self._progress = part
        self.ticked.emit()

    def _film_ready(self, ok):
        film, self._target = self._target, None
        if ok and film.exists() and film.stat().st_size > 0:
            self._remember(film, QImage(str(self._photos[-1])))
            for photo in self._photos:          # only the ones we made
                photo.unlink(missing_ok=True)
            try:
                self._shot_folder.rmdir()
            except OSError:                     # there is something else in it
                pass
            self.saved.emit(_("The timelapse is in Videos."))
        else:
            film.unlink(missing_ok=True)
            self.failed.emit(_("The video could not be made. The photos are in a folder in Videos."))
        self._photos, self._progress = [], 0.0
        self._set("")

    @Slot()
    def openLast(self):
        if self._last and self._last.exists():
            subprocess.Popen(["xdg-open", str(self._last)], start_new_session=True,
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        else:
            self.failed.emit(_("It is not there any more."))

    # ---- for QML ----

    def _size_options(self):
        camera = next((c for c in self._cameras if c["id"] == self._camera), None)
        return [{"value": f"{w}x{h}", "label": f"{w} × {h}"
                 + (f"  ·  {rate} fps" if (rate := self._source.rate(self._camera, (w, h))) else "")}
                for w, h in camera["sizes"]] if camera else []

    def _elapsed(self):
        return self._clock.elapsed() // 1000 if self._doing in ("video", "timelapse") else 0

    cameras = Property("QVariantList", lambda self: [{"value": c["id"], "label": c["name"]} for c in self._cameras], notify=changed)
    camera = Property(str, lambda self: self._camera, notify=changed)
    searching = Property(bool, lambda self: self._searching, notify=changed)
    problem = Property(bool, lambda self: self._problem, notify=changed)
    sizes = Property("QVariantList", _size_options, notify=changed)
    size = Property(str, lambda self: "{}x{}".format(*self._size), notify=changed)
    microphones = Property("QVariantList", lambda self: [{"value": i, "label": d.description()} for i, d in self._microphones()],
                           notify=changed)
    microphone = Property(str, _microphone_now, notify=changed)
    mode = Property(str, lambda self: self._mode, notify=changed)
    countdown = Property(int, lambda self: self._countdown, notify=changed)
    every = Property(int, lambda self: self._interval, notify=changed)
    lasts = Property(int, lambda self: self._lasts, notify=changed)
    everyOptions = Property("QVariantList", lambda self: list(EVERY), constant=True)
    lastsOptions = Property("QVariantList", lambda self: list(LASTS), constant=True)
    mirror = Property(bool, lambda self: self._mirror, notify=changed)
    doing = Property(str, lambda self: self._doing, notify=changed)
    lastPicture = Property(str, lambda self: self._last_picture, notify=changed)
    count = Property(int, lambda self: self._count, notify=ticked)
    elapsed = Property(int, _elapsed, notify=ticked)
    shots = Property(int, lambda self: self._shots, notify=ticked)
    progress = Property(float, lambda self: self._progress, notify=ticked)
    controls = Property("QVariantList", lambda self: self._controls, notify=controlsChanged)

    @Slot(int, int, result=int)
    def filmSeconds(self, every, lasts):
        """How long the video of such a timelapse becomes."""
        photos = lasts // every + 1
        return max(1, round(photos / film_rate(photos)))


def main(source=Source, run=run_app):
    app = make_app("Camera Studio", "lychee-camera", HERE / "camera.svg")
    studio = Studio(source)
    engine = load_window(app, HERE / "qml" / "Main.qml", {"theme": Theme(), "computer": Computer(), "studio": studio})
    return run(app, engine)


if __name__ == "__main__":
    sys.exit(main())

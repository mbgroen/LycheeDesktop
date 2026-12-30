"""Camera Studio with the real USB camera, off-screen: prints only numbers, never a picture.

    python3 real.py <lychee folder>
"""
import os
import resource
import sys
import time
from pathlib import Path

sys.argv = sys.argv[:2]
sys.path.insert(0, str(Path(sys.argv[1]) / "apps/camera"))
import camera      # noqa: E402
import controls    # noqa: E402
from PySide6.QtCore import QStandardPaths   # noqa: E402
from PySide6.QtGui import QImage   # noqa: E402

PICTURES, VIDEOS = QStandardPaths.StandardLocation.PicturesLocation, QStandardPaths.StandardLocation.MoviesLocation
bad = []


def say(ok, text):
    print("  ok  " if ok else " FAIL ", text, flush=True)
    if not ok:
        bad.append(text)


def cpu():
    r = resource.getrusage(resource.RUSAGE_SELF)
    return r.ru_utime + r.ru_stime


def look_in(film, sounds=True):
    """Plays a whole file: pictures, seconds, the longest gap between two pictures, and the loudest sound in dB."""
    import gi
    gi.require_version("Gst", "1.0")
    from gi.repository import Gst
    at, loud, sound = [], [-200.0], []
    pipe = Gst.parse_launch("filesrc name=f ! qtdemux name=d  d.video_0 ! queue ! decodebin ! identity name=i ! fakesink sync=false  "
                            + ("d.audio_0 ! queue ! decodebin ! audioconvert ! level name=level ! fakesink sync=false" if sounds else ""))
    pipe.get_by_name("f").set_property("location", str(film))

    def picture(_pad, info):
        if info.get_buffer().pts != Gst.CLOCK_TIME_NONE:
            at.append(info.get_buffer().pts / Gst.SECOND)
        return Gst.PadProbeReturn.OK
    pipe.get_by_name("i").get_static_pad("src").add_probe(Gst.PadProbeType.BUFFER, picture)
    pipe.set_state(Gst.State.PLAYING)
    end = time.time() + 10
    while time.time() < end:
        m = pipe.get_bus().timed_pop(Gst.SECOND)
        if m and m.type in (Gst.MessageType.EOS, Gst.MessageType.ERROR):
            if m.type == Gst.MessageType.ERROR:
                print("       playing:", m.parse_error()[0].message)
            break
        if m and m.type == Gst.MessageType.ELEMENT and m.get_structure().get_name() == "level":
            sound.append(1)
            loud.append(max(m.get_structure().get_value("peak")))
    pipe.set_state(Gst.State.NULL)
    at.sort()
    return len(at), (at[-1] if at else 0), max((b - a for a, b in zip(at, at[1:])), default=0), max(loud) if sound else None


def run(app, engine):
    studio = engine._context["studio"]
    told, frames = [], []
    studio.saved.connect(lambda t: told.append(("saved", t)))
    studio.failed.connect(lambda t: told.append(("failed", t)))

    def pump(s, until=lambda: False):
        end = time.time() + s
        while time.time() < end and not until():
            app.processEvents()
            time.sleep(0.002)

    def newest(where, ending):
        return max(Path(QStandardPaths.writableLocation(where)).glob("*" + ending), default=None, key=lambda p: p.stat().st_mtime)

    def light():
        """How light, and how sharp, the picture is now."""
        i = studio._picture().convertToFormat(QImage.Format.Format_Grayscale8).scaled(320, 180)
        b, w = bytes(i.constBits()), i.bytesPerLine()
        return sum(b) / len(b), sum(abs(b[n] - b[n + 1]) for n in range(len(b) - 1) if n % w < w - 1) / len(b)

    pump(3)
    say(bool(studio._cameras), "found: " + ", ".join(f"{c['name']} ({len(c['sizes'])} sizes)" for c in studio._cameras))
    if not studio._cameras:
        return 1
    kept = {c["key"]: c["value"] for c in controls.controls(studio._camera)}
    studio._sink.videoFrameChanged.connect(lambda f: frames.append((time.time(), str(f.pixelFormat()).split("_")[-1])))
    print("       microphones:", [m["label"] for m in studio.property("microphones")], "chosen:", studio.property("microphone"))
    try:
        steps(studio, pump, told, frames, newest, light)
    finally:
        for key, value in kept.items():
            if key != "focus" or not kept.get("autofocus"):
                controls.set_control(studio._camera, key, value)
        now = {c["key"]: c["value"] for c in controls.controls(studio._camera)}
        if kept.get("autofocus"):       # then the camera chooses the distance itself
            now.pop("focus", None), kept.pop("focus", None)
        say(now == kept, "the settings of the camera are as they were")
    print("FAIL:" if bad else "all right", len(bad) or "", flush=True)
    sys.stdout.flush()
    os._exit(1 if bad else 0)


def steps(studio, pump, told, frames, newest, light):
    print("Sizes")
    first = studio.property("size")
    for option in studio._size_options():
        if option["value"] != first and int(option["value"].split("x")[0]) not in (1920, 640):
            continue
        studio.chooseSize(option["value"])
        frames.clear()
        pump(8, lambda: frames)
        start = time.time() if frames else 0
        frames.clear()
        pump(2)
        say(len(frames) > 5 and not studio._problem and f"{studio._picture().width()}x{studio._picture().height()}" == option["value"],
            f"{option['label']}: {len(frames) / 2:.0f} pictures a second" + (f" ({frames[-1][1]})" if frames else "") + ("" if start else ", none in 8 seconds"))

    print("Photo, video and timelapse")
    for size in (first, "1920x1080"):
        studio.chooseSize(size)
        pump(2.5)
        studio.chooseMode("photo")
        told.clear()
        studio.press()
        pump(1)
        photo = newest(PICTURES, ".jpg")
        i = QImage(str(photo)) if photo else QImage()
        say(told[:1] and told[0][0] == "saved" and f"{i.width()}x{i.height()}" == size, f"photo {size}: {told[:1]}")
        studio.chooseMode("video")
        told.clear(), frames.clear()
        studio.press()
        wall, used = time.time(), cpu()
        pump(7)
        used, wall, sent = cpu() - used, time.time() - wall, len(frames)
        stop = time.time()
        studio.press()
        pump(30, lambda: studio.property("doing") == "")
        stop = time.time() - stop
        film = newest(VIDEOS, ".mp4")
        if not (told and told[-1][0] == "saved" and film):
            say(False, f"video {size}: {told}")
            continue
        pictures, seconds, gap, loud = look_in(film)
        say(pictures > 0.9 * sent and abs(seconds - wall) < 1 and gap < 0.5,
            f"video {size}: {sent / wall:.0f} pictures a second from the camera, {pictures / wall:.0f} in the file, {seconds:.1f} of {wall:.1f} s, longest gap "
            f"{gap:.2f} s, {used / wall:.1f} cores, saved in {stop:.1f} s, {film.stat().st_size * 8 / wall / 1e6:.0f} Mbit/s")
        say(loud is not None and loud > -100, f"sound: loudest {loud} dB")
    studio.chooseSize(first)
    pump(3)
    studio.chooseEvery(1)
    studio.chooseMode("timelapse")
    told.clear()
    studio.press()
    pump(6)
    studio.press()
    pump(30, lambda: studio.property("doing") == "")
    pictures = look_in(newest(VIDEOS, ".mp4"), False)[0]
    say(told and told[-1][0] == "saved" and pictures >= 6, f"timelapse: {pictures} pictures, {told[-1:]}")

    print("Settings of the camera")
    for c in list(studio._controls):
        print("      ", {k: c[k] for k in ("key", "value", "low", "high", "default", "active")})
    for key in ("brightness", "contrast", "saturation", "sharpness", "zoom"):
        c = next((c for c in studio._controls if c["key"] == key), None)
        if c is None:
            continue
        seen = []
        for value in (c["low"], c["high"]):
            studio.setControl(key, value)
            pump(1)
            real = next(x["value"] for x in controls.controls(studio._camera) if x["key"] == key)
            seen.append((real == value, *light()))
        studio.setControl(key, c["default"])
        say(seen[0][0] and seen[1][0], f"{key}: lowest light {seen[0][1]:.0f} detail {seen[0][2]:.1f}, highest light {seen[1][1]:.0f} detail {seen[1][2]:.1f}")
    if any(c["key"] == "autofocus" for c in studio._controls):
        studio.setControl("autofocus", 0)
        pump(1)
        focus = next(c for c in studio._controls if c["key"] == "focus")
        say(focus["active"], "without autofocus the distance can be set")
        seen = []
        for part in (0, 0.25, 0.5, 1):
            studio.setControl("focus", round(focus["low"] + part * (focus["high"] - focus["low"])))
            pump(1.5)
            seen.append(round(light()[1], 1))
        say(len(set(seen)) > 1, f"detail at four distances: {seen}")
        studio.setControl("autofocus", 1)
        pump(1)
        say(not next(c for c in studio._controls if c["key"] == "focus")["active"], "with autofocus it cannot")


camera.main(run=run)

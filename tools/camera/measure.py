"""How fluid recording is on this computer: records the pretend camera for some seconds and counts.

    python3 measure.py <lychee folder> <width>x<height> rgb|jpeg [seconds]

A real webcam sends JPEG above about 640 x 480, which has to be unpacked. The pretend camera itself costs a little too.
"""
import os
import resource
import sys
import time
from pathlib import Path

size, kind = tuple(int(n) for n in sys.argv[2].split("x")), sys.argv[3]
seconds = float(sys.argv[4]) if len(sys.argv) > 4 else 8
sys.argv = sys.argv[:2]
sys.path.insert(0, str(Path(__file__).resolve().parent))
from pretend import Pretend, camera   # noqa: E402
from PySide6.QtCore import QStandardPaths   # noqa: E402

Pretend.grain = True      # a real camera gives grain, which costs a lot more work
Pretend.jpeg = kind == "jpeg"
Pretend.plugged = [{"id": "/dev/pretend0", "name": "USB camera", "sizes": [size]}]


def cpu():
    r = resource.getrusage(resource.RUSAGE_SELF)
    return r.ru_utime + r.ru_stime


def written(film):
    """The pictures in the file."""
    import gi
    gi.require_version("Gst", "1.0")
    from gi.repository import Gst
    found = []
    pipe = Gst.parse_launch("filesrc name=f ! qtdemux ! video/x-h264 ! identity name=i ! fakesink sync=false")
    pipe.get_by_name("f").set_property("location", str(film))
    pipe.get_by_name("i").get_static_pad("src").add_probe(Gst.PadProbeType.BUFFER, lambda *_: (found.append(1), Gst.PadProbeReturn.OK)[1])
    pipe.set_state(Gst.State.PLAYING)
    pipe.get_bus().timed_pop_filtered(20 * Gst.SECOND, Gst.MessageType.EOS | Gst.MessageType.ERROR)
    pipe.set_state(Gst.State.NULL)
    return found


def run(app, engine):
    studio = engine._context["studio"]

    def pump(s, until=lambda: False):
        end = time.time() + s
        while time.time() < end and not until():
            app.processEvents()
            time.sleep(0.002)

    pump(2)
    source, sent, wall, used = studio._source, studio._source.step, time.time(), cpu()
    pump(3)
    view = (cpu() - used) / (time.time() - wall)
    studio.chooseMode("video")
    studio.press()
    sent, wall, used = source.step, time.time(), cpu()
    pump(seconds)
    record, fed = (cpu() - used) / (time.time() - wall), (source.step - sent) / (time.time() - wall)
    stop = time.time()
    studio.press()
    pump(30, lambda: studio.property("doing") == "")
    film = max(Path(QStandardPaths.writableLocation(QStandardPaths.StandardLocation.MoviesLocation)).glob("*.mp4"))
    kept = len(written(film)) / seconds
    print(f"{size[0]}x{size[1]} {kind}: only looking {view:.1f} cores; recording {record:.1f} cores, {fed:.0f} pictures a second sent, "
          f"{kept:.0f} in the file, saved {time.time() - stop:.1f} s after stopping, {film.stat().st_size * 8 / seconds / 1e6:.1f} Mbit/s", flush=True)
    os._exit(0)


camera.main(Pretend, run)

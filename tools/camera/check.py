"""Uses Camera Studio with a pretend mouse, keyboard and camera; run by tools/camera-test.sh.

    python3 check.py <lychee folder> <folder for the pictures> <part>
"""
import json
import os
import sys
import time
import traceback
from pathlib import Path

out, part = Path(sys.argv[2]), sys.argv[3]
sys.argv = [sys.argv[0], sys.argv[1], {"none": "none", "busy": "busy"}.get(part, "")]
sys.path.insert(0, str(Path(__file__).resolve().parent))
import pretend   # noqa: E402
from pretend import Pretend, camera, now   # noqa: E402
from PySide6.QtCore import QCoreApplication, QEvent, QPointF, QStandardPaths, Qt, QUrl   # noqa: E402
from PySide6.QtGui import QImage, QKeyEvent, QMouseEvent   # noqa: E402
from PySide6.QtMultimedia import QMediaPlayer   # noqa: E402

if part == "none":
    Pretend.plugged = []
if part.startswith("flat"):          # the real Source, with a test picture of GStreamer in the place of libcamera
    import pi_camera
    kernel = Path(os.environ["HOME"]) / "kernel"
    for n, name in enumerate(["pispbe-input", "rp1-cfe-csi2_ch0", "imx708", "dw9807 10-000c"][:4 if part == "flat" else 1]):
        (kernel / f"video{n}").mkdir(parents=True)
        (kernel / f"video{n}/name").write_text(name + "\n")
    pi_camera.DEVICES = kernel
    asked, put = [], []
    pi_camera._devices = lambda: asked.append(1) or [
        ("/base/axi/pcie@1000120000/rp1/i2c@88000/imx708@1a", "video/x-raw, format=(string)NV12, width=(int)[ 32, 4608, 2 ], height=(int)[ 32, 2592, 2 ]"),
        ("/base/axi/pcie@1000120000/rp1/i2c@80000/imx296@1a", "video/x-raw, format=(string)NV12, width=(int)[ 32, 1456, 2 ], height=(int)[ 32, 1088, 2 ]"),
        ("/base/axi/pcie@1000120000/rp1/usb@200000-1:1.0-045e:0772", "image/jpeg, width=(int)1920, height=(int)1080")]
    pi_camera.SOURCE = "videotestsrc name=camera is-live=true pattern=smpte75 ! identity name=\"{}\""
    pi_camera.put = lambda _element, name, value: put.append((name, value))
started = []
camera.subprocess = type("Pretend", (), {"Popen": lambda *a, **k: started.append(a[0]), "DEVNULL": None})
K = Qt.Key
failed = 0
where = QStandardPaths.StandardLocation
pictures, videos = (Path(QStandardPaths.writableLocation(w)) for w in (where.PicturesLocation, where.MoviesLocation))


def check(what, got, wanted=True):
    global failed
    ok = got == wanted
    failed += not ok
    print(("ok   " if ok else "FAIL ") + f"{part}: {what}" + ("" if ok else f": {got!r}, not {wanted!r}"), flush=True)


def walk(app, engine):
    win, studio = engine.rootObjects()[0], engine._context["studio"]
    said, wrong = [], []
    studio.saved.connect(said.append)
    studio.failed.connect(wrong.append)

    def pump(seconds=0.2, until=lambda: False):
        end = time.time() + seconds
        while time.time() < end and not until():
            app.processEvents()
            time.sleep(0.003)
        return until()

    def doing(what, seconds=20):
        return pump(seconds, lambda: studio.property("doing") == what)

    def key(k):
        for kind in (QEvent.Type.KeyPress, QEvent.Type.KeyRelease):
            QCoreApplication.sendEvent(win, QKeyEvent(kind, k, Qt.KeyboardModifier.NoModifier))
        pump(0.08)

    def item(name):
        todo = [win.contentItem()]
        while todo:
            i = todo.pop()
            if i.isVisible():
                if i.objectName() == name:
                    return i
                todo += i.childItems()

    def click(name, across=0.5):
        i = item(name)
        spot = i.mapToScene(QPointF(i.width() * across, i.height() / 2))
        b, none = Qt.MouseButton.LeftButton, Qt.MouseButton.NoButton
        QCoreApplication.sendEvent(win, QMouseEvent(QEvent.Type.MouseButtonPress, spot, win.mapToGlobal(spot), b, b, Qt.KeyboardModifier.NoModifier))
        QCoreApplication.sendEvent(win, QMouseEvent(QEvent.Type.MouseButtonRelease, spot, win.mapToGlobal(spot), b, none, Qt.KeyboardModifier.NoModifier))
        pump(0.15)

    def grab(name):
        win.grabWindow().save(str(out / f"camera-{part}{name}.png"))

    def film(path):
        """Length in seconds, and size, as a player sees it."""
        player = QMediaPlayer()
        player.setSource(QUrl.fromLocalFile(str(path)))
        pump(8, lambda: player.mediaStatus() in (QMediaPlayer.MediaStatus.LoadedMedia, QMediaPlayer.MediaStatus.InvalidMedia))
        size = player.metaData().value(player.metaData().Key.Resolution)
        return player.duration() / 1000, (size.width(), size.height()) if size else None

    if part == "none":
        pump(1)
        camera.ejected.empty_ports, searched = lambda: ["usb1-port1", "usb3-port2"], []
        camera.ejected.turn_off_and_on = lambda *ports: searched.append(ports) or time.sleep(0.5) or "gone"
        click("search")
        check("looking again: it says so", item("search").property("label"), "Searching…")
        click("search")
        pump(5, lambda: not studio.property("searching"))
        check("all empty ports once, and nothing found is told", (searched, [w[:20] for w in wrong], item("search").property("label")),
              ([("usb1-port1", "usb3-port2")], ["No USB camera found."], "Search again"))
        wrong.clear()
        check("it asks for a camera", item("nothing") is not None and item("again") is None)
        key(K.Key_Space)
        check("the button does nothing", (studio.property("doing"), wrong), ("", []))
        grab("")
        Pretend.plugged = [{"id": "/dev/pretend0", "name": "USB camera", "sizes": [(640, 480)]}]
        studio.refresh()
        pump(1)
        check("a camera that is plugged in is shown", item("nothing") is None and item("video") is not None)
        return
    if part == "busy":
        pump(1)
        check("a camera in use is told, with a button", item("nothing") is not None and item("again") is not None)
        grab("")
        pretend.MODE = ""
        click("again")
        pump(1)
        check("trying again shows it", item("nothing") is None)
        return

    if part == "flat-none":
        pump(0.5)
        check("nothing on the connector: libcamera is not started", (asked, item("nothing") is not None), ([], True))
        grab("")
        return

    pump(1.5)
    check("HD to begin with", studio.property("size"), "1280x720")

    if part == "photo":
        check("the keyboard starts on the button", win.activeFocusItem().objectName(), "shutter")
        key(K.Key_Space)
        photos = list(pictures.glob("*.jpg"))
        check("one photo in Pictures", len(photos), 1)
        photo = QImage(str(photos[0]))
        check("of the whole size", (photo.width(), photo.height()), (1280, 720))
        # the sun of the pretend camera is on the right; mirrored it would be on the left
        check("not mirrored", photo.pixelColor(960, 260).red() > photo.pixelColor(320, 260).red() + 20)
        check("it says so", len(said) == 1 and not wrong)
        grab("")
        click("last")
        check("the small picture opens it", started, [["xdg-open", str(photos[0])]])
        click("countdown", 0.5)
        check("self-timer of 3 seconds", studio.property("countdown"), 3)
        click("shutter")
        check("it counts down", (studio.property("doing"), studio.property("count")), ("countdown", 3))
        grab("-timer")
        click("shutter")
        pump(3.5)
        check("a second click cancels it", (studio.property("doing"), len(list(pictures.glob("*.jpg")))), ("", 1))
        click("shutter")
        pump(5, lambda: len(said) == 2)
        check("after three seconds there is a photo", len(list(pictures.glob("*.jpg"))), 2)
    elif part == "video":
        click("modes", 0.5)
        check("the mode Video", studio.property("mode"), "video")
        click("shutter")
        check("it records", studio.property("doing"), "video")
        pump(4)
        grab("")
        click("modes", 0.1)
        check("the mode is fixed meanwhile", studio.property("mode"), "video")
        click("shutter")
        check("it stops", doing(""))
        found = list(videos.glob("*.mp4"))
        check("one video in Videos", (len(found), len(said), wrong), (1, 1, []))
        length, size = film(found[0])
        check(f"it plays, about 4 seconds ({length:.1f}), of the whole size", (3.2 < length < 5.2, size), (True, (1280, 720)))
        click("shutter")
        pump(1.5)
        Pretend.plugged = []
        studio.refresh()
        doing("")
        check("a camera taken out: the video is kept", (len(list(videos.glob("*.mp4"))), item("nothing") is not None), (2, True))
    elif part == "flat":
        check("both modules by name, no USB camera of libcamera", [c["label"] for c in studio.property("cameras")], ["Camera Module 3", "Global Shutter Camera"])
        check("there is a picture", item("nothing") is None and not studio._picture().isNull())
        check("it focuses by itself from the start", ("af-mode", "continuous") in put)
        click("shutter")
        photo = QImage(str(next(pictures.glob("*.jpg"))))
        check("a photo of the whole size", (photo.width(), photo.height()), (1280, 720))
        # the bars: white, yellow, cyan, green, magenta, red, blue (75%)
        right = {0: (191, 191, 191), 1: (191, 191, 0), 3: (0, 191, 0), 5: (191, 0, 0), 6: (0, 0, 191)}
        colours = {n: photo.pixelColor(int((n + 0.5) * 1280 / 7), 200).getRgb()[:3] for n in right}
        check(f"the colours are right {colours}", all(abs(a - b) < 16 for n in right for a, b in zip(colours[n], right[n])))
        studio.chooseMode("video")
        for size in ("1920x1080", "1440x1080", "640x480"):
            studio.chooseSize(size)
            pump(1.5)
            click("shutter")
            pump(3)
            click("shutter")
            doing("")
            newest = max(videos.glob("*.mp4"), key=lambda p: p.stat().st_mtime_ns)
            length, got = film(newest)
            check(f"a video of {size} ({length:.1f} s)", (2 < length < 4.5, got, wrong), (True, tuple(int(n) for n in size.split("x")), []))
        studio.setControl("brightness", 20)
        studio.setControl("autofocus", 0)
        check("settings go to the camera", put[-3:], [("brightness", "0.2"), ("af-mode", "manual"), ("lens-position", "1.0")])
        check("then the distance can be set", next(c["active"] for c in studio.property("controls") if c["key"] == "focus"))
        del put[:]
        studio.chooseSize("1280x720")
        check("and stay with another size", ("brightness", "0.2") in put and ("af-mode", "manual") in put)
        grab("")
        studio.chooseCamera(studio.property("cameras")[1]["value"])
        pump(1.5)
        check("the other module, no larger than it can", ([s["value"] for s in studio.property("sizes")], item("nothing") is None), (["1440x1080", "1280x720", "640x480"], True))
        works, pi_camera.SOURCE = pi_camera.SOURCE, "filesrc name=camera location=/nothing ! identity name=\"{}\""
        studio.again()
        pump(1.5)
        check("a camera in use is told, with a button", item("nothing") is not None and item("again") is not None)
        pi_camera.SOURCE = works
        click("again")
        pump(1.5)
        check("trying again shows it", item("nothing") is None)
    elif part == "sound":
        names = [m["label"] for m in studio.property("microphones")]
        check("the microphone is there, what a speaker plays is not", names, ["Pretend microphone"])
        studio.chooseMode("video")
        for microphone, wanted in (("", True), ("none", False)):
            studio.chooseMicrophone(microphone)
            click("shutter")
            pump(2.5)
            click("shutter")
            doing("")
            newest = max(videos.glob("*.mp4"), key=lambda p: p.stat().st_mtime_ns)
            player = QMediaPlayer()
            player.setSource(QUrl.fromLocalFile(str(newest)))
            pump(8, lambda: player.mediaStatus() == QMediaPlayer.MediaStatus.LoadedMedia)
            check("a video with sound" if wanted else "and one without", (player.hasAudio(), player.hasVideo(), wrong), (wanted, True, []))
    elif part == "timelapse":
        click("modes", 0.9)
        studio.chooseEvery(1)
        click("shutter")
        pump(6.3)
        grab("")
        folders = [p for p in videos.iterdir() if p.is_dir()]
        check("the photos are in a folder meanwhile", len(folders) == 1 and 6 <= len(list(folders[0].glob("*.jpg"))) <= 8)
        photos = studio.property("shots")
        click("shutter")
        check("it stops", doing(""))
        found = list(videos.iterdir())
        check("only the video stays", ([p.suffix for p in found], wrong), ([".mp4"], []))
        length, size = film(found[0])
        check(f"{photos} photos at 5 a second ({length:.1f} s)", (abs(length - photos / 5) < 0.45, size), (True, (1280, 720)))
        studio._lasts = 2
        click("shutter")
        check("it stops by itself", pump(9, lambda: len(said) == 2))
        check("the hint counts right", (studio.filmSeconds(5, 3600), studio.filmSeconds(60, 600)), (29, 2))
        click("shutter")
        pump(0.2)
        click("shutter")
        check("one photo is too short, and is kept", (doing(""), len(wrong), len(list(videos.glob("*/*.jpg")))), (True, 1, 1))
    elif part == "full":
        camera.space = lambda _path: 400_000_000
        studio.chooseMode("video")
        click("shutter")
        check("too little space: it does not start", (studio.property("doing"), len(wrong)), ("", 1))
        camera.space = lambda _path: 600_000_000
        click("shutter")
        pump(1.5)
        camera.space = lambda _path: 100_000_000
        doing("", 6)
        check("almost full: it stops and keeps the video", (len(wrong), len(said), len(list(videos.glob("*.mp4")))), (2, 1, 1))
        camera.space = lambda _path: 600_000_000
        sys.modules["recorder"].ENCODE = "nosuchpart name={} ! mux. "
        click("shutter")
        check("a part that is missing: told, and nothing hangs", (doing("", 5), len(wrong)), (True, 3))
    elif part == "close":
        studio.chooseMode("video")
        click("shutter")
        pump(2)
        win.close()
        closed = pump(8, lambda: not win.isVisible())
        check("closing saves the video first", (closed, len(said), len(list(videos.glob("*.mp4")))), (True, 1, 1))
        return
    elif part == "keys":
        order = []
        for _n in range(32):
            key(K.Key_Tab)
            order.append(win.activeFocusItem().objectName())
        check("Tab reaches everything", {"modes", "shutter", "camera", "size", "mirror", "countdown", "control-brightness",
                                         "control-zoom", "control-autofocus", "reset", "helpButton"} - set(order), set())
        item("modes").forceActiveFocus()
        key(K.Key_Right)
        key(K.Key_Right)
        check("the arrow keys choose the mode", studio.property("mode"), "timelapse")
        item("size").forceActiveFocus()
        key(K.Key_Space)
        pump(0.3)
        key(K.Key_Down)
        key(K.Key_Return)
        pump(0.6)
        check("another size with the keyboard", studio.property("size"), "640x480")
        item("control-brightness").forceActiveFocus()
        before = item("control-brightness")
        key(K.Key_Right)
        key(K.Key_Right)
        check("a slider sets the camera and stays", (now["brightness"] > 140, win.activeFocusItem() == before), (True, True))
        check("no distance while it focuses by itself", item("control-focus") is None)
        item("control-autofocus").forceActiveFocus()
        key(K.Key_Space)
        check("without it there is", item("control-focus") is not None)
        item("reset").forceActiveFocus()
        key(K.Key_Space)
        check("back to normal", (now["brightness"], now["autofocus"]), (133, 1))
        click("mirror")
        kept = json.loads(camera.SETTINGS.read_text())
        check("the choices are kept", (kept["mode"], kept["mirror"], kept["sizes"]), ("timelapse", False, {"USB camera": [640, 480]}))
    else:            # only a look: dark, largest, small, or a language
        if part == "small":
            win.resize(840, 540)
        for mode in camera.MODES:
            studio.chooseMode(mode)
            pump(0.5)
            grab("-" + mode)
        check("pictures", True)


def run(app, engine):
    try:
        walk(app, engine)
    except Exception:
        traceback.print_exc()
        print(f"FAIL {part}: stopped halfway")
    sys.stdout.flush()
    os._exit(1 if failed else 0)


camera.main(camera.Source if part.startswith("flat") else Pretend, run)

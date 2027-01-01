"""Uses Photos with pretend photos, mouse and keyboard; run by tools/photos-test.sh.

    python3 check.py <lychee folder> <folder for the pictures> <part>
"""
import json
import os
import shutil
import subprocess
import sys
import time
import traceback
from pathlib import Path

out, part = Path(sys.argv[2]), sys.argv[3]
code = Path(sys.argv[1]).resolve()
sys.argv = [sys.argv[0], sys.argv[1]]
sys.path.insert(0, str(Path(__file__).resolve().parent))
import pretend   # noqa: E402
sys.argv = [str(code / "apps/photos/photos.py")]
from PIL import Image   # noqa: E402
from PySide6.QtCore import QCoreApplication, QEvent, QObject, QPointF, Qt   # noqa: E402
from PySide6.QtGui import QImage, QKeyEvent, QMouseEvent   # noqa: E402

if pretend.real_home():
    sys.exit("FAIL only with a HOME of its own, in /tmp")
import edit   # noqa: E402
import library   # noqa: E402
import reading   # noqa: E402
from library import CHOICES, INDEX, PICTURES, SMALL, VIDEOS   # noqa: E402

K, failed = Qt.Key, 0


def check(what, got, wanted=True):
    global failed
    ok = got == wanted
    failed += not ok
    print(("ok   " if ok else "FAIL ") + f"{part}: {what}" + ("" if ok else f": {got!r}, not {wanted!r}"), flush=True)


def near(a, b, by=12):
    return all(abs(x - y) <= by for x, y in zip(a, b))


def scan(folders):
    done = subprocess.run([sys.executable, "-B", str(code / "apps/photos/scan.py"), str(INDEX), str(SMALL), json.dumps(folders)], capture_output=True, text=True)
    return done.stdout.split() or done.stderr


# ---- without a window ------------------------------------------------------------------

def quarters(path, size=(400, 200), **more):
    """Red, green, blue and white, so you see which way it is turned."""
    im = Image.new("RGB", size, "white")
    w, h = size[0] // 2, size[1] // 2
    im.paste((200, 30, 30), (0, 0, w, h))
    im.paste((30, 170, 30), (w, 0, 2 * w, h))
    im.paste((30, 30, 200), (0, h, w, 2 * h))
    im.save(path, quality=95, **more)
    return path


def corners(path):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    return "".join(max({"r": (200, 30, 30), "g": (30, 170, 30), "b": (30, 30, 200), "w": (255, 255, 255)}.items(),
                       key=lambda c: -sum(abs(a - b) for a, b in zip(c[1], im.getpixel(p))))[0] for p in ((w // 8, h // 8), (w * 7 // 8, h // 8), (w // 8, h * 7 // 8), (w * 7 // 8, h * 7 // 8)))


def editing():
    PICTURES.mkdir(parents=True)
    notes = Image.Exif()
    notes[0x0112], notes[0x010F] = 1, "Pretend"
    notes.get_ifd(0x8769)[0x9003] = "2025:07:12 14:03:22"
    notes.get_ifd(0x8825)[1] = "N"
    a = quarters(PICTURES / "a.jpg", exif=notes)
    first = a.read_bytes()
    plain = edit.clean({})
    check("turning right", corners(edit.save(a, edit.turned(plain))), "brwg")
    check("the original is kept as it was", edit.original(a).read_bytes() == first)
    check("the size is turned too", Image.open(a).size, (200, 400))
    check("what the camera wrote is kept", (reading.info(a)[0], Image.open(a).getexif().get(0x010F), dict(Image.open(a).getexif().get_ifd(0x8825)).get(1)), ("2025-07-12T14:03:22", "Pretend", "N"))
    check("mirrored after turning, as you see it", corners(edit.save(a, edit.mirrored(edit.turned(plain)))), "rbgw")
    check("again from the first original", edit.original(a).read_bytes() == first)
    check("it remembers what was changed", edit.earlier(a) == edit.clean(edit.mirrored(edit.turned(plain))))
    crop = dict(plain, crop=[0.5, 0.0, 0.5, 0.5])
    edit.save(a, crop)
    check("cropped to one quarter", (Image.open(a).size, corners(a)), ((200, 100), "gggg"))
    check("the frame turns along with the photo", corners(edit.save(a, edit.turned(crop))), "gggg")
    check("four quarters are none", edit.turned(edit.turned(edit.turned(edit.turned(crop))))["crop"], [0.5, 0.0, 0.5, 0.5])
    im = edit.shaped(Image.new("RGB", (400, 200), (90, 120, 60)), dict(plain, angle=12.0))
    check("straightening shows no empty corners", (im.size, all(near(im.getpixel(p), (90, 120, 60)) for p in ((0, 0), (399, 0), (0, 199), (399, 199)))), ((400, 200), True))
    level = Image.new("RGB", (400, 200), "white")
    level.paste("black", (0, 100, 400, 200))
    im = edit.shaped(level, dict(plain, angle=5.0))
    check("to the right is clockwise", (im.getpixel((20, 100)), im.getpixel((380, 100))) == ((0, 0, 0), (255, 255, 255)) or (im.getpixel((20, 100)), im.getpixel((380, 100))))
    grey = Image.new("RGB", (9, 9), (120, 120, 120))
    values = {k: edit.lit(grey, dict(plain, **{k: v})).getpixel((4, 4)) for k, v in (("light", 0.5), ("contrast", 1.0), ("colour", -1.0), ("warmth", 1.0))}
    check("lighter is lighter, warm is more red than blue, grey stays grey", (values["light"][0] > 145, values["warmth"][0] > 135 > 105 > values["warmth"][2], near(values["colour"], (120, 120, 120), 2)), (True, True, True))
    check("no colour is grey", len(set(edit.lit(Image.new("RGB", (9, 9), (200, 40, 90)), dict(plain, colour=-1.0)).getpixel((4, 4)))) == 1)
    check("nothing changed is the same file", edit.lit(grey, plain) is grey)
    check("back to the original", (edit.restore(a).read_bytes() == first, (PICTURES / ".originals").exists()), (True, False))
    turned = quarters(PICTURES / "phone.jpg", exif=Image.Exif())
    held = Image.Exif()
    held[0x0112] = 6
    quarters(turned, exif=held)
    check("a phone held upright", (corners(edit.save(turned, dict(plain, light=0.01))), reading.info(turned)[1:3]), ("brwg", [200, 400]))
    png = PICTURES / "see-through.png"
    Image.new("RGBA", (60, 40), (10, 20, 200, 0)).save(png)
    edit.save(png, dict(plain, light=0.3), "2024-01-02T03:04:05")
    check("a PNG stays see-through, and keeps its date", (Image.open(png).mode, Image.open(png).getpixel((5, 5))[3], reading.info(png)[0]), ("RGBA", 0, "2024-01-02T03:04:05"))
    for mode in ("L", "P", "CMYK", "1", "I;16"):
        p = PICTURES / f"mode{mode.replace(';', '')}.{'jpg' if mode in ('L', 'CMYK') else 'png'}"
        Image.new("L", (50, 30), 100).convert({"I;16": "I"}.get(mode, mode)).save(p)
        check(f"a photo of the kind {mode}", edit.save(p, dict(plain, turn=1)) == p and Image.open(p).size, (30, 50))
    heic = PICTURES / "IMG_1.HEIC"
    if QImage(str(quarters(PICTURES / "for-heic.png"))).save(str(heic), "heif"):
        new = edit.save(heic, edit.turned(plain))
        check("a HEIC becomes a JPEG, the original is kept", (new.name, corners(new), heic.exists(), edit.original(new).name), ("IMG_1.jpg", "brwg", False, "IMG_1.HEIC"))
        check("and comes back", (edit.restore(new).name, heic.exists(), new.exists()), ("IMG_1.HEIC", True, False))
    else:
        check("a HEIC can be made here", False)
    broken = PICTURES / "broken.jpg"
    broken.write_bytes(first[:300])
    before = broken.read_bytes()
    try:
        edit.save(broken, dict(plain, turn=1))
        check("a broken photo is told", False)
    except Exception:
        check("a broken photo stays as it is", (broken.read_bytes() == before, list(PICTURES.glob(".*.part"))), (True, []))
    replace, edit.os.replace = os.replace, lambda *_: (_ for _ in ()).throw(OSError("full"))
    try:
        edit.save(a, dict(plain, turn=1))
    except OSError:
        pass
    edit.os.replace = replace
    check("when saving fails the photo is still there", (a.read_bytes() == first, edit.original(a)), (True, None))


def finding():
    pretend.photo(PICTURES / "Strand.jpg", 1, "2025:07:12 14:03:22")
    pretend.photo(PICTURES / "Café/IMG_1234.jpg", 2, "2024:12:01 10:00:00")
    pretend.photo(PICTURES / "Screenshot-20230304-101112.png", 3)
    pretend.photo(PICTURES / ".hidden/No.jpg", 4)
    pretend.photo(VIDEOS / "Timelapse/000001.jpg", 5)
    pretend.film(VIDEOS / "Film.mp4", 3)
    (PICTURES / "broken.jpg").write_bytes(b"no photo")
    (PICTURES / "empty.jpg").write_bytes(b"")
    (PICTURES / "notes.txt").write_text("no")
    lib = library.Library()
    check("it says what it does", scan(lib.wanted()), ["done"])
    lib.load()
    names = [Path(r[0]).name for r in lib.photos]
    check("photos and videos, no hidden, empty or timelapse photos", sorted(names), sorted(["Strand.jpg", "IMG_1234.jpg", "Screenshot-20230304-101112.png", "Film.mp4", "broken.jpg"]))
    dates = {Path(r[0]).name: r[3] for r in lib.photos}
    check("the date of the camera, or of the name", (dates["Strand.jpg"], dates["Screenshot-20230304-101112.png"]), ("2025-07-12T14:03:22", "2023-03-04T10:11:12"))
    row = next(r for r in lib.photos if r[0].endswith(".mp4"))
    check("how long a video is", 2.7 < row[6] < 3.3)
    look = lambda q: sorted(Path(r[0]).stem for r in lib.show("all", q))    # noqa: E731
    check("searching", (look("juli 2025"), look("july 2025"), look("12 july"), look("cafe"), look("2024-12"), look("nothing")), (["Strand"], ["Strand"], ["Strand"], ["IMG_1234"], ["IMG_1234"], []))
    strand, cafe = str(PICTURES / "Strand.jpg"), str(PICTURES / "Café/IMG_1234.jpg")
    key = lib.new_album("Zomer")
    lib.album(key)["photos"][strand] = None
    lib.favourites[cafe] = None
    lib.save()
    check("an album is found too", look("zomer"), ["Strand"])
    (PICTURES / "2025").mkdir()
    os.rename(strand, PICTURES / "2025/Zee.jpg")
    os.rename(PICTURES / "Café", PICTURES / "Bar")
    scan(lib.wanted())
    again = library.Library()
    check("the list is there before it looked", len(again.photos), 5)
    lib.load()
    check("moved photos stay in the album and the favourites", (list(lib.album(key)["photos"]), list(lib.favourites)), ([str(PICTURES / "2025/Zee.jpg")], [str(PICTURES / "Bar/IMG_1234.jpg")]))
    check("and that is saved", json.loads(CHOICES.read_text())["favourites"], [str(PICTURES / "Bar/IMG_1234.jpg")])
    CHOICES.write_text('{"folders": 3, "favourites": [1, "x"], "albums": [{"id": 1}, 5, {"id": 2, "name": "Ok", "photos": null}]}')
    check("broken choices are left out", (library.Library().folders, [a["name"] for a in library.Library().albums]), ([], ["Ok"]))


def bringing():
    card = Path.home() / "card"
    pretend.photo(card / "DCIM/100/IMG_1.jpg", 1, "2025:07:12 14:03:22")
    pretend.photo(card / "DCIM/100/IMG_2.jpg", 2, "2025:08:01 10:00:00")
    pretend.photo(card / "DCIM/101/IMG_1.jpg", 3, "2025:07:20 10:00:00")
    shutil.copy(card / "DCIM/100/IMG_2.jpg", card / "DCIM/101/copy.jpg")
    pretend.photo(card / ".thumbnails/no.jpg", 4)
    pretend.film(card / "DCIM/VID_20250713_101010.mp4", 2)
    PICTURES.mkdir()
    shutil.copy(card / "DCIM/100/IMG_1.jpg", PICTURES / "Mine.jpg")
    edit.save(PICTURES / "Mine.jpg", {"turn": 1})

    def run(go):
        p = subprocess.run([sys.executable, "-B", str(code / "apps/photos/bring.py"), card.as_uri(), str(PICTURES), json.dumps([str(PICTURES), str(VIDEOS)])], input=go, capture_output=True, text=True)
        return [json.loads(line) for line in p.stdout.splitlines()] or p.stderr
    looked = run("")
    check("new ones, without a double and one that was edited here", (looked[0]["new"], looked[0]["known"]), (3, 2))
    check("only looking copies nothing", sorted(p.name for p in PICTURES.iterdir()), [".originals", "Mine.jpg"])
    told = run("go\n")
    check("it counts", (told[1], told[-1]), ({"copied": 1}, {"done": 3, "failed": 0}))
    check("in a folder for each month", sorted(str(p.relative_to(PICTURES)) for p in (PICTURES / "2025").rglob("*.*")),
          ["2025/2025-07/IMG_1.jpg", "2025/2025-07/VID_20250713_101010.mp4", "2025/2025-08/IMG_2.jpg"])
    check("nothing half is left", list(PICTURES.glob(".*part*")), [])
    check("a second time there is nothing new", (run("go\n")[0]["new"], run("go\n")[-1]), (0, {"done": 0, "failed": 0}))
    check("the card is as it was", len(list(card.rglob("*.*g"))), 5)
    pretend.photo(card / "DCIM/102/IMG_1.jpg", 9, "2025:07:29 10:00:00")
    run("go\n")
    check("the same name gets a number", (PICTURES / "2025/2025-07/IMG_1 2.jpg").exists())
    shutil.rmtree(card)
    check("a card that is away", run("go\n"), [{"error": "away"}])


# ---- the window --------------------------------------------------------------------------

def walk(app, engine):
    win, ctx = engine.rootObjects()[0], engine._context
    photos, editor, bring = ctx["photos"], ctx["editor"], ctx["bring"]
    said, wrong = [], []
    for o in (photos, bring):
        o.said.connect(said.append)
        o.failed.connect(wrong.append)
    editor.failed.connect(wrong.append)

    def pump(seconds=0.2, until=lambda: False):
        end = time.time() + seconds
        while time.time() < end and not until():
            app.processEvents()
            time.sleep(0.002)
        return until()

    def key(k, keys=Qt.KeyboardModifier.NoModifier, text=""):
        for kind in (QEvent.Type.KeyPress, QEvent.Type.KeyRelease):
            QCoreApplication.sendEvent(win, QKeyEvent(kind, k, keys, text))
        pump(0.06)

    def write(text):
        for c in text:
            key(0, text=c)

    def item(name):
        todo = [win.contentItem()]
        while todo:
            i = todo.pop()
            if i.isVisible():
                if i.objectName() == name:
                    return i
                todo += i.childItems()

    def mouse(kind, spot, down=True, keys=Qt.KeyboardModifier.NoModifier, b=Qt.MouseButton.LeftButton):
        none = Qt.MouseButton.NoButton
        QCoreApplication.sendEvent(win, QMouseEvent(kind, spot, win.mapToGlobal(spot), none if kind == QEvent.Type.MouseMove else b, b if down else none, keys))

    def spot(name, across=0.5, down=0.5):
        i = item(name)
        if i is None:
            raise LookupError(f"{name} is not in sight")
        return i.mapToScene(QPointF(i.width() * across, i.height() * down))

    def click(name, across=0.5, down=0.5, keys=Qt.KeyboardModifier.NoModifier):
        p = spot(name, across, down)
        mouse(QEvent.Type.MouseButtonPress, p, True, keys)
        mouse(QEvent.Type.MouseButtonRelease, p, False, keys)
        pump(0.15)

    def right(name, across=0.5, down=0.5):
        p = spot(name, across, down)
        mouse(QEvent.Type.MouseButtonPress, p, True, b=Qt.MouseButton.RightButton)
        mouse(QEvent.Type.MouseButtonRelease, p, False, b=Qt.MouseButton.RightButton)
        pump(0.2)

    def hold(name):                      # a finger that stays
        p = spot(name)
        mouse(QEvent.Type.MouseButtonPress, p)
        pump(1.2)
        mouse(QEvent.Type.MouseButtonRelease, p, False)
        pump(0.2)

    def menu():
        """The names of what the menu offers, or None when there is none."""
        top = win.contentItem()
        while top.parentItem():
            top = top.parentItem()
        sheet = next((i for i in top.childItems() if i.objectName() == "photoMenu" and i.isVisible()), None)
        if sheet is None:
            return None
        todo, found = [sheet], []
        while todo:
            i = todo.pop(0)
            if i.objectName().startswith("menu-"):
                found.append((i.mapToScene(QPointF(0, 0)).y(), i.objectName()[5:]))
            todo += i.childItems()
        return [n for _y, n in sorted(found)]

    def entry(name):
        """Clicks in the menu, which lies over the window."""
        top = win.contentItem()
        while top.parentItem():
            top = top.parentItem()
        todo = [top]
        while todo:
            i = todo.pop()
            if i.objectName() == "menu-" + name and i.isVisible():
                p = i.mapToScene(QPointF(i.width() / 2, i.height() / 2))
                mouse(QEvent.Type.MouseButtonPress, p)
                mouse(QEvent.Type.MouseButtonRelease, p, False)
                pump(0.4)
                return
            todo += i.childItems()
        raise LookupError(f"no {name} in the menu")

    def grab(name):
        win.grabWindow().save(str(out / f"photos-{part}{name}.png"))

    def ready():
        return not photos.property("scanning") and photos.property("count") > 0

    def drawn(count=1):
        """The small pictures in sight are there."""
        return pump(20, lambda: sum(1 for i in range(count) if photos.at(i).get("small")) == count)

    def deleting():
        trash = Path.home() / ".local/share/Trash"
        trashed = lambda: sorted(p.name for p in (trash / "files").iterdir()) if (trash / "files").is_dir() else []    # noqa: E731
        path = lambda i: photos.at(i)["path"]       # noqa: E731
        albums = lambda: [list(a["photos"]) for a in photos._library.albums]       # noqa: E731
        shift = Qt.KeyboardModifier.ShiftModifier
        drawn(8)

        # ---- the menu
        first = path(0)
        right("photo0")
        check("a right-click gives a menu, and does not open the photo", (menu(), item("viewer")),
              (["open", "favourite", "album", "edit", "files", "choose", "delete"], None))
        pump(0.2)
        grab("-menu")
        key(K.Key_Escape)
        check("Escape closes it", menu(), None)
        hold("photo0")
        check("a long press too, and chooses nothing", (menu() is not None, photos.property("chosen")), (True, 0))
        click("chooseNone") if item("chooseNone") else key(K.Key_Escape)
        item("page-all").forceActiveFocus()
        grid = item("grid").parentItem()
        grid.forceActiveFocus()
        key(K.Key_Right)
        key(K.Key_Menu)
        check("the Menu key, on the photo the keyboard is on", menu() is not None)
        key(K.Key_Return)
        check("and its first line is ready: it opens", item("viewer") is not None and item("viewer").property("index"), 1)
        key(K.Key_F10, shift)
        check("Shift+F10 on the photo shown large", menu(), ["favourite", "album", "edit", "files", "delete"])
        key(K.Key_Down)
        key(K.Key_Up)
        key(K.Key_Return)
        check("the arrows and Return choose: a favourite", path(1) in photos._library.favourites)
        right("large")
        check("a right-click on the photo too", menu(), ["favourite", "album", "edit", "files", "delete"])
        entry("album")
        key(K.Key_Return)
        pump(0.3)
        write("Summer")
        key(K.Key_Return)
        pump(0.3)
        check("add to an album from the menu", albums(), [[path(1)]])
        click("back")
        pump(0.3)
        click("page-album:1")
        right("photo0")
        check("in an album you can take it out", "takeOut" in (menu() or []))
        entry("takeOut")
        check("and it is out, the file stays", (albums(), os.path.exists(first)), ([[]], True))
        click("page-all")

        # ---- one photo away and back
        second = path(1)
        data = Path(second).read_bytes()
        photos.addToAlbum("1", 1)
        right("photo1")
        entry("delete")
        check("delete in the menu asks first", item("ask") is not None and os.path.exists(second))
        click("askYes")
        pump(0.4)
        check("then it is in the Wastebasket", (os.path.exists(second), count(), trashed()), (False, 30, [Path(second).name]))
        check("out of the album and the favourites", (albums(), list(photos._library.favourites)), ([[]], []))
        check("the message offers Undo", item("toastAction") is not None)
        grab("-undo")
        click("toastAction")
        pump(0.5)
        check("and it is back as it was", (Path(second).read_bytes() == data, count(), path(1), trashed(), list((trash / "info").iterdir())), (True, 31, second, [], []))
        check("with its heart and in its album", (albums(), list(photos._library.favourites)), ([[second]], [second]))
        check("and that is saved", (json.loads(CHOICES.read_text())["favourites"], json.loads(CHOICES.read_text())["albums"][0]["photos"]), ([second], [second]))

        # ---- an edited photo: the original goes and comes with it
        hills = str(PICTURES / "Hills.jpg")
        before = Path(hills).read_bytes()
        edit.save(hills, {"turn": 1})
        photos.edited(hills, hills)
        now = Path(hills).read_bytes()
        win.look(photos.indexOf(hills))
        pump(0.5)
        click("trash")
        click("askYes")
        pump(0.4)
        check("the button with its name: the edited photo and its original are away", (os.path.exists(hills), edit.original(hills), len(trashed())), (False, None, 2))
        grab("-viewer-undo")
        key(K.Key_Z, Qt.KeyboardModifier.ControlModifier)
        pump(0.5)
        check("Ctrl+Z brings both back", (Path(hills).read_bytes() == now, edit.original(hills).read_bytes() == before, trashed()), (True, True, []))
        key(K.Key_Escape)
        pump(0.3)

        # ---- several at once
        three = [path(i) for i in (0, 2, 3)]
        click("photo0", keys=Qt.KeyboardModifier.ControlModifier)
        click("photo2", keys=Qt.KeyboardModifier.ControlModifier)
        click("photo3", keys=Qt.KeyboardModifier.ControlModifier)
        right("photo2")
        check("on one of the chosen ones the menu is about all", menu(), ["favourite", "album", "none", "delete"])
        key(K.Key_Escape)
        right("photo5")
        check("on another one about that one alone", menu(), ["open", "favourite", "album", "edit", "files", "choose", "delete"])
        key(K.Key_Escape)
        pump(0.2)
        grab("-several")
        click("chosenTrash")
        check("the button below asks", item("ask") is not None)
        click("askYes")
        pump(0.4)
        check("three are away", ([os.path.exists(p) for p in three], count()), ([False] * 3, 28))
        taken = Path(three[0])
        taken.write_bytes(b"another file with that name")
        click("toastAction")
        pump(0.5)
        check("all three are back", ([os.path.exists(p) for p in three], trashed()), ([True] * 3, []))
        check("never over another file: it gets a number", (taken.read_bytes(), taken.with_name(f"{taken.stem} 2{taken.suffix}").exists()), (b"another file with that name", True))
        grid.forceActiveFocus()
        pump(0.2)
        key(K.Key_Delete)
        check("the Delete key in the grid", item("ask") is not None)
        key(K.Key_Escape)
        check("Escape: nothing is chosen or gone", (photos.property("chosen"), trashed()), (0, []))

        # ---- a drive without a Wastebasket
        from gi.repository import Gio, GLib
        import wastebasket

        def refuse(_path):
            raise GLib.Error.new_literal(Gio.io_error_quark(), "no", Gio.IOErrorEnum.NOT_SUPPORTED)
        real, wastebasket.put = wastebasket.put, refuse
        kept = path(4)
        photos.trash(4)
        pump(0.3)
        wastebasket.put = real
        check("a drive without one: told, kept, and nothing to undo", (wrong == [], os.path.exists(kept), item("toastAction")), (True, True, None))

        # ---- a video
        film = str(next(VIDEOS.glob("*.mp4")))
        win.look(photos.indexOf(film))
        pump(2)
        right("filmArea")
        check("a right-click on a video", menu(), ["favourite", "album", "files", "delete"])
        key(K.Key_Escape)
        check("and the video is still shown", item("viewer") is not None)
        check("no complaints", wrong, [])

    count = lambda: photos.property("count")       # noqa: E731
    names = lambda: [Path(photos.at(i)["path"]).stem for i in range(count())]       # noqa: E731

    if part == "empty":
        pump(3, lambda: not photos.property("scanning"))
        check("nothing yet: it says where photos come from", item("nothing") is not None)
        grab("")
        pretend.photo(PICTURES / "New.jpg", 3, "2026:01:02 10:00:00")
        check("a new photo comes by itself", pump(12, lambda: count() == 1))
        return

    if part == "open":
        check("it opens the photo from the command line", (Path(item("viewer").property("path")).name, photos.property("page")), ("c.jpg", "outside"))
        key(K.Key_Right)
        check("the next one of that folder", Path(item("viewer").property("path")).name, "d.jpg")
        check("no favourites outside the library", item("favourite"), None)
        key(K.Key_Escape)
        pump(0.3)
        check("then the photos of that folder", (names(), item("viewer")), (["a", "b", "c", "d"], None))
        check("a photo of the library opens between all others", (photos.open([str(PICTURES / "Boat.jpg")]) >= 0, photos.property("page")), (True, "all"))
        return

    check("it finds the photos", pump(40, ready) and count(), {"many": 6000}.get(part, 31))

    if part == "deleting":
        deleting()
        return

    if part == "window":
        check("newest first, months above them", ([g["title"] for g in photos.property("groups")], names()[0]), (["December 2026", "November 2026", "October 2026", "September 2026"], "Beach"))
        check("small pictures", drawn(12))
        pump(0.5)
        grab("")
        key(K.Key_Right)
        key(K.Key_Return)
        view = item("viewer")
        check("the keyboard opens the second", view is not None and view.property("index"), 1)
        check("the photo is shown", pump(5, lambda: item("large").property("paintedWidth") > 100))
        grab("-viewer")
        key(K.Key_Right)
        click("favourite")
        path = view.property("path")
        check("a favourite", path in photos._library.favourites and photos.at(2)["favourite"])
        click("about")
        check("what there is to know", [f[0] for f in photos.about(2)][:3], ["Name", "Date", "Camera"])
        grab("-about")
        click("toAlbum")
        key(K.Key_Return)
        pump(0.3)
        write("Summer")
        key(K.Key_Return)
        pump(0.2)
        check("in a new album", [(a["name"], list(a["photos"])) for a in photos._library.albums], [("Summer", [path])])
        gone = view.property("path")
        key(K.Key_Delete)
        check("deleting asks first", item("ask") is not None and os.path.exists(gone))
        key(K.Key_Escape)
        check("Escape: nothing happens", (item("ask"), os.path.exists(gone)), (None, True))
        view.forceActiveFocus()
        key(K.Key_Delete)
        key(K.Key_Return)
        pump(0.4)
        check("then it is in the Wastebasket, and the next one is shown", (os.path.exists(gone), count(), view.property("index"), list(photos._library.favourites)), (False, 30, 2, []))
        check("in the real one of this HOME", any((Path.home() / ".local/share/Trash/files").iterdir()))
        for _n in range(8):
            if not view.property("path").endswith("mp4"):
                key(K.Key_Right)
        pump(2.5)
        player = next(o for o in win.findChildren(QObject, "player"))
        check("a video plays", player.property("position") > 1000)
        grab("-video")
        key(K.Key_Escape)
        pump(0.3)
        check("back on the photo you looked at", (item("viewer"), win.activeFocusItem().property("current") if win.activeFocusItem() else None), (None, photos.indexOf(str(next(VIDEOS.glob("*.mp4"))))))
        click("page-album:1")
        check("the album is empty after deleting", (count(), item("nothing") is not None), (0, True))
        click("page-videos")
        check("the videos", count(), 1)
        click("page-all")
        click("photo1", keys=Qt.KeyboardModifier.ControlModifier)
        click("photo3", keys=Qt.KeyboardModifier.ShiftModifier)
        check("choosing three", photos.property("chosen"), 3)
        pump(0.3)
        grab("-chosen")
        click("chosenFavourite")
        click("page-favourites")
        check("are the favourites", count(), 3)
        click("photo0")
        click("favourite")
        check("a heart off: it stays while you look", (count(), item("viewer") is not None), (3, True))
        click("back")
        pump(0.3)
        check("and is gone after", count(), 2)
        click("page-all")
        item("search").forceActiveFocus()
        write("nov 2026")
        pump(0.5)
        check("searching a month", count(), 8)
        grab("-search")
        write("zzz")
        pump(0.5)
        check("nothing found", (count(), item("nothing") is not None), (0, True))
        key(K.Key_Escape)
        pump(0.5)
        check("Escape empties it", count(), 30)
        check("no complaints", wrong, [])
        order = []
        item("page-all").forceActiveFocus()
        for _n in range(14):
            key(K.Key_Tab)
            order.append(win.activeFocusItem().objectName())
        check("Tab reaches everything", {"page-favourites", "page-videos", "newAlbum", "page-import", "page-folders", "search", "helpButton", "page-all"} - set(order), set())
        click("page-folders")
        pump(0.3)
        photos._add_folder(str(PICTURES / "Holiday"))
        photos._add_folder(str(Path.home()))
        check("no folder that is in it, nor the whole home folder", (len(wrong), len(photos.property("folders"))), (2, 2))
        extra = Path.home() / "more"
        pretend.photo(extra / "Extra.jpg", 7, "2020:01:02 10:00:00")
        photos._add_folder(str(extra))
        check("a folder of your own", pump(10, lambda: photos.property("total") == 31))
        grab("-folders")
        click("remove2")
        check("and away again, the file stays", (pump(10, lambda: photos.property("total") == 30), (extra / "Extra.jpg").exists()), (True, True))
    elif part == "editor":
        hills = PICTURES / "Hills.jpg"
        first = hills.read_bytes()
        before = photos.at(photos.indexOf(str(hills)))["date"]
        win.look(photos.indexOf(str(hills)))
        pump(0.5)
        click("edit")
        check("it opens", pump(8, lambda: editor.property("source") != ""))
        size = (editor.property("width"), editor.property("height"))
        item("pull11")
        a, b = spot("pull11"), spot("frame", 0.6, 0.7)
        mouse(QEvent.Type.MouseButtonPress, a)
        for n in range(1, 11):
            mouse(QEvent.Type.MouseMove, a + (b - a) * n / 10)
            pump(0.02)
        mouse(QEvent.Type.MouseButtonRelease, b, False)
        pump(0.2)
        crop = editor.property("values")["crop"]
        check(f"pulling a corner makes the frame smaller {[round(c, 2) for c in crop]}", crop[:2] == [0, 0] and abs(crop[2] - 0.6) < 0.02 and abs(crop[3] - 0.7) < 0.02)
        item("editor").shape("1:1")
        crop = editor.property("values")["crop"]
        check("a square", abs(crop[2] * size[0] - crop[3] * size[1]) < 2)
        a = spot("pull-1-1")
        b = a + QPointF(60, 10)
        mouse(QEvent.Type.MouseButtonPress, a)
        mouse(QEvent.Type.MouseMove, b)
        mouse(QEvent.Type.MouseButtonRelease, b, False)
        pump(0.1)
        crop = editor.property("values")["crop"]
        check(f"stays a square {[round(c, 3) for c in crop]}", abs(crop[2] * size[0] - crop[3] * size[1]) < 2)
        item("frame").forceActiveFocus()
        key(K.Key_Right)
        check("the arrow keys move it", abs(editor.property("values")["crop"][0] - min(crop[0] + 0.01, 1 - crop[2])) < 0.001)
        click("set-angle", 0.6)
        check("straightening", 2 < editor.property("values")["angle"] < 4)
        pump(0.3)
        grab("-crop")
        click("turn")
        pump(0.2)
        check("turned: the photo stands", editor.property("height") > editor.property("width"))
        click("mirror")
        click("parts", 0.8)
        click("set-light", 0.7)
        click("set-colour", 0.8)
        click("set-warmth", 0.65)
        pump(0.4)
        grab("-light")
        click("leave")
        check("leaving asks first", item("ask") is not None)
        key(K.Key_Escape)
        click("save")
        check("it saves, and shows the photo", pump(15, lambda: item("editor") is None) and item("viewer") is not None)
        pump(1)
        grab("-after")
        check("the photo has changed, the original is there", (hills.read_bytes() != first, edit.original(hills).read_bytes() == first, wrong), (True, True, []))
        check("the same date, so the same place", photos.at(photos.indexOf(str(hills)))["date"], before)
        check("still 31", (pump(8, ready), count()), (True, 31))
        click("edit")
        pump(8, lambda: editor.property("source") != "")
        check("editing again starts where you were", editor.property("values")["turn"] in (1, 3) and editor.property("before"))
        click("restore")
        click("askYes")
        pump(8, lambda: item("editor") is None)
        check("back to the original", (hills.read_bytes() == first, (PICTURES / ".originals").exists()), (True, False))
        (PICTURES / "Broken.jpg").write_bytes(b"\xff\xd8 no photo")
        win.edit(str(PICTURES / "Broken.jpg"))
        check("a broken photo: told, and closed", (pump(5, lambda: item("editor") is None), len(wrong)), (True, 1))
    elif part == "import":
        click("page-import")
        check("without a device it says what to do", item("noSource") is not None)
        grab("-none")
        card = Path.home() / "card"
        for n in range(6):
            pretend.photo(card / f"DCIM/IMG_{n}.jpg", 40 + n, f"2025:0{n + 1}:03 10:00:00", (800, 600))
        shutil.copy(PICTURES / "Boat.jpg", card / "DCIM/Boat.jpg")
        bring._found = lambda: [(card.as_uri(), "CARD", False, None)]
        bring.look()
        pump(0.2)
        click("look0")
        check("it looks", pump(10, lambda: bring.property("state") == "ready") and (bring.property("new"), bring.property("known")), (6, 1))
        pump(0.1)
        grab("-ready")
        click("copy0")
        check("and copies", pump(15, lambda: len(said) == 1) and pump(10, lambda: count() == 37))
        check("then the library is shown", (win.property("page"), wrong), ("all", []))
        click("page-import")
        click("look0")
        pump(10, lambda: bring.property("state") == "ready")
        check("nothing new", (bring.property("new"), item("copy0")), (0, None))
        bring._found = lambda: []
        bring.look()
        pump(0.3)
        check("taken out", (bring.property("state"), item("noSource") is not None), ("", True))
    elif part == "many":
        drawn(12)
        grid = item("grid")
        times, total = [], grid.property("contentHeight")
        last = [time.time()]

        def frame():                     # every picture that is drawn: a piece further
            now = time.time()
            times.append(now - last[0])
            last[0] = now
            grid.setProperty("contentY", (grid.property("contentY") + 40) % (total - 800))
        win.frameSwapped.connect(frame, Qt.ConnectionType.QueuedConnection)
        frame()
        pump(6)
        win.frameSwapped.disconnect(frame)
        times = times[10:]
        times.sort()
        print(f"     many: {len(times)} pictures while scrolling, each {1000 * times[len(times) // 2]:.1f} ms, 95% within {1000 * times[len(times) * 95 // 100]:.1f}, slowest {1000 * times[-1]:.0f}", flush=True)
        check("scrolling 6000 photos stays fluid (95% within 33 ms)", times[len(times) * 95 // 100] < 0.033)
        begin = time.time()
        photos.search("2021")
        pump(0.05)
        photos.search("maart 2021")
        print(f"     many: searching {1000 * (time.time() - begin):.0f} ms", flush=True)
        check("searching is quick", time.time() - begin < 1.5)
        photos.search("")
        item("grid").parentItem().forceActiveFocus()
        key(K.Key_End)
        pump(0.5)
        check("the last one is in sight", item("photo5999") is not None)
        grab("")
        key(K.Key_Home)
        check("and the first again", item("photo0") is not None)
        begin = time.time()
        photos.refresh()
        pump(60, ready)
        print(f"     many: looking again {time.time() - begin:.1f} s", flush=True)
    else:            # only a look: dark, largest, small, high contrast, or a language
        if part == "small":
            win.resize(820, 540)
        drawn(8)
        pump(0.6)
        grab("-all")
        photos.choose(1)
        click("page-folders")
        grab("-folders")
        click("page-import")
        grab("-import")
        click("page-all")
        win.look(1)
        pump(1)
        click("about")
        grab("-viewer")
        click("edit")
        pump(8, lambda: editor.property("source") != "")
        pump(0.3)
        grab("-editor")
        click("parts", 0.8)
        pump(0.3)
        grab("-light")
        check("pictures", wrong, [])


def run(app, engine):
    try:
        walk(app, engine)
    except Exception:
        traceback.print_exc()
        print(f"FAIL {part}: stopped halfway")
    sys.stdout.flush()
    engine._context["photos"].stop()
    engine._context["bring"]._drop()
    os._exit(1 if failed else 0)


if part in ("editing", "finding", "bringing"):
    from PySide6.QtGui import QGuiApplication   # noqa: E402
    app = QGuiApplication(sys.argv)
    {"editing": editing, "finding": finding, "bringing": bringing}[part]()
    sys.exit(1 if failed else 0)
if part == "open":
    for n, name in enumerate("abcd"):
        pretend.photo(Path.home() / f"elsewhere/{name}.jpg", n, size=(400, 300))
    sys.argv.append(str(Path.home() / "elsewhere/c.jpg"))
if part == "many":
    ten = [pretend.photo(Path.home() / f"ten/{n}.jpg", n, size=(800, 600)) for n in range(10)]
    for n in range(6000):
        folder = PICTURES / f"{2017 + n // 600}"
        folder.mkdir(parents=True, exist_ok=True)
        os.link(ten[n % 10], folder / f"IMG_{2017 + n // 600}{1 + n // 50 % 12:02d}{1 + n % 28:02d}_{n % 24:02d}{n % 60:02d}{n // 60 % 60:02d}_{n}.jpg")
elif part != "empty":
    pretend.fill(PICTURES, VIDEOS)
import photos as app_photos   # noqa: E402
sys.exit(app_photos.main(run))

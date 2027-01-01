"""The window of Market with a pretend Flathub, off-screen: see tools/flathub-test.sh window.
python3 window.py <code> <light|dark> <folder for the pictures>"""
import json
import os
import sys
from pathlib import Path

import guard  # tools/market-safe

guard.only_pretend()
code, look, pictures, home = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3]), Path.home()
sys.path[:0] = [str(code / "apps/market"), str(code / "apps/common")]
(home / ".cache/lychee").mkdir(parents=True)
(home / ".config/lychee").mkdir(parents=True)
if look == "dark":
    (home / ".config/lychee/colors").write_text(json.dumps({"mode": "dark", "accent": "#C9405F", "dark": "#F2A3B6", "soft": "#4A2A3A", "deep": "#A82C4A"}))
sys.argv = [str(code / "apps/market/market.py")]
import flathub  # noqa: E402
import market  # noqa: E402
from PySide6.QtCore import QEventLoop, QPointF, QTimer, Qt, QEvent  # noqa: E402
from PySide6.QtGui import QAccessible, QGuiApplication, QKeyEvent, QMouseEvent  # noqa: E402

ORCA, failed = "flatpak:com.orcaslicer.OrcaSlicer", []
app_ = lambda package, name, summary, group: {"package": package, "name": name, "summary": summary, "description": summary, "categories": [group], "keywords": "",
                                              "icon": "", "homepage": "", "screenshot": "", "pick": False}
APPS = [app_("gimp", "GIMP", "Edit photos and drawings", "Graphics") | {"title": "GIMP", "ids": ["org.example.Gimp"]}, app_("vlc", "VLC", "Plays videos", "AudioVideo")]
market.FORGETS = False
market.Market._lists_old = lambda self: False
market.apt_names = lambda: {a["package"] for a in APPS}
market.kept_catalogue = lambda langs: (None, False)
market.read_catalogue = lambda langs: [dict(a) for a in APPS]
market.installed_packages = lambda: {"vlc": "1.0"}
market.pending_updates = lambda: []
market.desktop_file = lambda package: ""
market.restart_needed = lambda: False
market.automatic_updates = lambda: {"on": True, "last": {}}
market.bootloader = lambda: {}
market.debfile.policy = lambda names: {n: {"installed": "", "candidate": "1:3.0.4-3+deb13u1", "versions": {"1:3.0.4-3+deb13u1": ["debian"]}} for n in names}
market.debfile.source_names = lambda: {"debian": "Debian"}
market.debfile.cost = lambda package: (24_000_000, 131_000_000)
market.debfile.own_packages = lambda *_a: []


def check(what, got, want=True):
    print("ok  " if got == want else "FAIL", what, "" if got == want else f"(got {got!r}, not {want!r})", flush=True)
    if got != want:
        failed.append(what)


def asked():
    try:
        # "sudo true": the page Software sources looks whether it has to ask for a password
        return [a for a in (home / "asked").read_text().splitlines() if a.strip() != "sudo true"]
    except OSError:
        return []


def wait(ms):
    loop = QEventLoop()
    QTimer.singleShot(ms, loop.quit)
    loop.exec()


def until(true, seconds=10):
    for _i in range(seconds * 20):
        if true():
            return True
        wait(50)
    return False


def items(root):
    for child in root.childItems():
        if child.isVisible():
            yield child
            yield from items(child)


def spoken(item):
    face = QAccessible.queryAccessibleInterface(item)
    return face.text(QAccessible.Text.Name) if face else ""


def steps(shop, window):
    see = lambda: list(items(window.contentItem()))
    named = lambda text: next((i for i in see() if spoken(i) == text and i.activeFocusOnTab()), None)
    says = lambda part: any(part in str(i.property("text") or "") for i in see())
    grab = lambda name: (wait(400), window.grabWindow().save(str(pictures / f"flathub-{name}-{look}.png")))
    show = lambda page, text="": (window.setProperty("query", text), window.setProperty("open", ""), window.setProperty("page", page), wait(250))
    rows = lambda text, group="all": [r["package"] for r in shop.apps(group, text)]
    news, bad = [], []
    shop.done.connect(news.append)
    shop.failed.connect(bad.append)

    if os.environ.get("LANGUAGE", "en") != "en":      # only pictures: the steps go by the English names
        window.setProperty("advanced", True)
        show("sources")
        grab("off")
        window.setProperty("open", ORCA)
        wait(300)
        grab("details")
        shop.install(ORCA)
        until(lambda: shop.state(ORCA) == "open")
        window.setProperty("open", "gimp")
        wait(600)
        grab("choice")
        for name in ("org.example.Gimp", "com.orcaslicer.OrcaSlicer"):
            window.setProperty("open", "flatpak:" + name)
            wait(600)
            grab(name.split(".")[-1].lower())
        show("updates")
        until(lambda: shop._count() == 2)
        return grab("updates")

    def click(name):
        item = named(name)
        if item is None:
            return check(f"{name} is there", False)
        at = item.mapToScene(QPointF(item.width() / 2, item.height() / 2))
        for kind, held in ((QEvent.Type.MouseButtonPress, Qt.MouseButton.LeftButton), (QEvent.Type.MouseButtonRelease, Qt.MouseButton.NoButton)):
            QGuiApplication.sendEvent(window, QMouseEvent(kind, at, window.mapToGlobal(at), Qt.MouseButton.LeftButton, held, Qt.KeyboardModifier.NoModifier))
        wait(150)

    def press(name, key):
        named(name).forceActiveFocus()
        for kind in (QEvent.Type.KeyPress, QEvent.Type.KeyRelease):
            QGuiApplication.sendEvent(window, QKeyEvent(kind, key, Qt.KeyboardModifier.NoModifier))
        wait(150)

    check("nothing of Flathub was asked or made", (asked(), flathub.FOLDER.exists(), flathub.LIST.exists()), ([], False, False))
    hidden = lambda: not any(ORCA in rows(*where) for where in [("", g) for g in ("picks", "all", "graphics", "tools")] + [("orca",), ("3D printer",)])
    check("OrcaSlicer is nowhere while Flathub is off, also not under Recommended", hidden())
    check("there is no page Flathub on the left", named("Flathub") is None and named("All apps") is not None)
    until(lambda: shop.origin("gimp") != "")
    check("a card says where the app comes from", shop.origin("gimp"), "Debian")
    check("no choice while Flathub is off", "choices" in shop.details("gimp"), False)
    groups = named("Recommended").parentItem().parentItem().parentItem()
    fits = lambda: groups.property("contentHeight") <= groups.height()
    wait(200)
    check("the list on the left fits", (fits(), groups.property("contentHeight"), groups.height()), (True, groups.property("contentHeight"), groups.height()))
    window.setProperty("advanced", True)
    wait(200)
    check("also with Advanced", fits() and named("Software sources") is not None)
    show("sources")
    check("the switch for Flathub is with the sources", named("Show apps from Flathub") is not None)
    grab("off")
    click("Show apps from Flathub")
    check("turned on: OrcaSlicer is among the recommended ones", until(lambda: ORCA in rows("", "picks")))
    until(lambda: not shop._active())
    for word in ("3D printer", "slicer", "Bambu", "orca"):
        check(f"OrcaSlicer is found with {word}", ORCA in rows(word)[:1])
    check("but it is not the app of the week", shop.week().get("package") != ORCA)
    was = len(asked())
    news.clear()
    show("picks", "orca")
    click("Install OrcaSlicer")
    check("the first one is shown in full before it is installed", (window.property("open"), [a for a in asked()[was:] if "install" in a]), (ORCA, []))
    check("with what it takes", says("980 MB to download, 2.8 GB on the disk."))
    check("who made it", says("Flathub has checked that this app comes from its maker: orcaslicer.com"))
    check("and what it may use", says("All your files · The internet and your network · Devices"))
    grab("details")
    press("Install", Qt.Key.Key_Return)
    check("it is being installed", until(lambda: shop.turn(ORCA) == "running"))
    grab("busy")
    check("it is installed and can be opened", until(lambda: shop.state(ORCA) == "open"))
    check("Flatpak first, then the list, then the app", [a for a in asked() if not a.startswith(("flathub u", "flathub about"))],
          ["sudo lychee-packages install flatpak gir1.2-flatpak-1.0", "flathub setup", "flathub install com.orcaslicer.OrcaSlicer"])
    check("it says so", (news, bad), (["OrcaSlicer is installed."], []))
    check("now the apps of Flathub are between the others", until(lambda: "flatpak:org.example.Calm" in rows("") and ORCA in rows("", "graphics")))
    check("not in front of them", rows("")[0] != ORCA)
    check("an app of both is there once", (rows("gimp"), [r for r in rows("") if "imp" in r]), (["gimp"], ["gimp"]))
    check("our own words for OrcaSlicer stay", shop.details(ORCA)["summary"], "Prepare 3D models for your 3D printer")
    check("its version is known", (shop.details(ORCA)["version"], shop.details(ORCA)["candidate"]), ("2.5.4", "2.5.5"))
    show("all", "calm")
    check("a card says that it is from Flathub, and how large", says("Flathub · 31 MB"))
    show("all", "gimp")
    check("or that both have it", says("Debian, Flathub"))
    grab("search")
    press("GIMP", Qt.Key.Key_Return)
    check("it opens with the one of Debian", window.property("open"), "gimp")
    check("and a choice, with the versions", until(lambda: says("Which version") and says("Debian · 3.0.4") and says("Flathub · 2.5.5")))
    check("and what each takes", until(lambda: says("Debian: 24 MB to download, 131 MB on the disk.") and says("Flathub: 31 MB to download")))
    grab("choice")
    press("Which version: Debian · 3.0.4", Qt.Key.Key_Right)
    check("the other one is chosen with the keyboard", window.property("open"), "flatpak:org.example.Gimp")
    check("one that nobody checked says so", until(lambda: says("Flathub has not checked who made this package.")))
    check("no room: no Install button", until(lambda: says("There is not enough room for it: 9.0 GB is free.") and named("Install") is None))
    grab("no-room")
    window.setProperty("open", "flatpak:org.example.Calm")
    check("one that reaches nothing says so", until(lambda: says("It reaches nothing of yours without asking you.")))

    calls = len(asked())
    flatgimp = flathub.FOLDER / "app/org.example.Gimp"
    (flatgimp / "current/active").mkdir(parents=True)
    (flatgimp / "current/active/metadata").write_text("")
    shop._installed = market.all_installed()
    shop.changed.emit()
    show("all", "gimp")
    check("with the one of Flathub, the card is for that one", shop.face("gimp"), "flatpak:org.example.Gimp")
    check("under Installed by itself", [r for r in rows("", "installed") if "imp" in r], ["flatpak:org.example.Gimp"])
    window.setProperty("open", "gimp")
    check("the page of the other one says so", until(lambda: says("You have this app from Flathub.")))
    grab("other")
    import shutil
    shutil.rmtree(flatgimp)
    shop._installed = market.all_installed()
    shop.changed.emit()
    check("nothing was installed by looking", [a for a in asked()[calls:] if "install" in a], [])

    show("updates")
    check("the updates of Flathub are in the list and the count", until(lambda: shop._count() == 2) and says("Shared parts of Flathub") and says("OrcaSlicer"))
    check("the top bar gets that number", (home / ".cache/lychee/updates").read_text().strip(), "2")
    grab("updates")
    click("Update all")
    check("they are installed", until(lambda: "flathub upgrade" in asked() and not shop._active() and shop._count() == 0))
    check("without asking apt", [a for a in asked() if a.startswith("sudo")], ["sudo lychee-packages install flatpak gir1.2-flatpak-1.0"])

    for code_, words in (("offline", "Flathub cannot be reached."), ("signature", "The signature is not right"), ("no-room 3000000000 1000000000", "It needs 3.0 GB on the disk, and 1.0 GB is free."),
                         ("not-found", "Flathub does not have this app for a Pi.")):
        bad.clear()
        (home / "says").write_text(code_)
        show("all", "calm")
        click("Try again: Calm Garden" if named("Try again: Calm Garden") else "Install Calm Garden")
        check(f"{code_}: in words", until(lambda: bad and words in bad[0]), True)

    show("installed")
    window.setProperty("open", ORCA)
    wait(300)
    click("Remove")
    check("removing asks what else may go", says("Also remove its settings") and until(lambda: says("no other app needs: 2.1 GB")))
    grab("remove")
    box = [i for i in see() if spoken(i) == "Remove" and i.activeFocusOnTab()]
    box[-1].forceActiveFocus()
    for kind in (QEvent.Type.KeyPress, QEvent.Type.KeyRelease):
        QGuiApplication.sendEvent(window, QKeyEvent(kind, Qt.Key.Key_Return, Qt.KeyboardModifier.NoModifier))
    check("it is removed", until(lambda: shop.state(ORCA) == "install"))
    check("with the shared parts, and its settings stay", [a for a in asked() if "remove" in a], ["flathub remove --unused com.orcaslicer.OrcaSlicer"])
    show("sources")
    grab("on")
    click("Show apps from Flathub")
    check("turned off: the other apps are gone again", until(lambda: rows("calm") == [] and rows("gimp") == ["gimp"] and "choices" not in shop.details("gimp")))
    check("and OrcaSlicer too", until(hidden))


app = market.make_app("Market", "lychee-market", code / "apps/market/market.svg")
shop = market.Market()
engine = market.load_window(app, code / "apps/market/qml/Main.qml", {"theme": market.Theme(), "market": shop, "startPage": ""}, pictures=home / "pictures")
window = engine.rootObjects()[0]


def run():
    if not until(lambda: shop._ready):
        check("the apps are read", False)
    else:
        try:
            steps(shop, window)
        except Exception as e:      # the window has to close, whatever happens
            check("the test itself", repr(e), "")
    app.quit()


QTimer.singleShot(0, run)
market.run_app(app, engine)
sys.stdout.flush()
os._exit(1 if failed else 0)

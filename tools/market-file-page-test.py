"""Uses the page From a file of Market as a person does, with a real package file but a pretend
sudo, so nothing is installed. Used by tools/market-file-test.sh page:

    python3 market-file-page-test.py <lychee folder> <language>
"""
import os
import subprocess
import sys
from pathlib import Path

code, language = sys.argv[1:3]
sys.path[:0] = [code + "/apps/market", code + "/apps/common"]
home = Path.home()

# sudo: the password is "right"; the helper is not run, what it gets on stdin is kept and checked
(home / "bin").mkdir(exist_ok=True)
(home / "bin/sudo").write_text("""#!/bin/bash
[ "$1" != -n ] || { echo "sudo: a password is required" >&2; exit 1; }
IFS= read -r word
[ "$word" = right ] || { echo "sudo: 1 incorrect password attempt" >&2; exit 1; }
[ "$5" != -v ] || exit 0
echo "progress 40 Unpacking"
cat > ~/got
[ "$(sha256sum < ~/got | cut -c1-64)" = "$8" ] || { echo changed >&2; exit 2; }
echo "$7" > ~/asked
echo done
""")
(home / "bin/sudo").chmod(0o755)
os.environ["PATH"] = f"{home}/bin:" + os.environ["PATH"]
import guard  # noqa: E402 (tools/market-safe)
guard.only_pretend()

build = home / "build"
for folder in ("DEBIAN", "usr/share/applications", "usr/share/icons/hicolor/scalable/apps", "opt"):
    (build / folder).mkdir(parents=True)
(build / "DEBIAN/control").write_text("""Package: star-map
Version: 2.4.1-1
Architecture: all
Maintainer: Anna Example <anna@example.org>
Homepage: https://example.org/star-map
Description: Shows the <b>stars</b> above you
 Point it at the sky and it tells you what you see.
 .
 * Works without internet
""")
(build / "usr/share/applications/star-map.desktop").write_text("[Desktop Entry]\nType=Application\nName=Star Map\nIcon=star-map\nExec=true\n")
(build / "usr/share/icons/hicolor/scalable/apps/star-map.svg").write_text(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><rect width="64" height="64" rx="14" fill="#27407c"/>'
    '<path d="M32 12l6 14 15 1-12 10 4 15-13-8-13 8 4-15-12-10 15-1z" fill="#ffd866"/></svg>')
(build / "opt/large").write_bytes(os.urandom(5 << 20))      # more than one piece on the way to the helper
package, fake, foreign = str(home / "star-map.deb"), str(home / "holiday.deb"), str(home / "for-a-pc.deb")
subprocess.run(["dpkg-deb", "--root-owner-group", "--build", build, package], check=True, capture_output=True)
control = build / "DEBIAN/control"
control.write_text(control.read_text().replace("Architecture: all", "Architecture: riscv64"))
subprocess.run(["dpkg-deb", "--root-owner-group", "-Znone", "--build", build, foreign], check=True, capture_output=True)
Path(fake).write_text("a photo, really")

sys.argv = [code + "/apps/market/market.py", package]       # as Files opens it
import market  # noqa: E402
from PySide6.QtCore import QEvent, QTimer, Qt  # noqa: E402
from PySide6.QtGui import QAccessible, QGuiApplication, QKeyEvent  # noqa: E402

market.Market._lists_old = lambda self: False
market.FORGETS = False       # the container of ON=docker has an overlay file system
failed = []


def check(what, got, want=True):
    if got != want or language == "en":
        print("ok  " if got == want else "FAIL", what, "" if got == want else f"(got {got!r})", flush=True)
    if got != want:
        failed.append(what)


def items(root):
    for child in root.childItems():
        if child.isVisible():
            yield child
            yield from items(child)


def spoken(item):
    face = QAccessible.queryAccessibleInterface(item)
    return face.text(QAccessible.Text.Name) if face else ""


def press(window, key, text=""):
    for kind in (QEvent.Type.KeyPress, QEvent.Type.KeyRelease):
        QGuiApplication.sendEvent(window, QKeyEvent(kind, key, Qt.KeyboardModifier.NoModifier, text))


def steps(shop, window):
    """Each yield waits until what it gives is true."""
    say = []
    shop.done.connect(lambda t: say.append(("done", t)))
    shop.failed.connect(lambda t: say.append(("failed", t)))
    t = market._
    look = lambda: list(items(window.contentItem()))
    named = lambda text: next((i for i in look() if spoken(i) == t(text)), None)
    field = lambda: named("Your password")
    shot = lambda name: window.grabWindow().save(f"{code}/shots/{language}-{name}.png")

    def type_password(word):
        field().forceActiveFocus()
        for letter in word:
            press(window, 0, letter)
        press(window, Qt.Key.Key_Return)

    yield lambda: shop.file.get("looks") and not shop.readingFile and not shop.checking
    check("opened by Files: the page From a file", window.property("page"), "file")
    texts = [i.property("text") for i in look() if i.property("text")]
    check("its own name", "Star Map" in texts)
    check("a summary with marks is shown as it is", "Shows the <b>stars</b> above you" in texts)
    check("the website", "https://example.org/star-map" in texts)
    check("its own icon", shop.file["icon"].endswith(".svg"))
    check("there is no search field in the way", named("Search apps…"), None)
    QTimer.singleShot(400, lambda: say.append("drawn"))
    yield lambda: say
    say.clear()
    shot("package")

    named("Install").forceActiveFocus()
    press(window, Qt.Key.Key_Return)
    check("nothing without a password", (shop.busy, say), ("", []))
    type_password("wrong")
    yield lambda: say
    check("a wrong password", say, [("failed", t("The password is not right."))])
    check("the password does not stay", field().property("text"), "")
    check("nothing went to the helper", (home / "got").exists(), False)
    say.clear()

    type_password("right")
    check("the field is gone while it installs", field(), None)
    yield lambda: say
    check("installed", say, [("done", t("%1 is installed.").replace("%1", "Star Map"))])
    check("with the whole file", (home / "got").read_bytes() == Path(package).read_bytes())
    check("through the helper that asks for a password", (home / "asked").read_text().strip(), "file")
    say.clear()

    yield lambda: not shop.readingFile
    good = Path(package).read_bytes()
    Path(package).write_bytes(good + b"\0")
    type_password("right")
    yield lambda: say
    check("a file that changed meanwhile", say, [("failed", t("The file has changed or is gone. Choose it again."))])
    Path(package).write_bytes(good)

    for path, name in ((fake, "no-package"), (foreign, "processor")):
        shop.readFile(path)
        yield lambda: shop.file.get("file") == os.path.basename(path) and not shop.readingFile
        check(f"{name}: says why", bool(shop.file["why"]) and any(i.property("text") == shop.file["why"] for i in look()))
        check(f"{name}: no Install", (named("Install"), field()), (None, None))
        say.clear()
        QTimer.singleShot(7000 if name == "no-package" else 400, lambda: say.append("drawn"))     # the message goes away
        yield lambda: say
        shot(name)


def testing(app, qml, context, load=market.load_window):
    engine = load(app, qml, context)
    run = steps(context["market"], engine.rootObjects()[0])
    waiting = [lambda: True]

    def tick():
        try:
            if waiting[0]():
                waiting[0] = next(run)
        except StopIteration:
            return app.quit()
        except Exception as e:      # say so and stop
            check(f"the test runs to the end: {e!r}", False)
            return app.quit()
        QTimer.singleShot(50, tick)
    QTimer.singleShot(500, tick)
    return engine


market.load_window = testing
QTimer.singleShot(45000, lambda: (print("FAIL timed out", flush=True), os._exit(1)))
market.main()
print(language, "FAIL" if failed else "all right")
sys.exit(1 if failed else 0)

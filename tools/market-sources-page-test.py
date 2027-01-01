"""Uses the page Software sources of Market as a person does, with pretend sources and a pretend sudo,
so nothing changes. Used by tools/market-sources-test.sh page:

    python3 market-sources-page-test.py <lychee folder> <language>
"""
import json
import os
import sys
from pathlib import Path

code, language = sys.argv[1:3]
sys.path[:0] = [code + "/apps/market", code + "/apps/common"]
home = Path.home()
(home / "bin").mkdir(exist_ok=True)
# sudo: the password is "right"; the helper is not run, what it gets is kept
(home / "bin/sudo").write_text("""#!/bin/bash
[ "$1" != -n ] || { echo "sudo: a password is required" >&2; exit 1; }
IFS= read -r word
[ "$word" = right ] || { echo "sudo: 1 incorrect password attempt" >&2; exit 1; }
[ "$5" != -v ] || exit 0
shift 6; echo "$@" >> ~/asked; cat > ~/got
echo done
""")
(home / "bin/sudo").chmod(0o755)
os.environ["PATH"] = f"{home}/bin:" + os.environ["PATH"]
import guard  # noqa: E402 (tools/market-safe)
guard.only_pretend()

sys.argv = [code + "/apps/market/market.py", "--sources"]
import market  # noqa: E402
from PySide6.QtCore import QEvent, QTimer, Qt  # noqa: E402
from PySide6.QtGui import QAccessible, QGuiApplication, QKeyEvent  # noqa: E402

row = lambda file, name, address, suites, on=True, keep=False, own=False: {
    "file": file, "name": name, "address": address, "suites": suites, "on": on, "keep": keep, "own": own,
    "options": [{"key": "contrib", "word": "contrib", "on": True}, {"key": "source", "word": "deb-src", "on": False}] if name == "Debian" else [],
    "always": "trixie, main"}
ROWS = [row("debian.sources", "Debian", "deb.debian.org/debian", "trixie, trixie-updates, trixie-security", keep=True),
        row("lychee.sources", "Lychee Desktop", "mbgroen.github.io/LycheeDesktop/apt", "trixie", keep=True),
        row("raspi.sources", "Raspberry Pi", "archive.raspberrypi.com/debian", "trixie", keep=True),
        row("other.sources", "Other Shop", "example.net/apt", "stable"),
        row("market-example.sources", "Star Shop", "example.org/apt", "stable", own=True)]
market.sources.read_sources = lambda: ROWS
SOURCE = json.dumps({"uri": "https://example.com/apt"})
market.sources.check = lambda text: ({"problem": "", "name": "<b>Moon</b> Shop", "address": "example.com/apt", "suites": "stable",
                                      "packages": 12, "source": SOURCE} if "deb " in text else {"problem": "none"})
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
    all_named = lambda text: [i for i in look() if spoken(i) == t(text) and i.activeFocusOnTab()]
    named = lambda text: next(iter(all_named(text)), None)
    texts = lambda: [i.property("text") for i in look() if i.property("text")]
    asked = lambda: (home / "asked").read_text().splitlines()[-1] if (home / "asked").exists() else ""

    def click(item):
        item.forceActiveFocus()
        press(window, Qt.Key.Key_Return)

    def type_text(text):
        for letter in text:
            press(window, 0, letter)

    def shot(name):
        say.clear()
        QTimer.singleShot(500, lambda: (window.grabWindow().save(f"{code}/shots/{language}-{name}.png"), say.append("drawn")))
        return lambda: say

    yield lambda: shop.sources and shop.ready and not shop.checking
    check("the page is there", (window.property("page"), window.property("advanced")), ("sources", True))
    check("every source", all(r["name"] in texts() for r in ROWS))
    check("three are needed", texts().count(t("Required")), 3)
    check("the others have a switch", [len(all_named(r["name"])) for r in ROWS], [0, 0, 0, 1, 1])
    check("only what was added here can be removed", len(all_named("Remove")), 1)
    yield shot("list")

    say.clear()
    click(named("Other Shop"))
    check("turning off asks for the password", (named("Your password") is not None, asked()), (True, ""))
    yield shot("off")
    say.clear()
    named("Your password").forceActiveFocus()
    type_text("wrong")
    press(window, Qt.Key.Key_Return)
    yield lambda: say
    check("a wrong password", (say, asked()), ([("failed", t("The password is not right."))], ""))
    say.clear()
    named("Your password").forceActiveFocus()
    type_text("right")
    press(window, Qt.Key.Key_Return)
    yield lambda: say
    check("off", (say, asked()), ([("done", t("%1 is turned off.").replace("%1", "Other Shop"))], "source off other.sources"))
    check("the password field is gone", named("Your password"), None)
    yield lambda: not shop.busy and not shop.refreshing

    check("only Debian has options here", len([i for i in look() if spoken(i).startswith(t("Options"))]), 1)
    click(next(i for i in look() if spoken(i).startswith(t("Options"))))
    QGuiApplication.processEvents()
    code_title = t("Source code (%1)").replace("%1", "deb-src")
    check("its parts, and what is always on", (code_title in texts(), t("Always on: %1").replace("%1", "trixie, main") in texts()), (True, True))
    yield shot("options")
    say.clear()
    click(next(i for i in look() if spoken(i) == code_title and i.activeFocusOnTab()))
    check("a part asks for the password too", named("Your password") is not None)
    named("Your password").forceActiveFocus()
    type_text("right")
    press(window, Qt.Key.Key_Return)
    yield lambda: say
    check("source code on", (say, asked()), ([("done", t("%1 is turned on.").replace("%1", code_title))], "source set debian.sources source on"))
    yield lambda: not shop.busy and not shop.refreshing
    click(next(i for i in look() if spoken(i).startswith(t("Fewer options"))))
    asked_before = asked()

    click(named("Remove"))
    check("removing asks too", (named("Your password") is not None, asked()), (True, asked_before))
    click(named("Cancel"))
    check("Cancel", named("Your password"), None)

    click(named("Add a source…"))
    paste = window.activeFocusItem()
    check("the keyboard is in the field", spoken(paste), t("Add a source"))
    type_text("hello")
    click(named("Check"))
    yield lambda: shop.newSource
    check("says why not", (shop.newSource["why"] in texts(), named("Add")), (True, None))
    paste.forceActiveFocus()
    type_text(" deb x")
    check("typing takes the answer away", dict(shop.newSource), {})
    press(window, Qt.Key.Key_Tab)
    check("Tab goes on to Check", spoken(window.activeFocusItem()), t("Check"))
    press(window, Qt.Key.Key_Return)
    yield lambda: shop.newSource
    check("whose it is, as it is written", "<b>Moon</b> Shop" in texts())
    check("not yet added", asked(), asked_before)
    yield shot("add")
    field = named("Your password")
    bottom = field.mapToScene(field.boundingRect().bottomLeft()).y()
    check("the password is in view", 0 < bottom < window.height())
    say.clear()
    named("Your password").forceActiveFocus()
    type_text("right")
    press(window, Qt.Key.Key_Return)
    yield lambda: say
    check("added", (say, asked()), ([("done", t("%1 is added.").replace("%1", "<b>Moon</b> Shop"))], "source add"))
    check("what was checked", (home / "got").read_text(), SOURCE)
    check("the form is gone", (named("Your password"), named("Add a source…") is not None), (None, True))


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
    QTimer.singleShot(45000, lambda: (print("FAIL timed out", flush=True), os._exit(1)))
    return engine


market.load_window = testing
market.main()
print(language, "FAIL" if failed else "all right")
sys.exit(1 if failed else 0)

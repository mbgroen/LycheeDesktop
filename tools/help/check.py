"""Starts one of our apps and goes through its help; run by tools/help-test.sh.

    python3 check.py <lychee folder> <app> <folder for the pictures>

The language comes from LANGUAGE. The app closes itself when the checks are done.
"""
import importlib
import json
import os
import sys
import time
import traceback
from pathlib import Path

code, name, out = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
language = os.environ["LANGUAGE"]
shown_in = language if (code / "apps" / name / "help" / (language + ".md")).is_file() else "en"      # else English
sys.path[:0] = [str(code / "apps" / name), str(code / "apps/common")]
sys.argv = [str(code / "apps" / name / (name + ".py"))] + (["--projects"] if name == "pilab" else [])
import lychee_app  # noqa: E402
from PySide6.QtCore import QCoreApplication, QEvent, QMetaObject, QObject, Qt  # noqa: E402
from PySide6.QtGui import QGuiApplication, QKeyEvent  # noqa: E402

PAGES = {"backup": "home system", "drives": "drives", "assistant": "setup extensions",
         "market": "picks all internet office graphics media education programming games tools installed updates packages",
         "camera": "photo video timelapse",
         "photos": "library viewer editor import folders",
         "music": "radio favourites library server", "pilab": "pins interfaces projects"}
failed = 0


def check(what, got, wanted=True):
    global failed
    ok = got == wanted
    failed += not ok
    if not ok:
        print(f"FAIL {name} {language}: {what}: {got!r}, not {wanted!r}")


def walk(app, engine):
    win = engine.rootObjects()[0]

    def pump(seconds=0.3):
        end = time.time() + seconds
        while time.time() < end:
            app.processEvents()
            time.sleep(0.005)

    def items(window):
        todo = [window.contentItem()]
        while todo:
            item = todo.pop(0)
            if item.isVisible():
                yield item
                todo += item.childItems()

    def pictures(window):
        return [i for i in items(window) if i.metaObject().className() == "QQuickImage"]

    pump(2)
    # the pages of the app all have a topic
    pages = PAGES.get(name)
    if name == "settings":
        categories = win.property("categories")
        categories = categories.toVariant() if hasattr(categories, "toVariant") else categories
        pages = " ".join(p["key"] for c in categories for p in c["pages"])
    helps = {lang: lychee_app.read_help(code / "apps" / name / "help", [lang]) for lang in dict.fromkeys(("en", shown_in))}
    title, topics = helps[shown_in]
    for lang, (_title, found) in helps.items():
        check(f"pages without a topic in {lang}.md", set(pages.split()) - {p for t in found for p in t["pages"]}, set())
    check("same topics as in English", [t["pages"] for t in topics], [t["pages"] for t in helps["en"][1]])
    check("same number of pictures as in English", [sum(bool(b["picture"]) for b in t["blocks"]) for t in topics],
          [sum(bool(b["picture"]) for b in t["blocks"]) for t in helps["en"][1]])
    written = sum((code / "apps" / name / "help" / f"{shown_in}.md").read_text().count("\n![") for _ in (1,))
    check("every picture of the file is there", sum(bool(b["picture"]) for t in topics for b in t["blocks"]), written)

    button = win.findChild(QObject, "helpButton")
    check("a help button", button is not None and button.property("visible"))
    QMetaObject.invokeMethod(button, "open")
    pump(1)
    windows = [w for w in QGuiApplication.topLevelWindows() if w.isVisible() and w.title() == title]
    check("the help window opens with its title", len(windows), 1)
    help_window = windows[0]
    page = win.property("page")
    expected = next((i for i, t in enumerate(topics) if page.split(":")[0] in t["pages"]), 0)
    check(f"opens at the topic of page {page!r}", help_window.property("chosen"), expected)
    focused = help_window.activeFocusItem()
    check("the keyboard starts on the chosen topic", focused is not None and focused.property("current"))
    help_window.grabWindow().save(f"{out}/help-{name}-{language}.png")

    for i, topic in enumerate(topics):
        help_window.setProperty("chosen", i)
        pump(0.15)
        shown = [p for p in pictures(help_window)]
        check(f"pictures of {topic['title']!r}", [p.property("implicitWidth") > 0 for p in shown if p.property("source").toString()],
              [True] * sum(bool(b["picture"]) for b in topic["blocks"]))   # a loaded picture has a width

    # arrow keys in the list of topics
    help_window.setProperty("chosen", 0)
    pump()
    current = [i for i in items(help_window) if i.property("current") is True]
    current[0].forceActiveFocus()
    for kind in (QEvent.Type.KeyPress, QEvent.Type.KeyRelease):
        QCoreApplication.sendEvent(help_window, QKeyEvent(kind, Qt.Key.Key_Down, Qt.KeyboardModifier.NoModifier))
    pump()
    check("arrow down chooses the next topic", help_window.property("chosen"), min(1, len(topics) - 1))
    help_window.close()
    pump()
    check("the app stays open when the help closes", win.isVisible())
    print(f"{'ok  ' if not failed else 'FAIL'} {name} {language}: {len(topics)} topics, “{title}”")


def run_app(app, engine):
    try:
        walk(app, engine)
    except Exception:
        traceback.print_exc()
        print(f"FAIL {name} {language}")
    sys.stdout.flush()
    os._exit(0)


lychee_app.run_app = run_app
importlib.import_module(name).main()

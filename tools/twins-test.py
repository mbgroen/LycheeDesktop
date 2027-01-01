#!/usr/bin/env python3
"""Tests which apps of apt and Flathub Market takes for the same one (apps/market/twins.py). On this Mac, at once.

    tools/twins-test.py"""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "apps/market"))
import twins  # noqa: E402

failed = 0


def same(what, apt, flat, want):
    global failed
    apt = [dict(zip(("package", "title", "homepage", "ids"), a)) for a in apt]
    flat = [dict(zip(("package", "title", "homepage", "ids"), ("flatpak:" + f[0], *f[1:]))) for f in flat]
    got = twins.pairs(apt, flat)
    want = {a: "flatpak:" + f for a, f in want.items()}
    print("ok  " if got == want else "FAIL", what, "" if got == want else f"(got {got})")
    failed += got != want


same("the same id, whatever the names", [("gthumb", "gThumb Image Viewer", "", ["org.gnome.gThumb.desktop"])],
     [("org.gnome.gThumb", "Thumbnails", "https://x.org", [])], {"gthumb": "org.gnome.gThumb"})
same("an id from before", [("gimp", "GIMP", "", ["gimp.desktop"])], [("org.gimp.GIMP", "GIMP", "", ["org.gimp.GIMP", "gimp.desktop"])], {"gimp": "org.gimp.GIMP"})
same("the same name and website", [("arduino", "Arduino IDE", "https://www.arduino.cc", ["arduino"])],
     [("cc.arduino.arduinoide", "Arduino IDE", "http://arduino.cc/", [])], {"arduino": "cc.arduino.arduinoide"})
same("only the same name is not enough", [("sudoku", "Sudoku", "https://github.com/cinemast/sudoku", ["sudoku"])],
     [("io.github.sepehr_rs.Sudoku", "Sudoku", "https://github.com/sepehr-rs/Sudoku", [])], {})
same("nor without a website", [("camera.app", "Camera", "", ["camera"])], [("org.gnome.Snapshot", "Camera", "", [])], {})
same("nor only the same website", [("kcalc", "KCalc", "https://kde.org", ["a"])], [("org.kde.kate", "Kate", "https://kde.org", [])], {})
same("of two with that id, the one with the name", [("gpodder", "gPodder", "", ["gpodder.desktop"])],
     [("org.gpodder.gpodder-adaptive", "gPodder-adaptive", "", ["gpodder.desktop"]), ("org.gpodder.gpodder", "gPodder", "", ["gpodder.desktop"])],
     {"gpodder": "org.gpodder.gpodder"})
same("one of Flathub goes with one of apt, by its id before its name", [("musescore3", "MuseScore", "https://musescore.org", ["mscore3"]), ("musescore", "MuseScore", "https://musescore.org", ["org.musescore.MuseScore"])],
     [("org.musescore.MuseScore", "MuseScore", "https://musescore.org", [])], {"musescore": "org.musescore.MuseScore"})
same("what the lists do not tell", [("firefox", None, "", []), ("libreoffice", "LibreOffice", "", [])],
     [("org.mozilla.firefox", "Firefox", "", []), ("org.libreoffice.LibreOffice", "LibreOffice", "", [])],
     {"firefox": "org.mozilla.firefox", "libreoffice": "org.libreoffice.LibreOffice"})
same("an address that is none", [("a", "A", "https://[x", ["a"])], [("org.a.A", "A", "https://[x", [])], {})
sys.exit(1 if failed else 0)

#!/usr/bin/env python3
"""Checks the design language (themes/design.json), on this computer, in a second:

  * text can be read in every theme, light and dark, also with high contrast
  * the shell and the apps have no letter sizes, corners, animation times or neutral
    colours of their own: those come from Theme (shell) or theme (apps)

    tools/design-test.py            what is wrong; exit code 1 when something is
    tools/design-test.py colours    also prints the lowest contrast of every pair
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "apps" / "common"))
sys.dont_write_bytecode = True
import themes   # noqa: E402

wrong = []

# ---- can it be read? -----------------------------------------------------------
# text, what is behind it, at least this contrast (WCAG: 4.5 for letters, 3 for lines of icons)
SURFACES = ("window", "card", "subtle", "field", "panel")
PAIRS = [(text, back, 4.5) for text in ("ink", "muted", "faint", "dark") for back in SURFACES]
PAIRS += [("ink", "hover", 4.5), ("muted", "hover", 4.5), ("dark", "hover", 4.5), ("dark", "soft", 4.5), ("ink", "soft", 4.5), ("muted", "soft", 4.5)]
PAIRS += [("#FFFFFF", back, 4.5) for back in ("accent", "deep", "toast", "alarm")]
PAIRS += [(text, back, 4.5) for text in ("ok", "warn", "danger") for back in ("card", "subtle", "panel", text + "Soft")]
lowest = {}
for name, theme in themes.THEMES.items():
    for night in (False, True):
        for high in (False, True):
            p = themes.palette(theme, night, high)
            for text, back, need in PAIRS:
                c = themes.contrast(p.get(text, text), p[back])
                where = f"{name} {'dark' if night else 'light'}{' high contrast' if high else ''}"
                lowest[text, back] = min(lowest.get((text, back), (99, "")), (c, where))
                if c < need:
                    wrong.append(f"{where}: {text} on {back} is {c:.2f}, should be {need}")
# The terminal: every colour that is meant for letters, on the card (0, 7, 8 and 15 are also backgrounds)
for name, theme in themes.THEMES.items():
    for night in (False, True):
        for high in (False, True):
            p = themes.palette(theme, night, high)
            way = ("dark" if night else "light") + (" high" if high else "")
            colours = themes.DESIGN["terminal"][way]
            if len(colours) != 16:
                wrong.append(f"themes/design.json: terminal {way} has {len(colours)} colours, should be 16")
                continue
            for number in (1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14):
                c = themes.contrast(colours[number], p["card"])
                if c < 4.5:
                    wrong.append(f"{name} {way}: terminal colour {number} on card is {c:.2f}, should be 4.5")
if "colours" in sys.argv:
    for (text, back), (c, where) in sorted(lowest.items(), key=lambda x: x[1][0]):
        print(f"{c:5.2f}  {text} on {back}  ({where})")

# ---- nothing of its own ----------------------------------------------------------
# These draw something that has sizes or colours of its own: a clock, a keyboard, a logo, a photo of a board
OWN = {"shell/Theme.qml", "shell/Landscape.qml", "shell/Logo.qml", "shell/FileIcon.qml", "shell/AppIcon.qml", "shell/Apps.qml"}
RULES = [(re.compile(r"pixelSize: *(Math\.round\()?[0-9]"), "a letter size of its own"),
         (re.compile(r"duration: *[0-9]"), "an animation time of its own"),
         (re.compile(r"(?<![\w.])radius: *(8|9|1[0-9]|2[0-9])\b(?! *[/*])"), "corners of its own")]
for path in sorted([*ROOT.glob("shell/*.qml"), *ROOT.glob("apps/**/*.qml")]):
    short = str(path.relative_to(ROOT))
    if short in OWN:
        continue
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        for rule, what in RULES:
            if rule.search(line) and not re.search(r"(//|/\*) own", line):
                wrong.append(f"{short}:{number}: {what}: {line.strip()[:90]}")

# ---- every app in the same window (round corners); the first start and the login screen fill the screen ----
for path in sorted(ROOT.glob("apps/*/qml/Main.qml")):
    if path.parts[-3] not in ("setup", "greeter") and not re.search(r"^AppWindow \{", path.read_text(encoding="utf-8"), re.M):
        wrong.append(f"{path.relative_to(ROOT)}: is not an AppWindow (apps/common/qml)")

print("\n".join(wrong) if len(wrong) < 40 else "\n".join(wrong[:40]) + f"\n… and {len(wrong) - 40} more")
print("the design language: " + (f"{len(wrong)} wrong" if wrong else "all right"))
sys.exit(1 if wrong else 0)

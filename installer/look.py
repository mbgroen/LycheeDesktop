#!/usr/bin/env python3
"""Makes the look of the installer from what Lychee has: the colours of the theme Lychee
(themes/themes.json), the shared landscape (shell/Landscape.qml) and the logo.

    installer/look.py <version> <output folder>
    installer/look.py boot <folder boot of the repository>

The first writes branding/lychee (for Calamares), repaint (for its page of the disks) and boot
(the menu of the stick). The second makes the pictures of the start menu and the start picture,
which are in the repository (tools/boot-look.sh runs it). Needs rsvg-convert.
"""
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent
INK = "#1C2033"      # the text of Theme.qml in a light theme
TERMINAL = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="@INK@" stroke-width="1.8" '
            'stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="16" rx="4"/><path d="M7 9l3 3-3 3M13 15h4"/></svg>')


def mix(a, b, p):
    parts = [(int(a[i:i + 2], 16) * (1 - p) + int(b[i:i + 2], 16) * p) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(x):02X}" for x in parts)


def landscape(c, width, height, corner=0):
    """The day landscape as SVG, with the hills of Landscape.qml; corner: round corners, in pixels."""
    hills = re.findall(r'path: "(M0 [^"]+Z)"', (REPO / "shell/Landscape.qml").read_text())
    if len(hills) != 4:
        sys.exit("look.py: the hills of shell/Landscape.qml have changed")
    tints = [mix(c["hill1"], c["sky2"], 0.58), c["hill1"], c["hill2"], c["hill3"]]
    drawn = "".join(f'<path d="{path}" fill="{tint}"/>' for path, tint in zip(hills, tints))
    # What is in the picture, in the measures of the drawing (it fills the picture, from the bottom)
    scale = max(width / 1440, height / 900)
    w, h, r = width / scale, height / scale, corner / scale
    shape = f'<clipPath id="corners"><rect x="{720 - w / 2}" y="{900 - h}" width="{w}" height="{h}" rx="{r}"/></clipPath>' if corner else ""
    clip = 'clip-path="url(#corners)"' if corner else ""
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 1440 900"
 preserveAspectRatio="xMidYMax slice"><defs><linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="{c['sky1']}"/><stop offset=".55" stop-color="{c['sky2']}"/><stop offset="1" stop-color="{c['sky3']}"/>
</linearGradient>{shape}</defs><g {clip}><rect x="-400" width="2240" height="900" fill="url(#sky)"/>
<circle cx="1040" cy="330" r="104" fill="{c['sun']}"/>{drawn}</g></svg>"""


def png(svg, target, *options):
    subprocess.run(["rsvg-convert", *options, "-o", str(target)], input=svg.encode(), check=True)


def pieces(folder, name, radius, fill, opacity=1.0):
    """A box with round corners as the nine small pictures GRUB puts it together from."""
    r = radius
    box = f'<rect width="{3 * r}" height="{3 * r}" rx="{r}" fill="{fill}" fill-opacity="{opacity}"/>'
    for part, x, y in (("nw", 0, 0), ("n", 1, 0), ("ne", 2, 0), ("w", 0, 1), ("c", 1, 1), ("e", 2, 1), ("sw", 0, 2), ("s", 1, 2), ("se", 2, 2)):
        png(f'<svg xmlns="http://www.w3.org/2000/svg" width="{r}" height="{r}" viewBox="{x * r} {y * r} {r} {r}">{box}</svg>', folder / f"{name}_{part}.png")


def boot(out, theme):
    """The pictures of the start menu (GRUB) and of the start picture (Plymouth)."""
    logo = (REPO / "branding/lychee.svg").read_text()
    grub, plymouth = out / "grub", out / "plymouth"
    for folder in (grub, plymouth):
        png(landscape(theme, 1920, 1200), folder / "background.png")
    png(logo, grub / "logo.png", "-w", "96", "-h", "96")
    png(logo, plymouth / "logo.png", "-w", "256", "-h", "256")
    pieces(grub, "card", 16, "#FFFFFF", 0.82)
    pieces(grub, "pill", 8, theme["accent"])
    pieces(grub, "item", 8, "#FFFFFF", 0)
    pieces(grub, "bar", 7, "#FFFFFF", 0.7)
    pieces(grub, "fill", 7, theme["accent"])
    png(f'<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48"><circle cx="24" cy="24" r="23" fill="{theme["accent"]}"/></svg>', plymouth / "dot.png")
    png(f'<svg xmlns="http://www.w3.org/2000/svg" width="320" height="42"><rect x="1" y="1" width="318" height="40" rx="14" fill="#FFFFFF" stroke="{theme["hill1"]}" stroke-width="1.5"/></svg>', plymouth / "field.png")


def main():
    theme = next(t for t in json.loads((REPO / "themes/themes.json").read_text()) if t["name"] == "Lychee")
    version, out = sys.argv[1], Path(sys.argv[2])
    if version == "boot":
        return boot(out, theme)
    colours = {k: theme[k] for k in ("sky1", "sky2", "sky3", "sun", "hill1", "hill2", "hill3")}
    words = {"VERSION": version, "INK": INK, "ACCENT": theme["accent"], "DARK": theme["dark"], "SOFT": theme["soft"],
             "HILL1": theme["hill1"], "HILL2": theme["hill2"], "HILL3": theme["hill3"], "OTHER": "#8E9BC8",
             "COLOURS": json.dumps(colours)}
    for source, target in ((HERE / "calamares/branding/lychee", out / "branding/lychee"), (HERE / "boot", out / "boot"),
                           (HERE / "repaint", out / "repaint")):
        shutil.copytree(source, target, dirs_exist_ok=True)
        for file in [f for f in target.rglob("*") if f.is_file()]:
            text = file.read_text()
            for name, value in words.items():      # live-build fills in the other @names@ itself
                text = text.replace(f"@{name}@", value)
            file.write_text(text)
    logo = (REPO / "branding/lychee.svg").read_text()
    png(logo, out / "branding/lychee/logo.png", "-w", "256", "-h", "256")
    # The button that shows the log: with an icon, Calamares leaves out its English words
    png(TERMINAL.replace("@INK@", INK), out / "branding/lychee/utilities-log-viewer", "-w", "32", "-h", "32")
    png(landscape(theme, 1000, 420, 28), out / "branding/lychee/welcome.png")
    # The start menu of the stick looks like that of the disk, and tells its version
    shutil.copytree(REPO / "boot/grub", out / "boot/live-theme", ignore=shutil.ignore_patterns("*.cfg", "06_lychee"))
    menu = out / "boot/live-theme/theme.txt"
    menu.write_text(menu.read_text().replace('text = "Lychee Desktop"', f'text = "Lychee Desktop {version}"'))


main()

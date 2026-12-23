#!/usr/bin/env python3
"""Makes the look of the installer from what Lychee has: the colours of the theme Lychee
(themes/themes.json), the shared landscape (shell/Landscape.qml) and the logo.

    installer/look.py <version> <output folder>

Writes branding/lychee (for Calamares) and boot (the menu of the stick). Needs rsvg-convert.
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


def mix(a, b, p):
    parts = [(int(a[i:i + 2], 16) * (1 - p) + int(b[i:i + 2], 16) * p) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(x):02X}" for x in parts)


def landscape(c, width, height):
    """The day landscape as SVG, with the hills of Landscape.qml."""
    hills = re.findall(r'path: "(M0 [^"]+Z)"', (REPO / "shell/Landscape.qml").read_text())
    if len(hills) != 4:
        sys.exit("look.py: the hills of shell/Landscape.qml have changed")
    tints = [mix(c["hill1"], c["sky2"], 0.58), c["hill1"], c["hill2"], c["hill3"]]
    drawn = "".join(f'<path d="{path}" fill="{tint}"/>' for path, tint in zip(hills, tints))
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 1440 900"
 preserveAspectRatio="xMidYMax slice"><defs><linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="{c['sky1']}"/><stop offset=".55" stop-color="{c['sky2']}"/><stop offset="1" stop-color="{c['sky3']}"/>
</linearGradient></defs><rect x="-400" width="2240" height="900" fill="url(#sky)"/>
<circle cx="1040" cy="330" r="104" fill="{c['sun']}"/>{drawn}</svg>"""


def png(svg, target, *options):
    subprocess.run(["rsvg-convert", *options, "-o", str(target)], input=svg.encode(), check=True)


def main():
    version, out = sys.argv[1], Path(sys.argv[2])
    theme = next(t for t in json.loads((REPO / "themes/themes.json").read_text()) if t["name"] == "Lychee")
    colours = {k: theme[k] for k in ("sky1", "sky2", "sky3", "sun", "hill1", "hill2", "hill3")}
    words = {"VERSION": version, "INK": INK, "ACCENT": theme["accent"], "DARK": theme["dark"], "SOFT": theme["soft"],
             "COLOURS": json.dumps(colours)}
    for source, target in ((HERE / "calamares/branding/lychee", out / "branding/lychee"), (HERE / "boot", out / "boot")):
        shutil.copytree(source, target, dirs_exist_ok=True)
        for file in [f for f in target.rglob("*") if f.is_file()]:
            text = file.read_text()
            for name, value in words.items():      # live-build fills in the other @names@ itself
                text = text.replace(f"@{name}@", value)
            file.write_text(text)
    logo = (REPO / "branding/lychee.svg").read_text()
    png(logo, out / "branding/lychee/logo.png", "-w", "256", "-h", "256")
    png(landscape(theme, 1000, 420), out / "branding/lychee/welcome.png")
    png(landscape(theme, 1024, 768), out / "boot/splash.png")
    png(logo, out / "boot/live-theme/logo.png", "-w", "96", "-h", "96")


main()

"""Starts Market on its Updates page with pretend updates, or with a pretend
package file, software sources or a queue, for the pictures in the documentation. Used on the Pi by tools/docs-shots.sh:

    python3 docs-market.py <lychee folder> [file|sources|queue|flathub|picks]
"""
import sys
import tempfile
from pathlib import Path

code = sys.argv[1]
sys.path[:0] = [code + "/apps/market", code + "/apps/common"]
file = sys.argv[2:] == ["file"]
sources = sys.argv[2:] == ["sources"]
queue = sys.argv[2:] == ["queue"]
flathub = sys.argv[2:] == ["flathub"]
picks = sys.argv[2:] == ["picks"]
sys.argv = [code + "/apps/market/market.py", "/home/pi/Downloads/star-map_2.4.1_arm64.deb" if file else "--sources" if sources else "--installed" if queue else "--graphics" if flathub else "--picks" if picks else "--updates"]

import market  # noqa: E402

market.FORGETS = False       # the container of ON=docker has an overlay file system
market.source_packages = lambda: {}
market.pending_updates = lambda: [
    ("lychee-desktop", "0.11.0", "0.12.0"),
    ("chromium", "142.0.7444.175-1", "143.0.7499.40-1"),
    ("vlc", "1:3.0.21-1+deb13u1", "1:3.0.22-1+deb13u1"),
    ("linux-image-rpi-2712", "1:6.18.34-1+rpt1", "1:6.18.41-1+rpt1"),
]
market.bootloader = lambda: {"from": "2026-11-05", "to": "2026-12-02", "waiting": False}
market.restart_needed = lambda: False
market.automatic_updates = lambda: {"on": True, "last": {"date": "2026-12-21 00:42", "count": 6, "ok": True}}
market.Market._lists_old = lambda self: False
market.Path.home = classmethod(lambda cls: cls("/tmp/nobody"))
if sources:
    market.sources.read_sources = lambda: [
        {"options": [{"key": "source", "word": "deb-src", "on": False}] if name in ("Debian", "Debian Backports", "Raspberry Pi") else [],
         "always": "trixie, main", "file": name, "name": name, "address": address, "suites": suites, "on": on, "keep": keep, "own": own}
        for name, address, suites, on, keep, own in (
            ("Debian", "deb.debian.org/debian", "trixie, trixie-updates, trixie-security", True, True, False),
            ("Lychee Desktop", "mbgroen.github.io/LycheeDesktop/apt", "trixie", True, True, False),
            ("Raspberry Pi", "archive.raspberrypi.com/debian", "trixie", True, True, False),
            ("Debian Backports", "deb.debian.org/debian", "trixie-backports", True, True, False),
            ("Star Map", "example.org/apt", "stable", True, False, True))]
if file:
    icon = "/tmp/star-map.svg"
    with open(icon, "w") as f:
        f.write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><rect width="64" height="64" rx="14" fill="#27407c"/>'
                '<path d="M32 12l6 14 15 1-12 10 4 15-13-8-13 8 4-15-12-10 15-1z" fill="#ffd866"/></svg>')
    market.debfile.looks = lambda *_a: {"name": "Star Map", "icon": icon}
    market.debfile.inspect = lambda *_a: {
        "problem": "", "checksum": "0", "package": "star-map", "version": "2.4.1", "installed": "", "relation": "new",
        "summary": "Shows the stars above you", "maker": "Anna Example", "website": "https://example.org/star-map",
        "description": "Choose where you are and see which stars, planets and constellations are in the sky tonight.",
        "adds": ["libnova-0.16-0", "star-map-data"], "removes": [], "askPassword": True}
if flathub:     # an app that Debian and Flathub both have, on its own page; nothing is asked of Flathub
    market.flathub.chosen, market.flathub.offered = lambda: True, lambda: True
    market.flathub.kept = lambda langs: ([{
        "package": "flatpak:org.gimp.GIMP", "name": "GNU Image Manipulation Program", "title": "GNU Image Manipulation Program", "ids": ["org.gimp.GIMP", "gimp.desktop"],
        "summary": "Create images and edit photographs", "description": "", "categories": ["Graphics"], "keywords": "", "icon": "", "homepage": "https://www.gimp.org",
        "screenshot": "", "pick": False, "version_new": "3.2.0", "verified": True, "maker": "gimp.org", "download": 148_000_000, "size": 412_000_000,
        "first": [1_020_000_000, 2_700_000_000], "reach": ["files", "network"]}], True)
    load = market.load_window

    def on_its_page(*args, **more):
        engine = load(*args, **more)
        engine.rootObjects()[0].setProperty("open", "gimp")
        return engine
    market.load_window = on_its_page
if queue:       # a few apps that wait, in a folder of its own; nothing is really done
    jobs = market.jobs
    jobs.FOLDER = Path(tempfile.mkdtemp(dir=jobs.FOLDER.parent))
    jobs.start = lambda: None
    with jobs.change() as state:
        for action, package, name in (("install", "stellarium", "Stellarium"), ("install", "inkscape", "Inkscape"),
                                      ("upgrade", "*", "Updates"), ("remove", "vlc", "VLC")):
            icon = next(Path("/var/lib/swcatalog/icons").glob(f"*/64x64/{package}_*.png"), "") if package != "*" \
                else code + "/apps/market/market.svg"
            jobs.enqueue(state, {"kind": "apt", "action": action, "package": package, "name": name, "icon": str(icon)})
        state["jobs"][0].update(state="running", progress=40)
    runner = jobs.hold_lock("runner")       # as if the program that does the jobs is there
sys.exit(market.main())

"""Starts Market on its Updates page with pretend updates, or with a pretend
package file, for the pictures in the documentation. Used on the Pi by tools/docs-shots.sh:

    python3 docs-market.py <lychee folder> [file]
"""
import sys

code = sys.argv[1]
sys.path[:0] = [code + "/apps/market", code + "/apps/common"]
file = sys.argv[2:] == ["file"]
sys.argv = [code + "/apps/market/market.py", "/home/pi/Downloads/star-map_2.4.1_arm64.deb" if file else "--updates"]

import market  # noqa: E402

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
sys.exit(market.main())

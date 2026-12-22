"""Starts Market on its Updates page with pretend updates, for the pictures in the
documentation. Used on the Pi by tools/docs-shots.sh:

    python3 docs-market.py <lychee folder>
"""
import sys

code = sys.argv[1]
sys.path[:0] = [code + "/apps/market", code + "/apps/common"]
sys.argv = [code + "/apps/market/market.py", "--updates"]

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
sys.exit(market.main())

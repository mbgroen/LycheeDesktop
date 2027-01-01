"""Starts Market and prints when its window and its apps are there. Used on the Pi by
tools/market-start.sh:

    python3 market-start.py <lychee folder>
"""
import sys
import time

t0 = time.time()
code = sys.argv[1]
import guard  # noqa: E402 (tools/market-safe)

guard.only_pretend()
sys.path[:0] = [code + "/apps/market", code + "/apps/common"]
sys.argv = [code + "/apps/market/market.py"]

import market  # noqa: E402

market.Market._lists_old = lambda self: False   # no fetching of new lists while measuring
ms = lambda: int((time.time() - t0) * 1000)
load_window = market.load_window


def measured(app, qml, context):
    engine = load_window(app, qml, context)
    shop, window, seen = context["market"], engine.rootObjects()[0], {}

    def frame():
        seen.setdefault("window", ms())
        if shop.ready:
            print("window %d ms, apps %d ms" % (seen["window"], ms()), flush=True)
            window.frameSwapped.disconnect(frame)
            app.quit()

    window.frameSwapped.connect(frame)
    shop.changed.connect(window.update)
    return engine


market.load_window = measured
sys.exit(market.main())

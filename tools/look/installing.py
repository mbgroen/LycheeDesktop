"""Acts as if Market is installing GIMP, as long as this runs, so the power window warns (tools/look/parts.sh):

    python3 installing.py <lychee folder>
"""
import sys
import time

sys.path[:0] = [sys.argv[1] + "/apps/market", sys.argv[1] + "/apps/common"]
import jobs  # noqa: E402

with jobs.change() as state:
    jobs.enqueue(state, {"kind": "apt", "action": "install", "package": "gimp", "name": "GIMP"})
    state["jobs"][0]["state"] = "running"
turn = jobs.hold_lock("turn")
time.sleep(60)

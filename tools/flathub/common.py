"""What the tests of the apps from Flathub share."""
import json
import os
import subprocess
import sys
import time
from pathlib import Path

import guard

guard.only_container()

MARKET = "/code/apps/market"
sys.path[:0] = [MARKET, "/code/apps/common"]
PROGRAM = f"{MARKET}/flathub.py"
bad = 0


def check(right, what, more=""):
    global bad
    print(("ok    " if right else "FAIL  ") + what + (f": {more}" if more and not right else ""), flush=True)
    bad |= not right


def home(name, folder="/tmp"):
    """A person of its own."""
    place = Path(folder) / name
    (place / "rt").mkdir(parents=True, mode=0o700)
    os.environ.update(HOME=str(place), XDG_RUNTIME_DIR=str(place / "rt"))
    return place


def program(*args):
    out = subprocess.run([sys.executable, "-B", PROGRAM, *args], capture_output=True, text=True)
    return out.returncode == 0, out.stdout, out.stderr.strip()


def queue(**job):
    """Does this job with the queue of Market, as its window does: the job as it ended."""
    code = "import jobs, json, sys; jobs.add(**json.loads(sys.argv[1]))"
    subprocess.run([sys.executable, "-B", "-c", code, json.dumps({"kind": "flatpak", "name": job["package"], **job})], check=True,
                   env=dict(os.environ, PYTHONPATH=f"{MARKET}:/code/apps/common"))
    seen = set()
    for _n in range(9000):
        time.sleep(0.1)
        state = json.loads((Path(os.environ["XDG_RUNTIME_DIR"]) / "lychee-queue/state.json").read_text())
        for j in state["jobs"]:
            if j["state"] == "running":
                seen.add((j["progress"], j["step"]))
        if not any(j["state"] in ("waiting", "running") for j in state["jobs"]):
            ended = max([*state["done"], *state["jobs"]], key=lambda j: j["id"])
            return {**ended, "seen": sorted(seen)}
    raise SystemExit("FAIL  the queue does not end")

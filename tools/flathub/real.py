"""One small app of the real Flathub: see tools/flathub-test.sh."""
import json
import subprocess
import time

from common import check, home, program, queue
import common

APP = "org.gnome.design.Palette"
place = home("one")
import flathub   # noqa: E402

start = time.time()
job = queue(action="install", package="flatpak:")
apps = {a["package"]: a for a in flathub.kept([])[0]}
check(job["state"] == "done" and len(apps) > 2000, f"the real Flathub is on: {len(apps)} apps in {time.time() - start:.1f} s", job)
check(f"flatpak:com.orcaslicer.OrcaSlicer" in apps, "OrcaSlicer is one of them")
about = json.loads(program("about", APP)[1])
print(f"      {APP}: {about['own'] / 1e6:.1f} MB, with the shared parts {about['download'] / 1e6:.0f} MB to download and {about['size'] / 1e6:.0f} MB on the disk")
start = time.time()
job = queue(action="install", package=f"flatpak:{APP}")
check(job["state"] == "done" and flathub.installed().get(f"flatpak:{APP}"), f"installed in {time.time() - start:.0f} s, version {flathub.installed().get('flatpak:' + APP)}", job)
steps = [p for p, _s in job["seen"]]
check(len(steps) > 5 and steps == sorted(steps), f"the progress goes on: {len(steps)} steps, last {job['seen'][-1:]}")
size = int(subprocess.run(["du", "-sk", str(flathub.FOLDER)], capture_output=True, text=True).stdout.split()[0]) / 1000
check(size < 1.1 * about["size"] / 1e6, f"it takes {size:.0f} MB on the disk, not more than was said")
(place / "letter").write_text("mine")
ran = subprocess.run(["flatpak", "run", "--user", "--command=sh", APP, "-c", "echo inside; cat $HOME/letter 2>&1"], capture_output=True, text=True)
check(ran.stdout.startswith("inside") and "No such file" in ran.stdout, "it starts, closed off from your files", ran.stderr or ran.stdout)
job = queue(action="remove", package=f"flatpak:{APP}", data=True, unused=True)
left = [p.name for p in (flathub.FOLDER / "runtime").iterdir()] if (flathub.FOLDER / "runtime").exists() else []
check(job["state"] == "done" and not left, "removed with its shared parts", (job, left))
raise SystemExit(common.bad)

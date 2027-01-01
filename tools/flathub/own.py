"""A small Flathub of its own, signed, on this computer: see tools/flathub-test.sh."""
import base64
import gzip
import json
import os
import shutil
import subprocess
import time
from pathlib import Path

from common import bad, check, home, program, queue   # noqa: F401
import common

ROOT, REPO, PORT = Path("/tmp/site"), Path("/tmp/site/repo"), 8099
APP, BIG, PC = "org.example.Hello", "org.example.Big", "org.example.OnlyPc"


def run(*command, **more):
    out = subprocess.run(command, capture_output=True, text=True, **more)
    if out.returncode:
        raise SystemExit(f"FAIL  {' '.join(map(str, command))}: {out.stderr or out.stdout}")
    return out.stdout


def key(name):
    place = Path("/tmp/keys") / name
    place.mkdir(parents=True, mode=0o700)
    run("gpg", "--homedir", place, "--batch", "--passphrase", "", "--quick-gen-key", f"{name}@example.org", "rsa2048", "sign", "never")
    lines = run("gpg", "--homedir", place, "--with-colons", "--list-keys").splitlines()
    return place, next(l.split(":")[9] for l in lines if l.startswith("fpr")), subprocess.run(["gpg", "--homedir", place, "--export"], capture_output=True).stdout


def export(signer, ref_id, version="1.0", arch="aarch64", size=0, runtime=False):
    made = Path("/tmp/made") / f"{ref_id}-{version}-{arch}"
    shutil.rmtree(made, ignore_errors=True)
    (made / "files").mkdir(parents=True)
    if runtime:
        (made / "usr").mkdir()
        (made / "usr/shared").write_bytes(os.urandom(200000))
        (made / "metadata").write_text(f"[Runtime]\nname={ref_id}\nruntime={ref_id}/{arch}/stable\nsdk={ref_id}/{arch}/stable\n")
    else:
        for folder in ("files/share/metainfo", "export/share/applications", "export/share/icons/hicolor/scalable/apps"):
            (made / folder).mkdir(parents=True)
        (made / "metadata").write_text(f"[Application]\nname={ref_id}\nruntime=org.example.Platform/{arch}/stable\ncommand=hello\n\n"
                                       "[Context]\nshared=network;ipc;\nsockets=wayland;pulseaudio;\nfilesystems=xdg-download;\n")
        (made / f"files/share/metainfo/{ref_id}.metainfo.xml").write_text(f'<component><id>{ref_id}</id><releases><release version="{version}"/></releases></component>')
        (made / f"export/share/applications/{ref_id}.desktop").write_text(f"[Desktop Entry]\nType=Application\nName=Hello\nExec=hello %f\nIcon={ref_id}\nMimeType=model/stl;\n")
        (made / f"export/share/icons/hicolor/scalable/apps/{ref_id}.svg").write_text('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"/>')
        (made / "files/data").write_bytes(os.urandom(size or 300000))
    run("flatpak", "build-export", f"--gpg-sign={signer[1]}", f"--gpg-homedir={signer[0]}", f"--arch={arch}", *(["--runtime"] if runtime else []), REPO, made, "stable")


def publish(signer, version="1.0"):
    run("flatpak", "build-update-repo", f"--gpg-sign={signer[1]}", f"--gpg-homedir={signer[0]}", REPO)
    (REPO / "appstream/aarch64").mkdir(parents=True, exist_ok=True)
    one = lambda i, name, more="": f'''<component type="desktop-application"><id>{i}</id><name>{name}</name><name xml:lang="nl">{name} NL</name><summary>Says hello</summary>
<description xml:lang="be"><p>Not for you</p></description><description><p>One   two</p><ul><li>Three</li></ul></description><description xml:lang="nl"><p>Een</p></description>
<keywords><keyword>Greeting</keyword></keywords><keywords xml:lang="ta"><keyword>tamil</keyword></keywords><categories><category>Utility</category></categories>
<icon type="cached" height="128" width="128">{i}.png</icon><releases><release version="{version}"/></releases>{more}<bundle type="flatpak">app/{i}/aarch64/stable</bundle></component>'''
    checked = '<custom><value key="flathub::verification::verified">true</value><value key="flathub::verification::website">example.org</value></custom>'
    with gzip.open(REPO / "appstream/aarch64/appstream.xml.gz", "wt") as f:
        f.write(f'<components>{one(APP, "Hello", checked)}{one(BIG, "Big")}{one(PC, "Only for a PC")}</components>')


def serve():
    web = subprocess.Popen(["python3", "-m", "http.server", str(PORT), "--bind", "127.0.0.1", "-d", ROOT], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(0.7)
    return web


ROOT.mkdir()
run("ostree", "init", "--mode=archive-z2", f"--repo={REPO}")
good, other = key("good"), key("other")
export(good, "org.example.Platform", runtime=True)
export(good, APP)
export(good, BIG, size=60_000_000)
export(good, PC, arch="x86_64")
publish(good)
(ROOT / "own.flatpakrepo").write_text(f"[Flatpak Repo]\nTitle=Test\nUrl=http://127.0.0.1:{PORT}/repo/\nGPGKey={base64.b64encode(good[2]).decode()}\n")
os.environ.update(LYCHEE_FLATHUB=f"http://127.0.0.1:{PORT}/own.flatpakrepo", LYCHEE_FLATHUB_KEY=good[1])

place = home("one")
import flathub   # noqa: E402  (after HOME is right)
web = serve()
flat, menu = place / ".local/share/flatpak", place / f".local/share/flatpak/exports/share/applications/{APP}.desktop"
menu.parent.mkdir(parents=True)          # as lychee-session does, before there is any app

# ---- turning it on
nothing = lambda: [p for p in flat.rglob("*") if not p.is_dir()] == [] and os.listdir(flat) == ["exports"]
check(not flathub.chosen() and nothing() and program("updates")[1].strip() == "[]" and nothing(), "before it is turned on there is nothing, and nothing is made")
job = queue(action="install", package="flatpak:")
check(job["state"] == "done" and flathub.chosen(), "Flathub is turned on, in the queue", job)
apps = {a["package"]: a for a in flathub.kept([])[0]}
check(set(apps) == {f"flatpak:{APP}", f"flatpak:{BIG}"}, "the list has the apps for arm64, and not the one that is only for a PC", list(apps))
hello = apps.get(f"flatpak:{APP}", {})
check(hello.get("description") == "One two\n• Three" and hello["keywords"] == "greeting", "the texts are plain, and in the right language", hello)
check(hello.get("verified") is True and hello["maker"] == "example.org" and apps[f"flatpak:{BIG}"]["verified"] is False, "who made it, and whether that is checked")
check(hello.get("reach") == ["folders", "network", "sound"] and hello["download"] > 100000, "what it may reach, and its size", hello)
out = subprocess.run(["python3", "-B", common.PROGRAM, "list"], env=dict(os.environ, LANG="nl_NL.UTF-8", LANGUAGE="nl"), capture_output=True, text=True)
dutch = {a["package"]: a for a in flathub.kept(["nl"])[0]}.get(f"flatpak:{APP}", {})
check(dutch.get("name") == "Hello NL" and dutch["description"] == "Een", "the list in Dutch", out.stderr or dutch)
program("list")

# ---- installing
about = json.loads(program("about", APP)[1] or "{}")
check(about.get("fits") and about["size"] > hello["size"] and not (flat / "app" / APP).exists(), "what it takes with the shared parts is known, and nothing is installed yet", about)
job = queue(action="install", package=f"flatpak:{APP}")
check(job["state"] == "done" and flathub.installed() == {f"flatpak:{APP}": "1.0"}, "an app is installed, in the queue", job)
check(flathub.menu_entry(APP) == str(menu) and "flatpak run" in menu.read_text(), "it is in the menu at once, with its own start command")
check(flathub.own_icon(APP).endswith(".svg"), "its icon is there without the internet")
check(subprocess.run(["find", str(flat), "-user", "root"], capture_output=True, text=True).stdout == "", "everything is this person's own")
found = subprocess.run(["python3", "-B", "/code/session/lychee-missing-apps"], capture_output=True, text=True, env=dict(os.environ, XDG_DATA_DIRS=f"{flat}/exports/share:/usr/share")).stdout
check(APP not in found, "the shell sees that its program is there", found)
rules = (flat / "overrides/global").read_text()
check("themes:ro" in rules and "ADW_DISABLE_PORTAL" in rules, "apps may read the look of Lychee", rules)
check(json.loads(program("updates")[1]) == [], "there is no update yet")

# ---- updating
export(good, APP, "2.0")
publish(good, "2.0")
program("list")
new = json.loads(program("updates")[1])
check([(u["package"], u["from"], u["to"]) for u in new] == [(f"flatpak:{APP}", "1.0", "2.0")] and program("count")[1].strip() == "1", "an update is found and counted", new)
job = queue(action="upgrade", package="*")
check(job["state"] == "done" and flathub.installed() == {f"flatpak:{APP}": "2.0"} and program("count")[1].strip() == "0", "it is updated, in the queue", job)

# ---- what does not work
ok, _out, err = program("install", PC)
check(not ok and err == "not-found", "an app that is not for arm64 says so", err)
export(other, BIG, "9.0", size=70_000_000)
publish(good)
job = queue(action="install", package=f"flatpak:{BIG}")
check(job["state"] == "failed" and job["error"] == "signature" and f"flatpak:{BIG}" not in flathub.installed(), "an app with another signature is not installed", job)
export(good, BIG, "9.1", size=60_000_000)
publish(good)
wrong = home("wrong")
os.environ["LYCHEE_FLATHUB_KEY"] = "0" * 40
ok, _out, err = program("setup")
check(not ok and err == "signature" and not (wrong / ".cache/lychee/market-flathub.json").exists(), "a Flathub with another key is not added", err)
os.environ.update(LYCHEE_FLATHUB_KEY=good[1])
small = home("small", "/small")
program("setup")
job = queue(action="install", package=f"flatpak:{BIG}")
check(job["state"] == "failed" and job["error"].startswith("no-room 5") and not (small / ".local/share/flatpak/runtime").exists(), "a disk that is too full is seen before anything is fetched", job)
os.environ.update(HOME=str(place), XDG_RUNTIME_DIR=str(place / "rt"))
web.kill()
web.wait()
job = queue(action="install", package=f"flatpak:{BIG}")
check(job["state"] == "failed" and job["error"] == "offline", "without the internet it says so", job)
check(len(flathub.kept([])[0]) == 2 and f"flatpak:{APP}" in flathub.installed(), "without the internet the list and your apps are still there")
check(program("count")[1].strip() in ("0", ""), "without the internet nothing is counted", program("count"))

# ---- removing, which needs no internet
data = place / ".var/app" / APP
(data / "config").mkdir(parents=True)
free = int(program("unused", APP)[1] or 0)
check(free >= 200000, "how much the shared parts take is known", free)
job = queue(action="remove", package=f"flatpak:{APP}")
check(job["state"] == "done" and not flathub.installed() and not menu.exists() and data.is_dir(), "it is removed, and what it kept for this person stays", job)
check(any((flat / "runtime").iterdir()), "the shared parts stay too, unless you choose otherwise")
web = serve()
queue(action="install", package=f"flatpak:{APP}")
job = queue(action="remove", package=f"flatpak:{APP}", data=True, unused=True)
left = list((flat / "runtime").iterdir()) if (flat / "runtime").exists() else []
check(job["state"] == "done" and not data.exists() and not left, "with both choices nothing is left", (job, left))
for name in ("../../x", "--all", "a b.c.d", ""):
    ok, _out, _err = program("remove", name)
    check(not ok, f"a strange name is refused: {name!r}")
web.kill()
raise SystemExit(common.bad)

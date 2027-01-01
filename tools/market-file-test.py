"""The tests of tools/market-file-test.sh, as root in its container."""
import hashlib
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

import guard  # noqa: E402 (tools/market-safe)

guard.only_container()
HELPER = "/usr/libexec/lychee/lychee-packages"
PASSWORD = "only-in-this-container"
bad = 0


def check(what, got, want=True):
    global bad
    print("ok  " if got == want else "FAIL", what, "" if got == want else f"(got {got!r})", flush=True)
    bad += got != want


def sh(*command, **more):
    return subprocess.run(command, capture_output=True, text=True, **more)


def deb(package, version="1.0", processor="all", script="", name="", files={}, **control):
    """Makes a small package and returns its path."""
    root = Path("/tmp/build")
    shutil.rmtree(root, ignore_errors=True)
    (root / "DEBIAN").mkdir(parents=True)
    fields = {"Package": package, "Version": version, "Architecture": processor, "Maintainer": "Anna <anna@example.org>",
              "Description": "A small test\n The first line\n and the second.\n .\n  * <b>one</b>", **{k.replace("_", "-"): v for k, v in control.items()}}
    (root / "DEBIAN/control").write_text("".join(f"{k}: {v}\n" for k, v in fields.items()))
    for file, data in files.items():
        (root / file).parent.mkdir(parents=True, exist_ok=True)
        (root / file).write_bytes(data)
    if script:
        (root / "DEBIAN/postinst").write_text("#!/bin/sh\n" + script)
        (root / "DEBIAN/postinst").chmod(0o755)
    path = f"/home/anna/{name or f'{package}_{version}.deb'}"
    subprocess.run(["dpkg-deb", "--root-owner-group", "--build", root, path], check=True, capture_output=True)
    os.chmod(path, 0o644)
    return path


def inspect(path):
    """As anna, as Market does it."""
    code = "import sys, json; sys.path.insert(0, '/market'); import debfile; print(json.dumps(debfile.inspect(sys.argv[1], {'lychee-desktop'})))"
    out = sh("runuser", "-u", "anna", "--", "python3", "-B", "-c", code, path)
    if out.returncode:
        print(out.stderr)
    return json.loads(out.stdout)


def install(path, password=PASSWORD, checksum=None, person="anna"):
    """As Market does it: the password and then the file on stdin. The last line it says."""
    data = Path(path).read_bytes()
    out = subprocess.run(["runuser", "-u", person, "--", "sudo", "-k", "-S", "-p", "", "--", HELPER, "file",
                          checksum or hashlib.sha256(data).hexdigest()], input=password.encode() + b"\n" + data, capture_output=True)
    return (out.stdout + out.stderr).decode(errors="replace").strip().splitlines()[-1]


def version(package):
    out = sh("dpkg-query", "-W", "-f", "${db:Status-Status} ${Version}", package).stdout
    return out.removeprefix("installed ") if out.startswith("installed ") else ""


os.makedirs(os.path.dirname(HELPER))
shutil.copy("/session/lychee-packages", HELPER)
os.chmod(HELPER, 0o755)
shutil.copy("/session/lychee-packages.sudoers", "/etc/sudoers.d/lychee")
os.chmod("/etc/sudoers.d/lychee", 0o440)
check("the sudo rules are valid", sh("visudo", "-c").returncode, 0)
sh("useradd", "-m", "-s", "/bin/bash", "-G", "sudo", "anna")
sh("useradd", "-m", "-s", "/bin/bash", "ben")
sh("chpasswd", input=f"anna:{PASSWORD}\nben:{PASSWORD}\n")
subprocess.run(["dpkg", "-i", deb("lychee-desktop", "3.0")], check=True, capture_output=True)

print("-- looking")
one = deb("small-app", script="id -u > /ran\n", name="Small, app (1).deb")
found = inspect(one)
check("a good package", (found["problem"], found["package"], found["version"], found["relation"]), ("", "small-app", "1.0", "new"))
check("its texts", (found["summary"], found["description"], found["maker"]),
      ("A small test", "The first line and the second.\n\n* <b>one</b>", "Anna"))
check("it asks for a password", found["askPassword"])
check("looking installs nothing", version("small-app"), "")
Path("/home/anna/fake.deb").write_text("not a package")
check("not a package", inspect("/home/anna/fake.deb")["problem"], "file")
check("a file that is gone", inspect("/home/anna/gone.deb")["problem"], "file")
other = "amd64" if sh("dpkg", "--print-architecture").stdout.strip() == "arm64" else "arm64"
found = inspect(deb("other-app", processor=other))
check("another processor", (found["problem"], found["detail"]), ("processor", other))
found = inspect(deb("needy-app", Depends="no-such-thing (>= 2), nor-this"))
check("needs what is not there", (found["problem"], "no-such-thing" in found["detail"]), ("needs", True))
found = inspect(deb("tree-app", Depends="tree"))
check("needs another package", (found["problem"], found["adds"]), ("", ["tree"]))
rival = deb("rival-app", Conflicts="lychee-desktop")
check("would remove Lychee", inspect(rival)["problem"], "lychee")

sys.path.insert(0, "/market")
import debfile  # noqa: E402
icons = "usr/share/icons/hicolor/{}/apps/shiny.png"
shiny = deb("shiny-app", files={"usr/share/applications/shiny.desktop": "[Desktop Entry]\nName=Shiny\nName[nl]=Glimmend\nIcon=shiny\n[Desktop Action x]\nName=No\n".encode(),
                                icons.format("16x16"): b"small", icons.format("256x256"): b"large"}, Homepage="https://example.org/shiny")
look = debfile.looks(shiny, ["nl_NL"], "/tmp/icons")
check("its own name and icon", (look["name"], Path(look["icon"]).read_bytes()), ("Glimmend", b"large"))
check("without an app: none", debfile.looks(one, ["nl"], "/tmp/icons"), {"name": "", "icon": ""})
check("its website", inspect(shiny)["website"], "https://example.org/shiny")
check("only a real web address", inspect(deb("odd-app", Homepage="file:///etc/passwd"))["website"], "")

own = lambda: {a["package"]: a for a in debfile.own_packages(["nl_NL"], {"lychee-desktop"})}
check("nothing is from a file yet", own(), {})

print("-- who may install")
no_password = sh("runuser", "-u", "anna", "--", "sudo", "-n", HELPER, "file", "0" * 64)
check("never without a password", ("password is required" in no_password.stderr, no_password.returncode != 0), (True, True))
by_name = sh("runuser", "-u", "anna", "--", "sudo", "-n", HELPER, "install", one)
check("not as the name of a package", by_name.stderr.strip(), "Not a package name.")
install(one, password="wrong")
check("not with a wrong password", version("small-app"), "")
install(one, person="ben")
check("not by who is no administrator", version("small-app"), "")
check("nothing of it ran", os.path.exists("/ran"), False)

print("-- installing")
check("another file than was shown", (install(one, checksum="0" * 64), version("small-app")), ("changed", ""))
check("a good package", (install(one), version("small-app")), ("done", "1.0"))
check("its script ran as root", Path("/ran").read_text().strip(), "0")
check("now it is there already", inspect(one)["relation"], "same")
os.remove("/ran")
check("again", (install(one), os.path.exists("/ran")), ("done", True))
two = deb("small-app", "2.0")
check("a newer one", (inspect(two)["relation"], install(two), version("small-app")), ("newer", "done", "2.0"))
check("an older one", (inspect(one)["relation"], install(one), version("small-app")), ("older", "done", "1.0"))
tree = "/home/anna/tree-app_1.0.deb"
check("with what it needs", (install(tree), version("tree-app"), version("tree") != ""), ("done", "1.0", True))
check("never without Lychee", (install(rival), version("rival-app"), version("lychee-desktop")),
      ("This would remove Lychee Desktop, so it was not done.", "", "3.0"))
check("an app from a file is found again, what came along is not", set(own()), {"small-app", "tree-app"})
check("without a place in the menu: its package", (own()["small-app"]["name"], own()["small-app"]["summary"], own()["small-app"]["icon"]),
      ("small-app", "A small test", ""))
install(shiny)
found = own()["shiny-app"]
check("with its own name, icon and website", (found["name"], found["icon"], found["homepage"]),
      ("Glimmend", "/" + icons.format("256x256"), "https://example.org/shiny"))
sh("apt-mark", "manual", "tree")
check("a package that apt has is not from a file", "tree" in own(), False)
sh("dpkg", "-r", "shiny-app")
check("removed: gone from the list", "shiny-app" in own(), False)

print("-- where it came from")
repo = Path("/srv/repo")
repo.mkdir(parents=True)
for v in ("1.0", "2.0"):
    shutil.copy(deb("shop-app", v), repo)
sh("dpkg", "-i", str(repo / "shop-app_1.0.deb"))
def publish(*versions, origin="Origin: Our Shop Foundation\n"):
    """A source of apt with these versions of shop-app."""
    text = ""
    for v in versions:
        file = repo / f"shop-app_{v}.deb"
        text += sh("dpkg-deb", "-f", file).stdout + f"Filename: ./{file.name}\nSize: {file.stat().st_size}\nSHA256: {hashlib.sha256(file.read_bytes()).hexdigest()}\n\n"
    (repo / "Packages").write_text(text)
    (repo / "Release").write_text(origin + f"SHA256:\n {hashlib.sha256(text.encode()).hexdigest()} {len(text)} Packages\n")
    Path("/etc/apt/sources.list.d/shop.list").write_text("deb [trusted=yes] file:/srv/repo ./\n")
    return sh("apt-get", "update", "--allow-releaseinfo-change").returncode
def source(package):
    return debfile.source_of(debfile.policy([package])[package], debfile.source_names())
check("from Debian", source("tree"), "Debian")
check("from a file: no source", (source("small-app"), "shop-app" in own()), ("", True))
check("from another source, by its own name", (publish("1.0"), source("shop-app"), "shop-app" in own()), (0, "Our Shop", False))
check("also when it only has a newer one", (publish("2.0"), source("shop-app"), "shop-app" in own()), (0, "Our Shop", False))
check("a source without a name", (publish("1.0", origin=""), source("shop-app")), (0, ""))
os.remove("/etc/apt/sources.list.d/shop.list")
check("not installed: where it would come from", source("hello"), "Debian")
check("no such package", debfile.policy(["no-such-thing"]), {})
swap = deb("swap-app", Conflicts="small-app")
check("says what it removes", inspect(swap)["removes"], ["small-app"])
check("nothing is left behind", [p for p in os.listdir("/var/tmp") if p.startswith("lychee-")], [])
sys.exit(1 if bad else 0)

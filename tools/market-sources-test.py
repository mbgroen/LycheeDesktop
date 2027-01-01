"""The tests of tools/market-sources-test.sh, as root in its container."""
import functools
import hashlib
import http.server
import json
import os
import shutil
import subprocess
import sys
import threading
from pathlib import Path

import guard  # tools/market-safe

guard.only_container()
sys.path.insert(0, "/market")
import debfile  # noqa: E402
import sources  # noqa: E402

HELPER = "/usr/libexec/lychee/lychee-packages"
PASSWORD = "only-in-this-container"
FOLDER = Path("/etc/apt/sources.list.d")
bad = 0


def check(what, got, want=True):
    global bad
    print("ok  " if got == want else "FAIL", what, "" if got == want else f"(got {got!r})", flush=True)
    bad += got != want


def sh(*command, **more):
    return subprocess.run(command, capture_output=True, text=True, **more)


print("-- reading instructions")
KEY = "https://example.org/key.gpg"
read = lambda text: (lambda s: s and (s["uri"], s["suite"], s["components"], s["key"]))(sources.understand(text))
check("a line and a key", read(f"deb https://example.org/apt stable main\n{KEY}"), ("https://example.org/apt", "stable", ["main"], KEY))
docker = '''sudo apt-get install ca-certificates curl
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
echo \\
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian \\
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \\
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null'''
want = ("https://download.docker.com/linux/debian", "trixie", ["stable"], "https://download.docker.com/linux/debian/gpg")
check("lines for the terminal", read(docker), want)
check("the newer kind", read('''sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: $(. /etc/os-release && echo "$VERSION_CODENAME")
Components: stable
Signed-By: /etc/apt/keyrings/docker.asc
EOF'''), want)
check("a key in a pipe", read('''curl https://example.org/apt/gnupg | gpg --dearmor > x.gpg
echo "deb [signed-by=x.gpg] https://example.org/apt $(lsb_release -cs) main contrib" | sudo tee y'''),
      ("https://example.org/apt", "trixie", ["main", "contrib"], "https://example.org/apt/gnupg"))
check("without components", read(f"deb https://example.org/apt ./ \n{KEY}"), ("https://example.org/apt", "./", [], KEY))
check("no key", read("deb https://example.org/apt stable main")[3], "")
check("no key that is not https", read("deb https://example.org/apt stable main\nhttp://example.org/key.gpg")[3], "")
for text in ("", "hello", "https://example.org", "sudo apt install vlc", "deb ftp://example.org/x stable main", "deb file:/tmp stable main"):
    check(f"no source: {text!r}", read(text), None)
sources.understand("deb https://example.org/$(touch /ran) stable main `touch /ran`")
check("nothing in it runs", os.path.exists("/ran"), False)

# ---- a signed source of our own, on this container's web server
os.makedirs(os.path.dirname(HELPER))
shutil.copy("/session/lychee-packages", HELPER)
os.chmod(HELPER, 0o755)
shutil.copy("/session/lychee-packages.sudoers", "/etc/sudoers.d/lychee")
os.chmod("/etc/sudoers.d/lychee", 0o440)
sh("useradd", "-m", "-s", "/bin/bash", "-G", "sudo", "anna")
sh("useradd", "-m", "-s", "/bin/bash", "ben")
sh("chpasswd", input=f"anna:{PASSWORD}\nben:{PASSWORD}\n")
site = Path("/srv/site")
(site / "pool").mkdir(parents=True)
PROCESSOR = sh("dpkg", "--print-architecture").stdout.strip()


def gpg(*args, home="/root/keys"):
    os.makedirs(home, mode=0o700, exist_ok=True)
    return subprocess.run(["gpg", "--homedir", home, "--batch", "--yes", "--pinentry-mode", "loopback", "--passphrase", "", *args],
                          check=True, capture_output=True).stdout


for home in ("/root/keys", "/root/other"):
    gpg("--quick-gen-key", "Shop <shop@example.org>", "ed25519", "sign", "never", home=home)
armoured, binary, other = gpg("--armor", "--export"), gpg("--export"), gpg("--export", home="/root/other")
build = Path("/tmp/build/DEBIAN")
build.mkdir(parents=True)
(build / "control").write_text("Package: shop-app\nVersion: 1.0\nArchitecture: all\nMaintainer: Anna <a@example.org>\nDescription: A test\n")
subprocess.run(["dpkg-deb", "--root-owner-group", "--build", "/tmp/build", site / "pool/shop-app.deb"], check=True, capture_output=True)


def publish(suite, processor=PROCESSOR, empty=False):
    folder = site / "dists" / suite
    (folder / f"main/binary-{processor}").mkdir(parents=True)
    deb = (site / "pool/shop-app.deb").read_bytes()
    text = "" if empty else ((build / "control").read_text() + f"Filename: pool/shop-app.deb\nSize: {len(deb)}\nSHA256: {hashlib.sha256(deb).hexdigest()}\n\n")
    (folder / f"main/binary-{processor}/Packages").write_text(text)
    (folder / "Release").write_text(f"Origin: Our Shop\nSuite: {suite}\nCodename: {suite}\nArchitectures: {processor}\nComponents: main\n"
                                    f"Date: {sh('date', '-Ru').stdout.strip()}\nSHA256:\n {hashlib.sha256(text.encode()).hexdigest()} {len(text)} main/binary-{processor}/Packages\n")
    (folder / "InRelease").write_bytes(gpg("--clearsign", "-o", "-", str(folder / "Release")))


publish("stable")
publish("second")
publish("far", processor="riscv64")
publish("hollow", empty=True)


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *_a):
        pass


server = http.server.ThreadingHTTPServer(("127.0.0.1", 8000), functools.partial(Quiet, directory=str(site)))
threading.Thread(target=server.serve_forever, daemon=True).start()
HERE = "http://127.0.0.1:8000"
line = lambda suite: f"deb {HERE} {suite} main\n{KEY}"
tried = lambda suite, key=armoured: sources.check(line(suite), get=lambda _address: key)

print("-- checking one")
found = tried("stable")
check("a good source", (found["problem"], found.get("name"), found.get("packages")), ("", "Our Shop", 1))
check("with the key in a binary file", tried("stable", binary)["problem"], "")
check("another key", tried("stable", other)["problem"], "apt")
check("a page instead of a key", tried("stable", b"<html>")["problem"], "fetch")
check("an address that does not exist", tried("nowhere")["problem"], "apt")
check("for another processor", tried("far")["problem"], "empty")
check("without packages", tried("hollow")["problem"], "empty")
check("no key in the text", sources.check(f"deb {HERE} stable main")["problem"], "key")
check("no source in the text", sources.check("hello")["problem"], "none")
try:
    sources.OnlyHttps().redirect_request(None, None, 302, "", {}, "http://example.org/key")
    check("a key never comes without https", False)
except OSError:
    check("a key never comes without https", True)
check("checking changes nothing", [p.name for p in FOLDER.iterdir()], ["debian.sources"])


def helper(*args, data="", password=PASSWORD, person="anna"):
    """As Market does it. The last line it says."""
    out = subprocess.run(["runuser", "-u", person, "--", "sudo", "-k", "-S", "-p", "", "--", HELPER, "source", *args],
                         input=f"{password}\n{data}", capture_output=True, text=True)
    return ((out.stdout + out.stderr).strip().splitlines() or [""])[-1]


files = lambda: sorted(p.name for p in FOLDER.iterdir())
known = lambda: "Candidate: 1.0" in sh("apt-cache", "policy", "shop-app").stdout
print("-- who may add one")
none = sh("runuser", "-u", "anna", "--", "sudo", "-n", HELPER, "source", "add")
check("never without a password", ("password is required" in none.stderr, none.returncode != 0), (True, True))
helper("add", data=found["source"], password="wrong")
helper("add", data=found["source"], person="ben")
check("not with a wrong password, nor by who is no administrator", files(), ["debian.sources"])

print("-- adding")
good = json.loads(found["source"])
for what, change in {"another kind of address": {"uri": "file:/tmp"}, "a second line in the address": {"uri": good["uri"] + "\nTrusted: yes"},
                     "a second line in the suite": {"suite": "stable\nTrusted: yes"}, "a second line in a component": {"components": ["main\nTrusted: yes"]},
                     "a component that is a text": {"components": "main"}, "no key": {"key": ""},
                     "more than a key": {"key": good["key"] + "\nTrusted: yes"}, "a path as key": {"key": "/etc/passwd"}}.items():
    check(f"refused: {what}", (helper("add", data=json.dumps({**good, **change})), files()), ("Not a source of software.", ["debian.sources"]))
check("refused: no JSON", helper("add", data="hello"), "Not a source of software.")
check("another key: taken away again", (helper("add", data=json.dumps({**good, "key": sources.armoured(other)})) != "done", files()),
      (True, ["debian.sources"]))
NAME = "market-127-0-0-1-8000-stable.sources"
check("a good one", (helper("add", data=found["source"]), files(), known()), ("done", ["debian.sources", NAME], True))
check("the file is that of the check", (FOLDER / NAME).read_text(), sources.stanza(good, PROCESSOR))
check("others still work", sh("apt-get", "update").returncode, 0)
check("not twice", (tried("stable")["problem"], helper("add", data=found["source"])), ("have", "This source is already there."))
row = {r["file"]: r for r in sources.read_sources()}[NAME]
check("in the list", (row["name"], row["address"], row["suites"], row["on"], row["keep"], row["own"]),
      ("Our Shop", "127.0.0.1:8000", "stable", True, False, True))
check("where its app comes from", debfile.source_of(debfile.policy(["shop-app"])["shop-app"], debfile.source_names()), "Our Shop")

print("-- off, on and away")
row = lambda file: {r["file"]: r for r in sources.read_sources()}.get(file)
check("off", (helper("off", NAME), row(NAME)["on"], known()), ("done", False, False))
check("off is still there", tried("stable")["problem"], "have")
check("on", (helper("on", NAME), row(NAME)["on"], known()), ("done", True, True))
hand = FOLDER / "by-hand.sources"
hand.write_text((FOLDER / NAME).read_text().replace("Suites: stable", "Suites: second").replace("Types: deb", "Types: deb\nEnabled: no"))
check("off by a line in it", row("by-hand.sources")["on"], False)
check("on again", (helper("on", "by-hand.sources"), row("by-hand.sources")["on"]), ("done", True))
check("what was not added here is not removed", (helper("remove", "by-hand.sources"), hand.exists()), ("This source was not added in Market.", True))
old = FOLDER / "old.list"
old.write_text(f"# a comment\ndeb [trusted=yes] {HERE} gone main\n")
check("the old kind too", (row("old.list")["suites"], helper("off", "old.list"), row("old.list")["on"]), ("gone", "done", False))
check("one that does not work stays off", (helper("on", "old.list") != "done", row("old.list")["on"]), (True, False))
old.write_text((FOLDER / "old.list.disabled").read_text().replace("trusted=yes", "signed-by=/x").replace("gone", "stable"))
os.remove(FOLDER / "old.list.disabled")
helper("off", "old.list")
check("one that disagrees about a key stays off", (helper("on", "old.list") != "done", row("old.list")["on"], sh("apt-cache", "policy").returncode), (True, False, 0))
for file in ("debian.sources", "../sources.list", "/etc/passwd", "nothing.sources", "-x.sources"):
    check(f"not {file}", (helper("off", file) != "done", (FOLDER / "debian.sources").exists()), (True, True))
check("Debian is needed", (row("debian.sources")["keep"], row("debian.sources")["name"]), (True, "Debian"))
print("-- parts of the source of Debian")
FILE = FOLDER / "debian.sources"
FILE.write_text("""# Debian itself
Types: deb
URIs: http://deb.debian.org/debian/
Suites: trixie trixie-updates
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp

Types: deb
URIs: http://deb.debian.org/debian-security/
Suites: trixie-security
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp
""")
first = FILE.read_text()
now = lambda: {o["key"]: o["on"] for o in row("debian.sources")["options"]}
put = lambda option, to, file="debian.sources": helper("set", file, option, to)
check("what is on", now(), {"contrib": True, "non-free": True, "updates": True, "proposed": False, "source": False})
check("what is always on", row("debian.sources")["always"], "trixie, trixie-security, main, non-free-firmware")
none = sh("runuser", "-u", "anna", "--", "sudo", "-n", HELPER, "source", "set", "debian.sources", "source", "on")
check("never without a password", ("password is required" in none.stderr, FILE.read_text() == first), (True, True))
check("contrib off, in both", (put("contrib", "off"), FILE.read_text()), ("done", first.replace(" contrib", "")))
check("updates off, only there", (put("updates", "off"), "Suites: trixie\n" in FILE.read_text(), "trixie-security" in FILE.read_text()), ("done", True, True))
check("off twice is fine", put("updates", "off"), "done")
check("test updates on, only beside trixie", (put("proposed", "on"), "Suites: trixie trixie-proposed-updates\n" in FILE.read_text(), "Suites: trixie-security\n" in FILE.read_text()),
      ("done", True, True))
check("no source code yet", sh("apt-get", "source", "--print-uris", "hello").returncode != 0)
check("source code on", (put("source", "on"), now()["source"], FILE.read_text().count("Types: deb deb-src\n")), ("done", True, 2))
check("apt source works", "hello_" in sh("apt-get", "source", "--print-uris", "hello").stdout)
check("the comment stays", FILE.read_text().startswith("# Debian itself\n"))
for option, to in (("proposed", "off"), ("source", "off"), ("updates", "on"), ("contrib", "on")):
    put(option, to)
check("all back", now(), {"contrib": True, "non-free": True, "updates": True, "proposed": False, "source": False})
before = FILE.read_text()
for args in (("main", "off"), ("non-free-firmware", "off"), ("beta", "on"), ("source", "maybe"), ("source on\nx", "on"), ("source", "on", "old.list"),
             ("source", "on", "raspi.sources"), ("source", "on", "../x")):
    check(f"refused: {args}", (put(*args) != "done", FILE.read_text() == before), (True, True))
FILE.write_text(before.replace("/debian/\n", "/nothing/\n"))
broken = FILE.read_text()
check("one that does not work is put back", (put("source", "on") != "done", FILE.read_text() == broken), (True, True))
FILE.write_text(before.replace("Components: main ", "Components: main\n "))
check("written in another way: left alone", put("contrib", "off"), "This source is written in a way that Market does not change.")
FILE.write_text(before)
check("nothing is left behind", [p.name for p in Path("/etc/apt").iterdir() if p.name.endswith(".new")], [])
back = FOLDER / "debian-backports.sources"
back.write_text(before.split("\n\n")[0].replace("trixie trixie-updates", "trixie-backports") + "\n")
check("backports is needed", (helper("off", back.name) != "done", row(back.name)["keep"], back.exists()), (True, True, True))
back.rename(FOLDER / (back.name + ".disabled"))
check("off since 3.7.0: can go on", (helper("on", back.name), row(back.name)["on"]), ("done", True))

check("away", (helper("remove", NAME), row(NAME)), ("done", None))
sys.exit(1 if bad else 0)

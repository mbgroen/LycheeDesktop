"""What is in a package file (.deb), what installing it would do, and which installed packages came
from one (own_packages). Only looks, as yourself: installing is up to lychee-packages."""

import hashlib
import os
import re
import subprocess
import tarfile
import tempfile
from urllib.parse import unquote

MIME = "application/vnd.debian.binary-package"
ICON = re.compile(r"usr/share/(?:icons/hicolor/(\d+)x\d+(?:@\d)?/apps|icons/hicolor/(scalable)/apps|pixmaps)/([^/]+)\.(png|svg)")
SMALL = 2 << 20             # a larger menu entry or icon is none
C = {**os.environ, "LC_ALL": "C.UTF-8"}


def run(*command):
    return subprocess.run(command, capture_output=True, text=True, errors="replace", env=C)


def fields(text):
    """The fields of a control file: {name: value}, a longer value with its lines."""
    found, last = {}, None
    for line in text.splitlines():
        if line[:1] in (" ", "\t"):
            if last:
                found[last] += "\n" + line[1:]
        elif ":" in line:
            last, value = line.split(":", 1)
            found[last] = value.strip()
    return found


def description(text):
    """(the summary, the rest) of a Description: lines of one paragraph joined, "." is an empty line."""
    summary, _newline, rest = text.partition("\n")
    out = ""
    for line in rest.splitlines():
        if line.strip() == ".":
            out += "\n\n"
        elif line[:1] == " " or re.match(r"[*•-] ", line):      # a list or an example: as it is
            out += ("" if out.endswith("\n") or not out else "\n") + line.strip()
        else:
            out += ("" if out.endswith("\n") or not out else " ") + line.strip()
    return summary, out.strip()


def installed_version(package):
    out = run("dpkg-query", "-W", "-f", "${db:Status-Status} ${Version}", "--", package)
    status, _space, version = out.stdout.partition(" ")
    return version if out.returncode == 0 and status == "installed" else ""


def compare(version, installed):
    """This version against the installed one: "new" (none is installed), "newer", "same" or "older"."""
    if not installed:
        return "new"
    for word, relation in (("gt", "newer"), ("eq", "same")):
        if run("dpkg", "--compare-versions", version, word, installed).returncode == 0:
            return relation
    return "older"


def dry_run(path):
    """What apt would do with this file, without root: (packages it installs, packages it removes,
    the packages it needs and cannot get), or None instead of the first when it cannot be done."""
    with tempfile.TemporaryDirectory() as folder:
        link = os.path.join(folder, "package.deb")      # apt wants a name that ends in .deb
        os.symlink(path, link)
        # The same options as in session/lychee-packages
        out = run("apt-get", "-s", "-q", "-o", "Debug::NoLocking=1", "install", "--reinstall", "--allow-downgrades", link)
    adds = [line.split()[1] for line in out.stdout.splitlines() if line.startswith("Inst ")]
    removes = [line.split()[1] for line in out.stdout.splitlines() if line.startswith("Remv ")]
    needs = re.findall(r"Depends: ([a-z0-9][a-z0-9+.-]*)", out.stdout + out.stderr)
    return (adds if out.returncode == 0 else None), removes, list(dict.fromkeys(needs))


def website(address):
    """The site of whoever made it, only when it is an ordinary web address."""
    return address if re.fullmatch(r"https?://[^\s\"'<>\\]{1,300}", address) else ""


def menu_entry(text, langs):
    """(name, icon) of a menu entry, the name in the first language it has; ("", "") when it is not in the menu."""
    main = text.partition("[Desktop Entry]")[2].partition("\n[")[0]
    values = dict(line.split("=", 1) for line in main.splitlines() if "=" in line and not line.startswith("#"))
    if values.get("NoDisplay") == "true" or not values.get("Name"):
        return "", ""
    names = [values.get(f"Name[{word}]") for lang in langs for word in (lang, lang.split("_")[0])]
    return next(filter(None, names), values["Name"]).strip()[:100], values.get("Icon", "").strip()


def icon_stem(icon):
    return re.sub(r"\.(png|svg)$", "", os.path.basename(icon))


def icon_size(match):
    """The size of the icon that ICON matched; one that can be any size counts as large."""
    return 1000 if match[2] else int(match[1] or 48)


def looks(path, langs, folder):
    """The name and icon that the app in this package has in the menu: {"name", "icon"}, "" for what
    it does not have. The icon is put in folder. Reads the whole package, which takes a while."""
    entries, icons = [], {}
    with subprocess.Popen(["dpkg-deb", "--fsys-tarfile", path], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL) as proc:
        try:
            with tarfile.open(fileobj=proc.stdout, mode="r|") as tar:
                for member in tar:
                    name = member.name.removeprefix("./")
                    icon = ICON.fullmatch(name)
                    entry = re.fullmatch(r"usr/share/applications/[^/]+\.desktop", name)
                    if not (icon or entry) or not member.isfile() or member.size > SMALL or len(entries) + len(icons) > 200:
                        continue
                    data = tar.extractfile(member).read()
                    if entry:
                        entries.append(data.decode(errors="replace"))
                    else:
                        icons.setdefault(icon[3], []).append((abs(icon_size(icon) - 256), icon[4], data))    # the nearest to 256
        except (tarfile.TarError, OSError):
            pass
        proc.kill()
    for text in entries:
        name, icon = menu_entry(text, langs)
        if not name:
            continue
        found = {"name": name, "icon": ""}
        stem = icon_stem(icon)
        if stem in icons:
            _far, kind, data = min(icons[stem])
            os.makedirs(folder, exist_ok=True)
            for old in os.listdir(folder):
                os.unlink(os.path.join(folder, old))
            # A name of its own for each picture: the window keeps pictures by their name
            found["icon"] = os.path.join(folder, hashlib.sha256(data).hexdigest()[:16] + "." + kind)
            with open(found["icon"], "wb") as f:
                f.write(data)
        return found
    return {"name": "", "icon": ""}


def policy(names):
    """What apt knows of these packages: {package: {"installed", "candidate" (the version it would install), both ""
    when there is none, "versions": {version: [the sources that have it]}}}."""
    found = {}
    if not names:
        return found
    for block in re.split(r"(?m)^(?=\S)", run("apt-cache", "policy", "--", *names).stdout):
        name, _newline, rest = block.partition("\n")
        about, version = {"installed": "", "candidate": "", "versions": {}}, None
        for line in rest.splitlines():
            words = line.split()
            if words[0] in ("Installed:", "Candidate:"):
                about[words[0][:-1].lower()] = "" if words[1] == "(none)" else words[1]
            elif re.match(r" (\*\*\*|   ) \S", line):      # a version; its sources are indented further
                version = about["versions"].setdefault(words[1] if words[0] == "***" else words[0], [])
            elif version is not None and words[1:] != ["/var/lib/dpkg/status"]:
                version.append(" ".join(words[1:]))
        if name:
            found[name.rstrip(":")] = about
    return found


def homepages(names):
    """The website of these packages, as apt knows it: {package: address}."""
    found, package = {}, ""
    for line in run("apt-cache", "show", "--no-all-versions", "--", *names).stdout.splitlines() if names else []:
        key, _colon, value = line.partition(": ")
        if key == "Package":
            package = value
        elif key == "Homepage" and value.startswith(("https://", "http://")):
            found.setdefault(package, value)
    return found


def cost(package):
    """(bytes to download, bytes on the disk) of installing this package with what it needs; (0, 0) when apt cannot."""
    files = run("apt-get", "install", "-qq", "-y", "--print-uris", "-o", "Debug::NoLocking=1", "--", package).stdout.splitlines()
    # 'http://deb.debian.org/…/gimp_3.0.4-3_arm64.deb' gimp_3.0.4-3_arm64.deb 4567890 SHA256:…
    parts = [line.split() for line in files if line.startswith("'")]
    parts = [p for p in parts if len(p) >= 3 and p[1].count("_") >= 2 and p[2].isdigit()]
    if not parts:
        return 0, 0
    which = ["=".join(unquote(p[1]).split("_")[:2]) for p in parts]
    sizes = re.findall(r"(?m)^Installed-Size: (\d+)", run("apt-cache", "show", "--", *which).stdout)
    return sum(int(p[2]) for p in parts), sum(map(int, sizes)) * 1024


def source_names():
    """What the makers of the sources of apt call them: {source, as in policy(): "Debian"}."""
    found, source = {}, ""
    for line in run("apt-cache", "policy").stdout.splitlines():
        entry = re.match(r" *-?\d+ (.*)", line)
        maker = re.match(r" +release (?:.*,)?o=([^,]+)", line)
        if entry:
            source = " ".join(entry[1].split())
            site = re.match(r"https?://(?:[^/@]*@)?([^/:]+)", source)
            found[source] = site[1] if site else ""
        elif maker and source in found:
            found[source] = maker[1].removesuffix(" Foundation")       # Raspberry Pi
    return found


def source_of(about, names):
    """The name of the source that a package (from policy()) comes from, or would come from; "" when apt does
    not know. A version that its source has replaced by a newer one comes from there too."""
    versions = about["versions"]
    known = versions.get(about["installed"]) or versions.get(about["candidate"]) or []
    return next(filter(None, (names.get(s, "") for s in known)), "")


def own_packages(langs, skip=()):
    """The installed packages that no source of apt has, so from a file: [{"package", "name", "summary",
    "description", "icon", "homepage"}]. Not what came along with another package, and not one that apt has
    a newer version of: that is an ordinary update."""
    names = [n for n in run("apt-mark", "showmanual").stdout.split() if n.split(":")[0] not in skip]
    if not names:
        return []
    own = [name for name, p in policy(names).items()
           if p["installed"] and p["installed"] == p["candidate"] and not p["versions"].get(p["installed"])]
    return [_installed_app(name, langs) for name in own]


def _installed_app(name, langs):
    """An installed package as Market shows it; its name and icon are those in the menu, if it is there."""
    out = run("dpkg-query", "-W", "-f", "Package: ${Package}\nHomepage: ${Homepage}\nDescription: ${Description}\n", "--", name)
    control = fields(out.stdout)
    summary, text = description(control.get("Description", ""))
    package = control.get("Package") or name
    app = {"package": package, "name": package, "summary": summary, "description": text, "icon": "",
           "homepage": website(control.get("Homepage", ""))}
    files = run("dpkg-query", "-L", "--", name).stdout.splitlines()
    for file in files:
        if not re.fullmatch(r"/usr/share/applications/[^/]+\.desktop", file):
            continue
        try:
            with open(file, errors="replace") as f:
                title, icon = menu_entry(f.read(SMALL), langs)
        except OSError:
            continue
        if not title:
            continue
        app["name"] = title
        if icon.startswith("/"):
            app["icon"] = icon if os.path.isfile(icon) else ""
        else:
            fits = [(abs(icon_size(m) - 256), f) for f in files if (m := ICON.fullmatch(f[1:])) and m[3] == icon_stem(icon)]
            app["icon"] = min(fits)[1] if fits else ""
        break
    return app


def inspect(path, keep=()):
    """All there is to know about this file. "problem" is "" when it can be installed, else "file"
    (not a package), "processor", "needs", "apt" or "lychee" (it would remove one of keep)."""
    try:
        with open(path, "rb") as f:
            checksum = hashlib.file_digest(f, "sha256").hexdigest()
    except OSError:
        return {"problem": "file"}
    out = run("dpkg-deb", "-f", path)
    control = fields(out.stdout) if out.returncode == 0 else {}
    package, version = control.get("Package", ""), control.get("Version", "")
    if not re.fullmatch(r"[a-z0-9][a-z0-9+.-]{0,99}", package) or not version:
        return {"problem": "file"}
    summary, text = description(control.get("Description", ""))
    installed = installed_version(package)
    found = {"problem": "", "checksum": checksum, "package": package, "version": version,
             "summary": summary, "description": text,
             "maker": re.sub(r"\s*<[^>]*>", "", control.get("Maintainer", "")),
             "website": website(control.get("Homepage", "")),
             "installed": installed, "relation": compare(version, installed), "adds": [], "removes": [],
             # sudo -k: also when it remembers your password
             "askPassword": run("sudo", "-n", "-k", "true").returncode != 0}
    processor = control.get("Architecture", "")
    if processor not in {"all", *run("dpkg", "--print-architecture").stdout.split(),
                         *run("dpkg", "--print-foreign-architectures").stdout.split()}:
        return {**found, "problem": "processor", "detail": processor}
    adds, removes, needs = dry_run(path)
    if adds is None:
        return {**found, "problem": "needs" if needs else "apt", "detail": ", ".join(needs)}
    if set(removes) & set(keep):
        return {**found, "problem": "lychee"}
    return {**found, "adds": sorted(set(adds) - {package}), "removes": sorted(set(removes) - {package})}

"""What is in a package file (.deb), and what installing it would do. Only looks, as yourself:
installing is up to lychee-packages."""

import hashlib
import os
import re
import subprocess
import tarfile
import tempfile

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
                        size = 1000 if icon[2] else int(icon[1] or 48)
                        icons.setdefault(icon[3], []).append((abs(size - 256), icon[4], data))    # the nearest to 256
        except (tarfile.TarError, OSError):
            pass
        proc.kill()
    for text in entries:
        main = text.partition("[Desktop Entry]")[2].partition("\n[")[0]
        values = dict(line.split("=", 1) for line in main.splitlines() if "=" in line and not line.startswith("#"))
        if values.get("NoDisplay") == "true" or not values.get("Name"):
            continue
        names = [values.get(f"Name[{word}]") for lang in langs for word in (lang, lang.split("_")[0])]
        found = {"name": next(filter(None, names), values["Name"]).strip()[:100], "icon": ""}
        stem = re.sub(r"\.(png|svg)$", "", os.path.basename(values.get("Icon", "").strip()))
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

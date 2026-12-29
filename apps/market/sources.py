"""The sources of software of apt: which there are, what a maker's website says about one, and whether
that source works. Only looks, as yourself: changing them is up to lychee-packages."""

import base64
import glob
import json
import os
import re
import tempfile
import urllib.error
import urllib.request

from debfile import run, source_names

FOLDER = "/etc/apt/sources.list.d"
BASE = {"debian.sources", "debian-backports.sources", "raspi.sources", "lychee.sources"}    # the same in session/lychee-packages
# What can be turned on and off in these files, a word in one of their fields: also in lychee-packages. %s: codename()
OPTIONS = {
    "debian.sources": {"contrib": ("components", "contrib"), "non-free": ("components", "non-free"),
                       "updates": ("suites", "%s-updates"), "proposed": ("suites", "%s-proposed-updates"), "source": ("types", "deb-src")},
    "debian-backports.sources": {"contrib": ("components", "contrib"), "non-free": ("components", "non-free"), "source": ("types", "deb-src")},
    "raspi.sources": {"beta": ("components", "beta"), "source": ("types", "deb-src")},
}
OWN = "market-"             # so begin the files that Market made
OFF = ".disabled"           # apt skips a file that ends so
ADDRESS = r"https?://[A-Za-z0-9.-]+(?::\d+)?(?:/[A-Za-z0-9._~%+/-]*)?"
WORD = r"[A-Za-z0-9][A-Za-z0-9._+/-]*"
LARGEST = 1 << 20           # a larger key is none


# ---- which there are -----------------------------------------------------------

def stanzas(text, name):
    """The sources in one file: [(address, [suites], on)]."""
    found = []
    if name.endswith(".list"):
        for line in text.splitlines():
            entry = re.match(r"\s*deb\s+(?:\[[^\]]*\]\s*)?(\S+)\s+(\S+)", line)
            if entry:
                found.append((entry[1], [entry[2]], True))
        return found
    for part in re.split(r"\n\s*\n", text):
        fields = {}
        for line in part.splitlines():
            entry = re.match(r"([A-Za-z-]+):\s*(.*)", line)
            if entry:
                fields[entry[1].lower()] = entry[2].split()
        if "deb" in fields.get("types", []):
            on = fields.get("enabled", ["yes"])[:1] != ["no"]
            found += [(address, fields.get("suites", []), on) for address in fields.get("uris", [])]
    return found


def options(text, name):
    """The parts of the source in this file that can be on or off: ([{"key", "word", "on"}], [what is always there])."""
    words = {}
    for field, value in re.findall(r"(?m)^([A-Za-z-]+):[ \t]*(.*)$", text):
        words.setdefault(field.lower(), []).extend(value.split())
    found = []
    for key, (field, word) in OPTIONS.get(name, {}).items():
        word = word.replace("%s", codename())
        found.append({"key": key, "word": word, "on": word in words.get(field, [])})
    loose = {o["word"] for o in found}
    always = [w for field in ("suites", "components") for w in dict.fromkeys(words.get(field, [])) if w not in loose]
    return found, always if found else []


def read_sources(names=None, folder=FOLDER):
    """Every file with sources: [{"file", "name" (as its maker calls it), "address", "suites", "on",
    "keep" (Lychee needs it), "own" (Market may delete it), "options" and "always" (see options())}], the ones that
    are needed first."""
    names = source_names() if names is None else names
    rows = []
    paths = glob.glob(os.path.join(folder, "*")) + [os.path.join(os.path.dirname(folder), "sources.list")]
    for path in paths:
        file = os.path.basename(path)
        plain = file.removesuffix(OFF)
        if not plain.endswith((".sources", ".list")):
            continue
        try:
            with open(path, errors="replace") as f:
                text = f.read()
        except OSError:
            continue
        found = stanzas(text, plain)
        if not found:
            continue
        address, suites, _on = found[0]
        start = address.rstrip("/") + " "
        maker = next((maker for source, maker in names.items() for suite in suites
                      if maker and source.startswith((start + suite + "/", start + suite + " "))), "")
        site = re.sub(r"^[a-z+]+://(?:[^/@]*@)?", "", address).strip("/")
        parts, always = options(text, plain)
        rows.append({"options": parts, "always": ", ".join(always), "file": plain, "name": maker or site.split("/")[0] or address, "address": site or address,
                     "suites": ", ".join(dict.fromkeys(s for _a, more, _o in found for s in more)),
                     "on": not file.endswith(OFF) and any(on for _a, _s, on in found),
                     "keep": plain in BASE or plain == "sources.list", "own": plain.startswith(OWN)})
    return sorted(rows, key=lambda r: (not r["keep"], r["name"].lower(), r["file"]))


# ---- a new one -------------------------------------------------------------------

def codename():
    try:
        with open("/etc/os-release") as f:
            return re.search(r"^VERSION_CODENAME=\"?(\w+)", f.read(), re.M)[1]
    except (OSError, TypeError):
        return "trixie"


def understand(text):
    """What the instructions on a website say: {"uri", "suite", "components", "key" (its address)}, or None
    without a source in them. Reads them only: nothing in them is ever run."""
    text = re.sub(r"\\\s*\n", " ", text)
    text = re.sub(r"\$\([^()]*codename[^()]*\)|\$\(\s*lsb_release[^()]*\)|\$\{[^{}]*codename[^{}]*\}|\$\w*codename",
                  codename(), text, flags=re.I)
    line = re.search(rf"\bdeb\s+(?:\[[^\]]*\]\s*)?({ADDRESS})\s+[\"']?({WORD}|\./?|/)[\"']?((?:[ \t]+{WORD})*)", text)
    if line:
        uri, suite, components = line[1], line[2], line[3].split()
    else:
        fields = {k.lower(): v.strip().strip("\"'") for k, v in re.findall(r"^\W*(URIs|Suites|Components):[ \t]*(.*)$", text, re.M | re.I)}
        uri, suite = re.match(ADDRESS, fields.get("uris", "")), fields.get("suites", "").split()
        if not uri or not suite:
            return None
        uri, suite, components = uri[0], suite[0], fields.get("components", "").split()
    if suite in (".", "./", "/"):
        suite = "./"
    if suite.endswith("/"):
        components = []
    # The key: what the instructions fetch, or else the other address in them that looks like one
    others = [a.rstrip(".") for a in re.findall(ADDRESS, text) if a.rstrip("/") != uri.rstrip("/") and a.startswith("https://")]
    fetched = re.findall(rf"\b(?:curl|wget)\b[^\n|;&]*?({ADDRESS})", text)
    keys = [a for a in others if re.search(r"(gpg|asc|pgp|key)[^/]*$", a, re.I)] or [a for a in others if a in fetched]
    return {"uri": uri, "suite": suite, "components": components, "key": keys[0] if keys else ""}


def crc24(data):
    crc = 0xB704CE
    for byte in data:
        crc ^= byte << 16
        for _bit in range(8):
            crc <<= 1
            if crc & 0x1000000:
                crc ^= 0x1864CFB
    return crc.to_bytes(3, "big")


def armoured(data):
    """A public key as text, from a text or binary file; "" when it is none."""
    blocks = re.findall(rb"-----BEGIN PGP PUBLIC KEY BLOCK-----(.*?)-----END PGP PUBLIC KEY BLOCK-----", data, re.S)
    if blocks:
        data = b""
        for block in blocks:
            body = re.split(rb"\r?\n[ \t]*\r?\n", block, maxsplit=1)[-1]
            try:
                data += base64.b64decode(b"".join(line.strip() for line in body.splitlines() if not line.startswith(b"=")))
            except ValueError:
                return ""
    if not data or not (data[0] & 0xFC == 0x98 or data[0] == 0xC6):      # it begins with a public key
        return ""
    text = base64.b64encode(data).decode()
    lines = [text[i:i + 64] for i in range(0, len(text), 64)]
    return "\n".join(["-----BEGIN PGP PUBLIC KEY BLOCK-----", "", *lines, "=" + base64.b64encode(crc24(data)).decode(),
                      "-----END PGP PUBLIC KEY BLOCK-----"])


class OnlyHttps(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        if not newurl.startswith("https://"):
            raise urllib.error.URLError("not https")
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def fetch(address):
    opener = urllib.request.build_opener(OnlyHttps)
    with opener.open(urllib.request.Request(address, headers={"User-Agent": "Lychee-Market"}), timeout=20) as answer:
        return answer.read(LARGEST + 1)


def stanza(source, processor):
    """The file for apt, the same as lychee-packages makes."""
    lines = ["Types: deb", f"URIs: {source['uri']}", f"Suites: {source['suite']}"]
    if source["components"]:
        lines.append("Components: " + " ".join(source["components"]))
    lines += [f"Architectures: {processor}", "Signed-By:"]
    return "\n".join(lines + [" " + (line or ".") for line in source["key"].splitlines()]) + "\n"


def check(text, folder=FOLDER, get=fetch):
    """Whether the source in these instructions works, tried by apt itself in a folder of its own:
    {"problem": "" or "none", "have", "key", "fetch", "apt", "empty", "detail", "source" (for lychee-packages),
    "name", "address", "packages" (how many)}."""
    source = understand(text)
    if not source:
        return {"problem": "none"}
    found = {"problem": "", "detail": "", "address": source["uri"].split("://")[1].strip("/"), "suites": source["suite"]}
    same = (source["uri"].rstrip("/"), source["suite"])
    for path in glob.glob(os.path.join(folder, "*")):
        plain = path.removesuffix(OFF)
        if plain.endswith((".sources", ".list")):
            try:
                with open(path, errors="replace") as f:
                    if any(same == (a.rstrip("/"), s) for a, suites, _on in stanzas(f.read(), plain) for s in suites):
                        return {**found, "problem": "have"}
            except OSError:
                pass
    if not source["key"]:
        return {**found, "problem": "key"}
    try:
        data = get(source["key"])
    except (OSError, ValueError) as e:
        return {**found, "problem": "fetch", "detail": str(getattr(e, "reason", "") or e)}
    source["key"] = armoured(data) if len(data) <= LARGEST else ""
    if not source["key"]:
        return {**found, "problem": "fetch", "detail": "no key"}
    processor = run("dpkg", "--print-architecture").stdout.strip()
    with tempfile.TemporaryDirectory(prefix="lychee-source-") as own:
        os.chmod(own, 0o755)
        for name in ("parts", "lists/partial", "cache/archives/partial"):
            os.makedirs(os.path.join(own, name))
        with open(os.path.join(own, "parts/new.sources"), "w") as f:
            f.write(stanza(source, processor))
        options = ["-o", "Dir::Etc::sourcelist=/dev/null", "-o", f"Dir::Etc::sourceparts={own}/parts",
                   "-o", f"Dir::State::lists={own}/lists", "-o", f"Dir::Cache={own}/cache", "-o", "Acquire::Languages=none",
                   "-o", "Acquire::Retries=1", "-o", "Acquire::http::Timeout=20", "-o", "Acquire::https::Timeout=20"]
        out = run("apt-get", "-q", *options, "-o", "APT::Update::Error-Mode=any", "update")
        if out.returncode:
            errors = [line[3:] for line in out.stderr.splitlines() if line.startswith("E: ")]
            return {**found, "problem": "apt", "detail": (errors or ["?"])[0][:300]}
        count = len(re.findall(r"(?m)^Package: ", run("apt-cache", *options, "dumpavail").stdout))
        for line in run("apt-cache", *options, "policy").stdout.splitlines():
            maker = re.match(r" +release (?:.*,)?o=([^,]+)", line)
            if maker:
                found["name"] = maker[1][:60]
    found["name"] = found.get("name") or found["address"].split("/")[0]
    if not count:
        return {**found, "problem": "empty"}
    return {**found, "packages": count, "source": json.dumps(source)}

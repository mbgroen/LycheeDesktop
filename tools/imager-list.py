#!/usr/bin/env python3
"""The list that makes Raspberry Pi Imager show Lychee Desktop as a choice.

Imager offers its settings (user, Wi-Fi, SSH ...) only for images it knows from
a list. Ours is imager.json on GitHub Pages; its format is described in
https://github.com/raspberrypi/rpi-imager/tree/main/doc (json-schema).

  imager-list.py describe IMAGE.img.zst --raw-size N --raw-sha256 HEX
      Writes IMAGE.img.zst.imager.json next to the packed image: what the list
      needs to know about it. tools/build-image.sh does this only for an image
      that applies Imager's settings; a release without this file is not listed.

  imager-list.py build [--repo OWNER/NAME] -o imager.json
      Writes the list: the newest full release that has such a file, and under it
      the newest beta or release candidate, when that is newer than the
      full one. Each says which version it is. Exit 3: no release has one.

  imager-list.py check imager.json [--download]
      Checks a list the way Imager reads it, and that the sizes and checksums
      are those of the release (--download: also unpacks the whole image).

Needs only Python 3; --download needs zstd. A GITHUB_TOKEN is used if set.
"""
import argparse
import datetime
import hashlib
import json
import os
import re
import subprocess
import sys
import urllib.request

REPO = "mbgroen/LycheeDesktop"
PAGES = "https://mbgroen.github.io/LycheeDesktop"
SIDECAR = ".imager.json"

# What tools/build-image.sh's image applies of Imager's settings: that of
# Raspberry Pi OS (cloud-init), checked by tools/imager-test.sh
INIT_FORMAT = "cloudinit-rpi"
# Lychee Desktop runs on a Raspberry Pi 4 and newer (README)
DEVICES = ["pi5-64bit", "pi4-64bit"]

_ICONS = "https://downloads.raspberrypi.com/imager/icons/"
# Without this Imager has no model to choose from in a list of our own
BOARDS = [
    {"name": "Raspberry Pi 5", "tags": ["pi5-64bit"], "matching_type": "exclusive",
     "description": "Raspberry Pi 5, 500 / 500+, and Compute Module 5", "icon": _ICONS + "RPi_5.png",
     "capabilities": []},
    {"name": "Raspberry Pi 4", "tags": ["pi4-64bit"], "matching_type": "inclusive",
     "description": "Raspberry Pi 4 Model B, 400, and Compute Module 4 / 4S", "icon": _ICONS + "RPi_4.png",
     "capabilities": []},
]

HEX = re.compile(r"[0-9a-f]{64}")
IMAGE_NAME = re.compile(r"lychee-desktop-(?P<version>.+)-(?P<date>\d{8})-arm64\.img\.(zst|xz)")


def sha256_of(path):
    digest = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def describe(args):
    name = os.path.basename(args.image)
    match = IMAGE_NAME.fullmatch(name)
    if not match:
        sys.exit(f"Not the name of a Lychee image: {name}")
    if args.raw_size <= 0 or not HEX.fullmatch(args.raw_sha256):
        sys.exit("--raw-size and --raw-sha256 must be those of the unpacked image")
    info = {
        "file": name,
        "version": match["version"],
        "release_date": datetime.datetime.strptime(match["date"], "%Y%m%d").date().isoformat(),
        "init_format": INIT_FORMAT,
        "devices": DEVICES,
        "extract_size": args.raw_size,
        "extract_sha256": args.raw_sha256,
        "image_download_size": os.path.getsize(args.image),
        "image_download_sha256": sha256_of(args.image),
    }
    with open(args.image + SIDECAR, "w") as f:
        json.dump(info, f, indent=2)
        f.write("\n")
    print(args.image + SIDECAR)


def fetch(url):
    headers = {"User-Agent": "lychee-imager-list", "Accept": "application/vnd.github+json"}
    token = os.environ.get("GITHUB_TOKEN")
    if token and url.startswith("https://api.github.com/"):
        headers["Authorization"] = "Bearer " + token
    with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=60) as r:
        return json.load(r)


def version_key(tag):
    """1.10.0 after 1.9.1, and 1.0.0 after 1.0.0-rc.2"""
    match = re.fullmatch(r"v?(\d+)\.(\d+)\.(\d+)(?:-rc\.(\d+))?", tag)
    if not match:
        return None
    major, minor, patch, rc = match.groups()
    return int(major), int(minor), int(patch), int(rc) if rc else 1 << 30


def is_beta(release):
    return bool(release.get("prerelease")) or "-rc" in release["tag_name"]


def newest_first(releases):
    """The releases that may be listed."""
    found = []
    for release in releases:
        key = version_key(release["tag_name"])
        if key is None or release.get("draft"):
            continue
        found.append((key, release))
    return [release for _, release in sorted(found, key=lambda pair: pair[0], reverse=True)]


def entries_of(releases, fetcher=fetch):
    """The newest full release, and a beta that is newer than that."""
    beta = None
    for release in newest_first(releases):
        if is_beta(release) and beta:
            continue
        entry = entry_of(release, fetcher)
        if entry and is_beta(release):
            beta = entry
        elif entry:
            return [entry] + ([beta] if beta else [])
    return [beta] if beta else []


def entry_of(release, fetcher=fetch):
    """The list entry of a release, or None when its image cannot take Imager's settings."""
    assets = {asset["name"]: asset for asset in release["assets"]}
    for name, image in sorted(assets.items()):
        if not IMAGE_NAME.fullmatch(name) or name + SIDECAR not in assets:
            continue
        info = fetcher(assets[name + SIDECAR]["browser_download_url"])
        if info["image_download_size"] != image["size"]:
            sys.exit(f"{release['tag_name']}: the size of {name} is not the one of its description")
        digest = image.get("digest")   # GitHub's own checksum of the upload
        if digest and digest != "sha256:" + info["image_download_sha256"]:
            sys.exit(f"{release['tag_name']}: the checksum of {name} is not the one of its description")
        version = release["tag_name"].lstrip("v")
        return {
            "name": f"Lychee Desktop {version}" + (" (beta)" if is_beta(release) else ""),
            "description": ("To try what is new; not everything is tested yet. " if is_beta(release) else "The latest full release. ") +
                           "A cheerful, simple desktop on Raspberry Pi OS Lite (64-bit), for the Pi 4 and newer",
            "icon": PAGES + "/imager.svg",
            "website": f"https://github.com/{REPO}",
            "url": image["browser_download_url"],
            "release_date": info["release_date"],
            "extract_size": info["extract_size"],
            "extract_sha256": info["extract_sha256"],
            "image_download_size": info["image_download_size"],
            "init_format": info["init_format"],
            "devices": info["devices"],
            "architecture": "armv8",
            "capabilities": [],
        }
    return None


def make_list(entries):
    return {"imager": {"devices": BOARDS}, "os_list": entries}


def build(args):
    releases = fetch(f"https://api.github.com/repos/{args.repo}/releases?per_page=100")
    entries = entries_of(releases)
    if entries:
        with open(args.output, "w") as f:
            json.dump(make_list(entries), f, indent=2)
            f.write("\n")
        print(f"{args.output}: {', '.join(entry['name'] for entry in entries)}")
        return
    print("No release has an image that can be listed yet.", file=sys.stderr)
    sys.exit(3)


def problems_of(data):
    """What Imager (and its schema) would not accept."""
    wrong = []
    boards = data.get("imager", {}).get("devices") or []
    tags = {tag for board in boards for tag in board.get("tags", [])}
    for board in boards:
        wrong += [f"board without {key}" for key in ("name", "description", "tags") if not board.get(key)]
    if not boards:
        wrong.append("no imager.devices: nothing to choose as model")
    if not data.get("os_list"):
        wrong.append("no os_list")
    for entry in data.get("os_list", []):
        name = entry.get("name", "?")
        for key in ("name", "description", "icon", "url", "release_date", "devices"):
            if not entry.get(key):
                wrong.append(f"{name}: no {key}")
        for key in ("extract_size", "image_download_size"):
            if not isinstance(entry.get(key), int) or entry[key] <= 0:
                wrong.append(f"{name}: {key} is not a number of bytes")
        if isinstance(entry.get("extract_size"), int) and entry["extract_size"] % 512:
            wrong.append(f"{name}: extract_size is not a whole number of sectors")
        if not HEX.fullmatch(entry.get("extract_sha256", "")):
            wrong.append(f"{name}: extract_sha256 is not a SHA-256")
        if not re.fullmatch(r"\d{4}-\d{2}-\d{2}", entry.get("release_date", "")):
            wrong.append(f"{name}: release_date is not YYYY-MM-DD")
        if entry.get("init_format") not in ("", "none", "systemd", "cloudinit", "cloudinit-rpi", "rpi-preseed"):
            wrong.append(f"{name}: Imager drops an entry with this init_format")
        if not str(entry.get("url", "")).startswith("https://"):
            wrong.append(f"{name}: url is not https")
        if set(entry.get("devices", [])) - tags:
            wrong.append(f"{name}: a device that no board has")
    return wrong


def check(args):
    with open(args.list) as f:
        data = json.load(f)
    wrong = problems_of(data)
    for entry in data.get("os_list", []):
        match = re.fullmatch(r"https://github\.com/([^/]+/[^/]+)/releases/download/([^/]+)/([^/]+)",
                             entry.get("url", ""))
        if not match:
            wrong.append(f"{entry.get('name')}: url is not a download of a release")
            continue
        repo, tag, file = match.groups()
        release = fetch(f"https://api.github.com/repos/{repo}/releases/tags/{tag}")
        image = next((a for a in release["assets"] if a["name"] == file), None)
        if image is None:
            wrong.append(f"{file} is not under release {tag}")
            continue
        if image["size"] != entry["image_download_size"]:
            wrong.append(f"{file}: {image['size']} bytes, the list says {entry['image_download_size']}")
        if args.download:
            wrong += unpacked_problems(entry, image)
    for line in wrong:
        print(line, file=sys.stderr)
    print("The list is right." if not wrong else f"{len(wrong)} wrong.")
    sys.exit(1 if wrong else 0)


def unpacked_problems(entry, image):
    """Downloads and unpacks the image (without keeping it) and counts."""
    unpack = "xz" if image["name"].endswith(".xz") else "zstd"
    packed, raw, size = hashlib.sha256(), hashlib.sha256(), 0
    with subprocess.Popen([unpack, "-dc"], stdin=subprocess.PIPE, stdout=subprocess.PIPE) as process:
        import threading

        def feed():
            with urllib.request.urlopen(entry["url"], timeout=60) as r:
                for block in iter(lambda: r.read(1 << 20), b""):
                    packed.update(block)
                    process.stdin.write(block)
            process.stdin.close()

        thread = threading.Thread(target=feed)
        thread.start()
        for block in iter(lambda: process.stdout.read(1 << 20), b""):
            raw.update(block)
            size += len(block)
        thread.join()
    wrong = []
    if process.returncode:
        wrong.append(f"{image['name']} does not unpack")
    if image.get("digest") and image["digest"] != "sha256:" + packed.hexdigest():
        wrong.append(f"{image['name']}: the download is damaged")
    if size != entry["extract_size"] or raw.hexdigest() != entry["extract_sha256"]:
        wrong.append(f"{image['name']}: unpacked {size} bytes, {raw.hexdigest()}; not what the list says")
    return wrong


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    p = commands.add_parser("describe")
    p.add_argument("image")
    p.add_argument("--raw-size", type=int, required=True)
    p.add_argument("--raw-sha256", required=True)
    p.set_defaults(run=describe)
    p = commands.add_parser("build")
    p.add_argument("--repo", default=REPO)
    p.add_argument("-o", "--output", required=True)
    p.set_defaults(run=build)
    p = commands.add_parser("check")
    p.add_argument("list")
    p.add_argument("--download", action="store_true")
    p.set_defaults(run=check)
    args = parser.parse_args()
    args.run(args)


if __name__ == "__main__":
    main()

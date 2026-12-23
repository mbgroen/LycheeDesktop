#!/usr/bin/env python3
"""Gives the page of the disks the colours of Lychee. Calamares has the colours of the
partitions and the icons of the choices inside its program files, without a setting for them,
so this changes them there, on the stick only. Everything keeps its length and its place.

    repaint.py <folder with colours.txt and icons>      as root, in the system of the stick

It stops when a new version of Calamares is not as expected: look then what has changed.
"""
import re
import struct
import subprocess
import sys
from pathlib import Path

look = Path(sys.argv[1])


def one(pattern):
    found = [f for f in Path("/usr/lib").glob(pattern) if not f.is_symlink()]
    if len(found) != 1:
        sys.exit(f"repaint.py: {pattern}: expected one file, found {len(found)}")
    return found[0]


def zstd(data, *options):
    return subprocess.run(["zstd", "-q", "-c", *options], input=data, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL).stdout


# The colours of the partitions (src/modules/partition/gui, ColorUtils.cpp)
file = one("*/calamares/modules/partition/libcalamares_viewmodule_partition.so")
code = file.read_bytes()
for line in (look / "colours.txt").read_text().splitlines():
    old, new = line.split()[:2]
    if len(old) != 7 or len(new) != 7 or code.count(old.encode() + b"\0") != 1:
        sys.exit(f"repaint.py: the colour {old} is not in Calamares once")
    code = code.replace(old.encode() + b"\0", new.encode() + b"\0")
file.write_bytes(code)

# The icons (Qt resources: a length of four bytes, then the picture packed with zstd)
file = one("*/libcalamaresui.so.*.*.*")
code = bytearray(file.read_bytes())
left = {f.stem: f.read_bytes() for f in (look / "icons").glob("*.svg")}
for m in re.finditer(re.escape(b"\x28\xb5\x2f\xfd"), bytes(code)):
    at = m.start()
    size = struct.unpack(">I", code[at - 4:at])[0]
    if not 100 < size < 100000:
        continue
    name = re.search(rb'docname="([^"]+)\.svg"', zstd(bytes(code[at:at + size]), "-d"))
    name = name.group(1).decode() if name else ""
    if name in left:
        # With its unpacked size in the header, which Qt reads
        new = left.pop(name)
        packed = zstd(new, "-19", f"--stream-size={len(new)}", "--no-check")
        if not packed or len(packed) > size:
            sys.exit(f"repaint.py: the icon {name} is too large")
        code[at - 4:at + size] = struct.pack(">I", len(packed)) + packed + bytes(size - len(packed))
if left:
    sys.exit(f"repaint.py: not in Calamares: {', '.join(sorted(left))}")
file.write_bytes(code)

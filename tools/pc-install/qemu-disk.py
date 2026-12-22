#!/usr/bin/env python3
"""Makes the disk of a pretend computer for qemu-test.sh: GPT, with an EFI
partition (the given FAT image) and a partition for the "old system" after it.
And the empty memory for the settings of its firmware (OVMF, 4 MB build), which
Homebrew's QEMU does not always bring along.

    qemu-disk.py DISK SIZE_GB ESP_IMAGE VARS
"""
import struct
import sys
import uuid
import zlib

disk, size, esp = sys.argv[1], int(sys.argv[2]) * 2**30 // 512, sys.argv[3]
with open(esp, "rb") as f:
    image = f.read()
first = 2048
second = first + len(image) // 512
second += -second % 2048
last = size - 34
types = {"esp": "c12a7328-f81f-11d2-ba4b-00a0c93ec93b", "linux": "0fc63daf-8483-4772-8e79-3d69d8477de4"}


def entry(kind, start, end, name, own):
    return struct.pack("<16s16sQQQ72s", uuid.UUID(types[kind]).bytes_le, own,
                       start, end, 0, name.encode("utf-16le"))


part = uuid.uuid4().bytes_le  # of the EFI partition
table = entry("esp", first, second - 1, "EFI System Partition", part)
table += entry("linux", second, last, "", uuid.uuid4().bytes_le)
table = table.ljust(128 * 128, b"\0")
guid = uuid.uuid4().bytes_le


def header(here, other, entries):
    h = struct.pack("<8sIIIIQQQQ16sQIII", b"EFI PART", 0x10000, 92, 0, 0, here, other, 34, last,
                    guid, entries, 128, 128, zlib.crc32(table))
    return (h[:16] + struct.pack("<I", zlib.crc32(h)) + h[20:]).ljust(512, b"\0")


mbr = bytearray(512)
mbr[446:462] = struct.pack("<B3sB3sII", 0, b"\0\2\0", 0xEE, b"\xff\xff\xff", 1, min(size - 1, 2**32 - 1))
mbr[510:] = b"\x55\xaa"
with open(disk, "wb") as f:
    f.truncate(size * 512)
    f.write(bytes(mbr) + header(1, size - 1, 2) + table)
    f.seek(first * 512)
    f.write(image)
    f.seek(second * 512)
    f.write(b"the old system" * 1000)
    f.seek((size - 33) * 512)
    f.write(table + header(size - 1, 1, size - 33))

# As in OvmfPkg/VarStore.fdf.inc of edk2: 264 KB of settings, the rest for safe writing.
volume = bytearray(struct.pack("<16x16sQ4sIHHHBBIIII", uuid.UUID("fff12b8d-7696-4c8b-a985-2747075b4f50").bytes_le,
                               0x84000, b"_FVH", 0x4FEFF, 0x48, 0, 0, 0, 2, 0x84, 0x1000, 0, 0))
struct.pack_into("<H", volume, 50, -sum(struct.unpack("<36H", volume)) & 0xFFFF)
store = struct.pack("<16sIBBHI", uuid.UUID("aaf32c78-947b-439a-a180-2e144ec37792").bytes_le, 0x3FFB8, 0x5A, 0xFE, 0, 0)
working = struct.pack("<16sIIQ", uuid.UUID("9e58292b-7c68-497d-a0ce-6500fd9f1b95").bytes_le, 0x642CAF2C, 0xFFFFFFFE, 0xFE0)


def variable(name, data):
    name = name.encode("utf-16le") + b"\0\0"
    head = struct.pack("<HBBIQ16xIII16s", 0x55AA, 0x3F, 0, 7, 0, 0, len(name), len(data),
                       uuid.UUID("8be4df61-93ca-11d2-aa0d-00e098032b8c").bytes_le)
    v = head + name + data
    return v + b"\xff" * (-len(v) % 4)


# The settings hold what Ubuntu leaves there: itself, as the first to start.
file = "\\EFI\\ubuntu\\shimx64.efi".encode("utf-16le") + b"\0\0"
path = struct.pack("<BBHIQQ16sBB", 4, 1, 42, 1, first, second - first, part, 2, 2)
path += struct.pack("<BBH", 4, 4, 4 + len(file)) + file + b"\x7f\xff\x04\0"
store += variable("Boot0000", struct.pack("<IH", 1, len(path)) + "Ubuntu".encode("utf-16le") + b"\0\0" + path)
store += variable("BootOrder", b"\0\0")
with open(sys.argv[4], "wb") as f:
    f.write((bytes(volume) + store).ljust(0x41000, b"\xff") + working.ljust(0x43000, b"\xff"))

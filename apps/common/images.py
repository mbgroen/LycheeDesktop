"""Images of a whole card or stick (.img and .iso, also packed as .xz, .zst, .gz, .bz2 or .zip):
looking whether a file really is one, how big it is, and reading it. Writing it to a drive is
write_image() of udisks.py. Used by the app Drives."""

import bz2
import gzip
import hashlib
import lzma
import os
import stat
import subprocess
import zipfile
import zlib

from udisks import DriveError

CHUNK = 4 * 1024 ** 2
INSIDE = (".img", ".iso", ".raw", ".wic")            # what is looked for in a .zip
PACKED = ((b"\xfd7zXZ\0", "xz"), (b"\x28\xb5\x2f\xfd", "zst"), (b"\x1f\x8b", "gz"), (b"BZh", "bz2"), (b"PK\x03\x04", "zip"))
BROKEN = (EOFError, OSError, lzma.LZMAError, zlib.error, zipfile.BadZipFile, NotImplementedError, RuntimeError)


def is_image(start):
    """Does a card begin like this? With a partition table or a starter (55 AA), or a CD."""
    return start[510:512] == b"\x55\xaa" or start[32769:32774] == b"CD001"


class Image:
    """One file. prepare() reads a packed one completely, so a damaged download is found, and the
    real size is known, before anything is erased."""

    def __init__(self, path):
        self.path, self.name = path, os.path.basename(path)
        self.size, self.digest = 0, ""
        try:
            self._file = open(path, "rb")
        except OSError:
            raise DriveError("nofile") from None
        with self._file as f:
            self._known = os.fstat(f.fileno())
            if not stat.S_ISREG(self._known.st_mode):
                raise DriveError("notimage")
            start = f.read(8)
        self.kind = next((kind for sign, kind in PACKED if start.startswith(sign)), "")

    def on_drive(self, drive):
        """Is the file itself on this drive?"""
        for volume in drive["volumes"]:
            try:
                if volume["mount"] and os.stat(volume["mount"]).st_dev == self._known.st_dev:
                    return True
            except OSError:
                pass
        return False

    def prepare(self, limit, progress=lambda _part: None, stopped=lambda: False):
        """limit: the size of the drive, in bytes."""
        digest, size, start = hashlib.sha256(), 0, b""
        if not self.kind:
            with open(self.path, "rb") as f:
                start = f.read(CHUNK)
            size = self._known.st_size
        else:
            for chunk in self.chunks(progress):
                if stopped():
                    raise DriveError("stopped")
                start = start or chunk
                if not size and not is_image(start):
                    break
                size += len(chunk)
                digest.update(chunk)
                if size > limit:
                    raise DriveError("toobig")
            self.digest = digest.hexdigest()
        if not is_image(start):
            raise DriveError("notimage")
        if size > limit:
            raise DriveError("toobig")
        self.size = size
        return self

    def chunks(self, progress=lambda _part: None):
        """What has to be on the drive, in pieces of 4 MB. progress(part) hears how far in the file."""
        try:
            with open(self.path, "rb") as raw:
                now = os.fstat(raw.fileno())
                if (now.st_ino, now.st_size, now.st_mtime_ns) != (self._known.st_ino, self._known.st_size, self._known.st_mtime_ns):
                    raise DriveError("damaged")      # another file since we looked
                with self._unpacked(raw) as source:
                    while True:
                        parts, there = [], 0
                        while there < CHUNK:
                            part = source.read(CHUNK - there)
                            if not part:
                                break
                            parts.append(part)
                            there += len(part)
                        if not parts:
                            break
                        # zstd reads from the same open file, so this knows how far it is too
                        progress(os.lseek(raw.fileno(), 0, os.SEEK_CUR) / max(1, now.st_size))
                        yield b"".join(parts)
        except BROKEN as e:
            raise DriveError("damaged", str(e)) from None

    def _unpacked(self, raw):
        if self.kind == "xz":
            return lzma.open(raw)
        if self.kind == "gz":
            return gzip.open(raw)
        if self.kind == "bz2":
            return bz2.open(raw)
        if self.kind == "zst":
            return Zstd(raw)
        if self.kind == "zip":
            packed = zipfile.ZipFile(raw)
            found = [i for i in packed.infolist() if i.filename.lower().endswith(INSIDE) and not i.is_dir()
                     and not i.filename.startswith("__MACOSX")]
            if len(found) != 1 or found[0].flag_bits & 1:       # 1: with a password
                raise DriveError("notimage")
            return packed.open(found[0])
        return raw


class Zstd:
    """Python 3.13 does not know zstd, so the program does it."""
    def __init__(self, raw):
        self._process = subprocess.Popen(["zstd", "-dcq"], stdin=raw, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)

    def __enter__(self):
        return self

    def read(self, count):
        part = self._process.stdout.read(count)
        if not part and self._process.wait():
            raise EOFError("zstd stopped")
        return part

    def __exit__(self, *_args):
        self._process.stdout.close()
        self._process.kill()
        self._process.wait()

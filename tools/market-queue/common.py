"""What the tests of tools/market-queue-test.sh share."""
import os
import time
from pathlib import Path

import guard  # tools/market-safe

guard.only_pretend()
T = Path(os.environ["T"])
failed = []


def check(what, got, want=True):
    print("ok  " if got == want else "FAIL", what, "" if got == want else f"(got {got!r}, not {want!r})", flush=True)
    if got != want:
        failed.append(what)


def lines(name):
    try:
        return (T / name).read_text().splitlines()
    except OSError:
        return []


def asked(word="start"):
    return [line for line in lines("asked") if line.startswith(word)]


def clean():
    for name in ("asked", "told"):
        (T / name).unlink(missing_ok=True)


def until(true, seconds=10):
    end = time.time() + seconds
    while time.time() < end:
        if true():
            return True
        time.sleep(0.05)
    return False


def go(*packages):
    for package in packages:
        (T / f"go-{package}").touch()

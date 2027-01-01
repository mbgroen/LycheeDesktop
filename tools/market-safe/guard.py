"""No test of Market may change the software of the computer it runs on (one did: the queue is a program of its
own, which the replaced functions of a test do not reach). Every test calls one of these before it starts
anything, and stops when it is not safe. tools/market-guard-test.sh proves that.
"""
import os
import shutil
import sys

CHANGING = ("sudo", "su", "pkexec", "apt-get", "apt", "dpkg", "flatpak")
SYSTEM = ("/usr/", "/bin/", "/sbin/", "/opt/", "/snap/")


def stop(why):
    print(f"FAIL  stopped before anything was started: {why}", flush=True)
    sys.exit(3)


def only_pretend():
    """For a test on a computer that is used: the pretend commands have to be the ones found first."""
    if not os.environ.get("LYCHEE_TEST"):
        stop("LYCHEE_TEST is not set")
    for name in CHANGING:
        found = shutil.which(name)
        if not found or os.path.realpath(found).startswith(SYSTEM):
            stop(f"{name} is {found or 'not there'}, not the pretend one")


def only_container():
    """For a test with the real apt and sudo: only in a container of its own."""
    if not os.path.exists("/.dockerenv"):
        stop("this is not a container")

#!/usr/bin/env python3
"""Tests when Automatic is dark (apps/common/sun.py): sunrise and sunset at the place of the
time zone, within three minutes, also where the sun stays up or away.

    tools/sun-test.py
"""
import os
import sys
import time
from datetime import date
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "apps/common"))
import sun                          # noqa: E402

bad = 0


def check(what, right, got=""):
    global bad
    bad += not right
    print(f"{'ok  ' if right else 'FAIL'} {what} {'' if right else got}")


def times(zone, day):
    os.environ["TZ"] = zone
    time.tzset()
    return sun.light(sun.place(sun.zone()), date.fromisoformat(day))


def m(text):
    return int(text[:2]) * 60 + int(text[3:])


for zone, day, rise, sunset in [
        ("Europe/Amsterdam", "2026-12-29", "08:50", "16:34"), ("Europe/Amsterdam", "2026-06-21", "05:18", "22:06"),
        ("Europe/London", "2026-03-20", "06:04", "18:13"), ("America/New_York", "2026-07-04", "05:29", "20:30"),
        ("Australia/Sydney", "2026-12-21", "05:41", "20:05"), ("Atlantic/Reykjavik", "2026-06-21", "02:55", "00:03")]:
    got = times(zone, day)
    check(f"{zone} {day}", all(abs(a - m(b)) <= 3 for a, b in zip(got, (rise, sunset))), got)
check("the sun stays up", times("Arctic/Longyearbyen", "2026-06-21") == (0, 1440))
check("the sun stays away", times("Arctic/Longyearbyen", "2026-12-21") == (0, 0))
check("no place: 7:00 to 20:00", times("UTC", "2026-06-21") == (420, 1200))
check("a name that does not exist", times("Nowhere/../x", "2026-06-21") == (420, 1200))
for what, day, dark, bright in [("a normal day", (530, 990), (0, 529, 990, 1439), (530, 989)),
                                ("sunset after midnight", (175, 3), (3, 174), (0, 2, 175, 1439)),
                                ("light all day", (0, 1440), (), (0, 1439)), ("dark all day", (0, 0), (0, 720, 1439), ())]:
    check(what, all(sun.is_dark(t, *day) for t in dark) and not any(sun.is_dark(t, *day) for t in bright))
odd = []
for line in (sun.ZONES / "zone.tab").read_text().splitlines():
    if not line.startswith("#"):
        where = sun.place(line.split("\t")[2])
        if not where or abs(where[0]) > 90 or abs(where[1]) > 180:
            odd.append(line)
check("every time zone of the list has a place", not odd, odd[:3])
sys.exit(bad > 0)

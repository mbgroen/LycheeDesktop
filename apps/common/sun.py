#!/usr/bin/env python3
"""When the sun rises and sets, for Automatic (Settings → Appearance: dark from sunset to
sunrise). The place is the one of the time zone (Europe/Amsterdam: Amsterdam), from the
list that comes with the time zones, so nobody has to say where they are and nothing is
asked on the internet. Without a place (UTC) it is dark from 20:00 to 7:00.

    sun.py          prints the first and last minute of the day with light: "528 992"
    sun.py times    the same to read: "Europe/Amsterdam 08:48 16:32"

Only Python's own modules are used: the shell runs it as a command.
"""
import math
import os
import re
import sys
from datetime import date, datetime, timedelta, timezone
from functools import lru_cache
from pathlib import Path

ZONES = Path("/usr/share/zoneinfo")
LOCALTIME = Path("/etc/localtime")
FIXED = (7 * 60, 20 * 60)
DAY = 24 * 60


def zone():
    """The name of the time zone, or "" when it has none."""
    name = os.environ.get("TZ", "").lstrip(":")
    if not name:
        try:
            name = os.readlink(LOCALTIME)
        except OSError:
            return ""
    return name.split("zoneinfo/")[-1]


@lru_cache(maxsize=8)       # the login screen asks every few seconds
def place(name):
    """Latitude and longitude of a time zone in degrees, or None."""
    def degrees(text):      # +DDMM, +DDDMM, +DDMMSS or +DDDMMSS
        sign, digits = (-1 if text[0] == "-" else 1), text[1:]
        whole = 3 if len(digits) in (5, 7) else 2
        rest = digits[whole:].ljust(4, "0")
        return sign * (int(digits[:whole]) + int(rest[:2]) / 60 + int(rest[2:]) / 3600)
    try:
        for line in (ZONES / "zone.tab").read_text(encoding="utf-8").splitlines():
            part = line.split("\t")
            if len(part) > 2 and part[2] == name and not line.startswith("#"):
                return tuple(degrees(t) for t in re.fullmatch(r"([+-]\d+)([+-]\d+)", part[1]).groups())
    except (OSError, ValueError, AttributeError):
        pass
    return None


def light(where, day):
    """The first and last minute of that day with light, in local time. The last can be
    past midnight and is then the smaller one; (0, 1440) is light all day, (0, 0) dark."""
    if where is None:
        return FIXED
    latitude, east = where
    # The equation of NOAA / the Astronomical Almanac, good to a minute or two
    n = (day - date(2000, 1, 1)).days - east / 360
    m = math.radians((357.5291 + 0.98560028 * n) % 360)
    centre = 1.9148 * math.sin(m) + 0.02 * math.sin(2 * m) + 0.0003 * math.sin(3 * m)
    along = math.radians((math.degrees(m) + centre + 180 + 102.9372) % 360)
    noon = n + 0.0053 * math.sin(m) - 0.0069 * math.sin(2 * along)      # days since 1 January 2000, 12:00 UTC
    tilt = math.asin(math.sin(along) * math.sin(math.radians(23.4397)))
    lat = math.radians(latitude)
    # -0.833°: the upper edge of the sun on the horizon, with the bending of the air
    angle = (math.sin(math.radians(-0.833)) - math.sin(lat) * math.sin(tilt)) / (math.cos(lat) * math.cos(tilt))
    if angle <= -1:
        return 0, DAY
    if angle >= 1:
        return 0, 0
    half = math.degrees(math.acos(angle)) / 360

    def minute(days):
        t = (datetime(2000, 1, 1, 12, tzinfo=timezone.utc) + timedelta(days=days)).astimezone()
        return t.hour * 60 + t.minute
    return minute(noon - half), minute(noon + half)


def is_dark(minute, rise, sunset):
    """The same as isNight in shell/Theme.qml."""
    if rise <= sunset:
        return minute < rise or minute >= sunset
    return sunset <= minute < rise      # the sun sets after midnight


def today():
    return light(place(zone()), date.today())


def dark_now():
    now = datetime.now()
    return is_dark(now.hour * 60 + now.minute, *today())


if __name__ == "__main__":
    first, last = today()
    if sys.argv[1:] == ["times"]:
        print(zone() or "-", *(f"{t // 60:02}:{t % 60:02}" for t in (first, last)))
    else:
        print(first, last)

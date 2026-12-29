#!/usr/bin/env python3
"""The themes: the five built-in ones (themes/themes.json, which the shell reads too)
and your own, added from a theme file (docs/themes.md). A theme is only a name and
colours, and everything that comes from someone else goes through check().

Your own themes are kept in ~/.config/lychee/themes.json, a list like the built-in
one. The login screen runs as another user, so it gets a copy: lychee-theme sends the
theme to the root helper lychee-system, which checks it here again and writes it.

The scripts of the session use it as a command. Only Python's own modules are used,
since it also runs as root:

    themes.py builtin NAME              exit code 0 when this is a built-in theme
    themes.py own NAME                  prints one of your own themes, or nothing
    themes.py gnome NAME ACCENT         GNOME's own accent colour closest to it
    themes.py palette ACCENT DARK SOFT light|dark [high]
                                        every colour of a theme, as name=#RRGGBB for a script,
                                        and the corners, as radiusSmall=10
    themes.py greeter NAME light|dark|auto   root: the theme of the login screen;
                                        NAME - reads a theme of your own from stdin
"""
import colorsys
import json
import os
import re
import sys
import unicodedata
from datetime import datetime
from pathlib import Path

BUILTIN_FILE = Path(__file__).resolve().parent.parent.parent / "themes" / "themes.json"
DESIGN_FILE = BUILTIN_FILE.with_name("design.json")
GREETER_FILE = Path("/var/lib/lychee/greeter")

FORMAT = 1                  # "lychee-theme": 1 in a theme file
MODES = ("light", "dark", "auto")
SUFFIX = ".lychee-theme"
MAX_SIZE = 64 * 1024        # a theme file is about 1 kB
MAX_OWN = 50
ACCENTS = ("accent", "dark", "soft")
SCENE = ("sky1", "sky2", "sky3", "sun", "hill1", "hill2", "hill3")     # by day and by night

# GNOME's accent colours (gsettings accent-color)
GNOME = {"blue": "#3584E4", "teal": "#2190A4", "green": "#3A944A", "yellow": "#C88800", "orange": "#ED5B00",
         "red": "#E62D42", "pink": "#D56199", "purple": "#9141AC"}


class ThemeError(ValueError):
    """Why something is not a theme: a code, and the part of the file it is about."""
    def __init__(self, code, detail=""):
        super().__init__(f"{code}: {detail}" if detail else code)
        self.code, self.detail = code, detail


def _builtin():
    themes = {}
    for theme in json.loads(BUILTIN_FILE.read_text(encoding="utf-8")):
        themes[theme.pop("name")] = theme
    return themes


THEMES = _builtin()         # name: colours, in the order they are shown
DESIGN = json.loads(DESIGN_FILE.read_text(encoding="utf-8"))    # what is the same in every theme


# ---- the colours to use ---------------------------------------------------------

def mix(a, b, p):
    """Colour a with p (0…1) of colour b, as in shell/Theme.qml."""
    x, y = ([int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in (a, b))
    return "#" + "".join("%02X" % round(c * (1 - p) + d * p) for c, d in zip(x, y))


def palette(theme, night=False, high=False):
    """Every colour for a theme (its day colours), light or dark, as #RRGGBB: the accents
    and the neutral colours, which take a little of the theme along (themes/design.json)."""
    way = ("dark" if night else "light") + (" high" if high else "")
    out = {"accent": theme["accent"], "deep": theme["dark"], "dark": theme["dark"], "soft": theme["soft"]}
    for key, (other, part) in DESIGN["accents"][way].items():
        out[key] = mix(theme["accent"] if night else theme[key], other, part)
    tint = theme["accent"] if night else theme["soft"]
    for key, (colour, *more) in DESIGN["colours"][way].items():
        out[key] = mix(colour, tint, more[0]) if more else colour
    return out


# ---- checking -----------------------------------------------------------------

def check_name(name):
    """The name as we use it. Only letters, digits, spaces and hyphens: it also goes
    into style sheets and settings of other programs."""
    name = unicodedata.normalize("NFC", name).strip() if isinstance(name, str) else ""
    if not 1 <= len(name) <= 30 or not all(unicodedata.category(c)[0] in "LMN" or c in " -" for c in name) \
            or unicodedata.category(name[0])[0] not in "LN":
        raise ThemeError("name")
    if name.casefold() in (n.casefold() for n in THEMES):
        raise ThemeError("builtin", name)
    return name


def _colours(table, keys, where=""):
    out = {}
    for key in keys:
        value = table.get(key)
        if value is None:
            raise ThemeError("missing", where + key)
        if not isinstance(value, str) or not re.fullmatch(r"#[0-9A-Fa-f]{6}", value):
            raise ThemeError("colour", where + key)
        out[key] = value.upper()
    return out


def check(data):
    """A new theme with only the parts we know, all of them checked."""
    if not isinstance(data, dict):
        raise ThemeError("format")
    night = data.get("night")
    if night is None:
        raise ThemeError("missing", "night")
    if not isinstance(night, dict):
        raise ThemeError("colour", "night")
    return {"name": check_name(data.get("name")), **_colours(data, ACCENTS + SCENE),
            "night": _colours(night, SCENE, "night › ")}


def parse(raw):
    """A theme from the bytes of a theme file."""
    if len(raw) > MAX_SIZE:
        raise ThemeError("format")
    try:
        data = json.loads(raw.decode("utf-8-sig"))
    except (ValueError, RecursionError):
        raise ThemeError("format") from None
    if not isinstance(data, dict) or "lychee-theme" not in data:
        raise ThemeError("format")
    if data["lychee-theme"] != FORMAT:
        raise ThemeError("newer")
    return check(data)


def file_text(name, colours):
    """The theme file for these colours."""
    theme = check({**colours, "name": name})
    return json.dumps({"lychee-theme": FORMAT, **theme}, indent=2, ensure_ascii=False) + "\n"


def contrast(a, b):
    """How well two colours can be told apart, 1 to 21 (WCAG)."""
    def light(colour):
        parts = [int(colour[i:i + 2], 16) / 255 for i in (1, 3, 5)]
        r, g, b = (p / 12.92 if p <= 0.04045 else ((p + 0.055) / 1.055) ** 2.4 for p in parts)
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    high, low = sorted((light(a), light(b)), reverse=True)
    return (high + 0.05) / (low + 0.05)


def hard_to_read(theme):
    """White text on the accent, or the dark accent on the soft one, is hard to read."""
    return contrast("#FFFFFF", theme["accent"]) < 3 or contrast("#FFFFFF", theme["dark"]) < 4.5 \
        or contrast(theme["dark"], theme["soft"]) < 4.5


# ---- your own themes ------------------------------------------------------------

def own_file():
    return Path.home() / ".config" / "lychee" / "themes.json"


def load_own():
    """Your own themes, name: colours. What is not right in the file is left out."""
    themes = {}
    try:
        data = json.loads(own_file().read_text(encoding="utf-8"))
    except (OSError, ValueError, RecursionError):
        return themes
    for entry in data if isinstance(data, list) else []:
        try:
            theme = check(entry)
        except ThemeError:
            continue
        themes[theme.pop("name")] = theme
    return themes


def _write(path, text, mode=0o644):
    """All of it or nothing, also when the power goes."""
    new = path.with_name(path.name + ".new")
    with open(new, "w", encoding="utf-8") as f:
        f.write(text)
        f.flush()
        os.fsync(f.fileno())
    os.chmod(new, mode)
    os.replace(new, path)


def save_own(themes):
    path = own_file()
    path.parent.mkdir(parents=True, exist_ok=True)
    _write(path, json.dumps([{"name": n, **t} for n, t in themes.items()], indent=1, ensure_ascii=False) + "\n")


def add(theme):
    """Adds a checked theme. One with the same name is replaced; True when it was."""
    themes = load_own()
    colours = dict(theme)
    name = colours.pop("name")
    old = next((n for n in themes if n.casefold() == name.casefold()), None)
    if old is None and len(themes) >= MAX_OWN:
        raise ThemeError("many")
    if old not in (None, name):         # only the capitals differ
        del themes[old]
    themes[name] = colours
    save_own(themes)
    return old is not None


# ---- the login screen -------------------------------------------------------------

def is_night(mode, hour=None):
    """Whether it is dark now; automatic is dark from 20:00 to 7:00, as in shell/Theme.qml."""
    if mode == "auto":
        hour = datetime.now().hour if hour is None else hour
        return hour >= 20 or hour < 7
    return mode == "dark"


def write_greeter(name, mode, raw=b""):
    """For root: which theme the login screen shows. A built-in one by its name
    ("Kiwi dark"), one of your own with all its colours. With "auto" the login screen
    looks at the clock itself."""
    if mode not in MODES:
        raise ThemeError("mode")
    if name == "-":
        text = json.dumps({"mode": mode, "theme": parse(raw)}, ensure_ascii=False)
    elif name in THEMES:
        text = f"{name} {mode}"
    else:
        raise ThemeError("unknown")
    GREETER_FILE.parent.mkdir(parents=True, exist_ok=True)
    _write(GREETER_FILE, text + "\n")


def read_greeter():
    """The colours for the login screen, and its mode: light, dark or auto."""
    try:
        text = GREETER_FILE.read_text(encoding="utf-8")
        if text.startswith("{"):
            saved = json.loads(text)
            mode = saved.get("mode")
            return check(saved.get("theme")), mode if mode in MODES else "light"
    except (OSError, ValueError, RecursionError):
        text = ""
    words = text.split()
    return THEMES.get(words[0] if words else "", THEMES["Lychee"]), words[1] if words[1:2] and words[1] in MODES else "light"


# ---- as a command -----------------------------------------------------------------

def gnome_accent(name, accent):
    if name in THEMES:
        return THEMES[name]["gnome"]

    def hls(colour):
        return colorsys.rgb_to_hls(*(int(colour[i:i + 2], 16) / 255 for i in (1, 3, 5)))
    hue, _light, strength = hls(accent)
    if strength < 0.15:
        return "slate"
    return min(GNOME, key=lambda n: min(abs(hls(GNOME[n])[0] - hue), 1 - abs(hls(GNOME[n])[0] - hue)))


def main(args):
    try:
        if len(args) == 2 and args[0] == "builtin":
            return 0 if args[1] in THEMES else 1
        if len(args) == 2 and args[0] == "own":
            theme = load_own().get(args[1])
            if theme:
                sys.stdout.reconfigure(encoding="utf-8")
                print(file_text(args[1], theme), end="")
            return 0
        if len(args) == 3 and args[0] == "gnome" and re.fullmatch(r"#[0-9A-Fa-f]{6}", args[2]):
            print(gnome_accent(args[1], args[2]))
            return 0
        if len(args) in (5, 6) and args[0] == "palette" and all(re.fullmatch(r"#[0-9A-Fa-f]{6}", c) for c in args[1:4]):
            theme = dict(zip(ACCENTS, args[1:4]))
            for key, colour in palette(theme, args[4] == "dark", args[5:] == ["high"]).items():
                print(f"{key}={colour}")
            for key, pixels in DESIGN["radius"].items():    # for the GTK theme (lychee-theme)
                print(f"radius{key.capitalize()}={pixels}")
            return 0
        if len(args) == 3 and args[0] == "greeter":
            write_greeter(args[1], args[2], sys.stdin.buffer.read(MAX_SIZE + 1) if args[1] == "-" else b"")
            return 0
    except ThemeError as e:
        print(f"Not a theme for Lychee ({ascii(str(e))}).", file=sys.stderr)
        return 2
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

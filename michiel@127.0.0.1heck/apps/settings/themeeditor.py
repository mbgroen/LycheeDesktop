"""Settings → Appearance → Change the colours: a theme of your own, made from the one in
use. The other colours move along with the theme colour until you change them yourself."""

import colorsys
import re

from PySide6.QtCore import QObject, Property, Signal, Slot

import themes
from lychee_app import _

KEYS = [*themes.ACCENTS, *themes.SCENE, *("night." + k for k in themes.SCENE)]


def hls(colour):
    return colorsys.rgb_to_hls(*(int(colour[i:i + 2], 16) / 255 for i in (1, 3, 5)))


def code(hue, light, strength):
    return "#" + "".join("%02X" % round(c * 255) for c in colorsys.hls_to_rgb(hue % 1, light, strength))


def flat(theme):
    """All colours of a theme by one name each: accent … hill3, night.sky1 … night.hill3."""
    return {k: (theme["night"][k[6:]] if k.startswith("night.") else theme[k]).upper() for k in KEYS}


def follow(base, accent):
    """The colours of a theme when its theme colour becomes this one. Light and dark stay
    as they are, so the landscape keeps its depth, and every hue turns along. The further
    the theme colour turns, the closer the others come to it: what goes well with red
    (a purple night) does not go well with blue when it is only turned (an olive one).
    Text stays readable."""
    if accent == base["accent"]:
        return dict(base)
    (hue, light, strength), (old_hue, old_light, old_strength) = hls(accent), hls(base["accent"])
    turn = (hue - old_hue + 0.5) % 1 - 0.5
    near = 1 - 0.7 * min(1, abs(turn) * 12)          # from 30 degrees on: 0.3 of the distance
    out = {}
    for key, colour in base.items():
        h, l, s0 = hls(colour)
        s = min(1, s0 * strength / old_strength) if old_strength > 0.02 else strength * 0.6
        away = (h - old_hue + 0.5) % 1 - 0.5 if s0 else 0
        out[key] = code(hue + away * near, l, s)
    out["accent"] = accent
    h, l, s = hls(out["dark"])
    l = min(l * light / old_light if old_light > 0.02 else l, 0.45)
    while l > 0.02 and min(themes.contrast("#FFFFFF", code(h, l, s)), themes.contrast(code(h, l, s), out["soft"])) < 4.6:
        l *= 0.95
    out["dark"] = code(h, l, s)
    return out


class ThemeEditor(QObject):
    changed = Signal()
    saved = Signal()

    def __init__(self, look):
        super().__init__(look)
        self._look = look
        self._open = False
        self._name = ""                 # the theme it started from
        self._base = flat(themes.THEMES["Lychee"])
        self._colours = dict(self._base)
        self._mine = set()              # changed by hand: these do not move along
        self._key = "accent"
        self._hls = hls(self._base["accent"])       # kept: black, white and grey have no hue of their own

    @Slot()
    def start(self):
        """From the theme in use (also to start again)."""
        self._name, colours = self._look.current()
        self._base = flat(colours)
        self._colours = dict(self._base)
        self._mine = set()
        self._open = True
        self.pick("accent")

    @Slot()
    def close(self):
        self._open = False
        self.changed.emit()

    @Slot(str)
    def pick(self, key):
        if key in KEYS:
            self._key = key
            self._hls = hls(self._colours[key])
            self.changed.emit()

    def _set(self, colour):
        self._colours[self._key] = colour
        self._mine.add(self._key)
        if self._key == "accent":
            along = follow(self._base, colour)
            self._colours.update({k: c for k, c in along.items() if k not in self._mine})
        self.changed.emit()

    @Slot(str, float)
    def slide(self, what, value):
        value = max(0.0, min(1.0, value))
        h, l, s = self._hls
        self._hls = {"hue": (value, l, s), "light": (h, value, s), "strength": (h, l, value)}[what]
        self._set(code(*self._hls))

    @Slot(str, result=bool)
    def type(self, text):
        """A colour code, with or without the #."""
        text = "#" + text.strip().lstrip("#").upper()
        if not re.fullmatch(r"#[0-9A-F]{6}", text):
            self._look.failed.emit(_("Write a colour as # and six digits or letters, like #B8304F."))
            return False
        if text != self._colours[self._key]:
            self._hls = hls(text)
            self._set(text)
        return True

    @Slot(str)
    def save(self, name):
        """Adds it as a theme of your own (or updates the one it started from) and uses it."""
        if self._look.keepTheme(name, self._theme(), self._name):
            self._open = False
            self.changed.emit()
            self.saved.emit()

    def _theme(self):
        theme = {k: c for k, c in self._colours.items() if "." not in k}
        theme["night"] = {k: self._colours["night." + k] for k in themes.SCENE}
        return theme

    def _warning(self):
        c = self._colours
        if themes.contrast("#FFFFFF", c["accent"]) < 3:
            return _("White text is hard to read on the theme colour. Make it darker.")
        if themes.contrast("#FFFFFF", c["dark"]) < 4.5 or themes.contrast(c["dark"], c["soft"]) < 4.5:
            return _("Text is hard to read: make the dark shade darker or the light shade lighter.")
        return ""

    isOpen = Property(bool, lambda self: self._open, notify=changed)
    basedOn = Property(str, lambda self: self._name, notify=changed)
    colours = Property("QVariantMap", _theme, notify=changed)
    flatColours = Property("QVariantMap", lambda self: self._colours, notify=changed)
    key = Property(str, lambda self: self._key, notify=changed)
    colour = Property(str, lambda self: self._colours[self._key], notify=changed)
    hue = Property(float, lambda self: self._hls[0], notify=changed)
    light = Property(float, lambda self: self._hls[1], notify=changed)
    strength = Property(float, lambda self: self._hls[2], notify=changed)
    warning = Property(str, _warning, notify=changed)

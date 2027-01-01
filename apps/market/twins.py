"""Which app of apt and which of Flathub are the same one, so that Market shows it once with a choice.

Rather too few than too many: two different programs on one card would be worse than one program on two. So the
same name alone is not enough (there are several called Sudoku); the same website has to go with it."""
import re
from urllib.parse import urlsplit

# What the lists do not tell: packages of Raspberry Pi without an entry in the catalogue, and a suite that is
# one app on Flathub and many in apt (the package "libreoffice" brings all of them).
BY_HAND = {"firefox": "org.mozilla.firefox", "rpi-imager": "org.raspberrypi.rpi-imager", "libreoffice": "org.libreoffice.LibreOffice"}
SUITES = {"libreoffice": "libreoffice-common"}      # a package that only brings others: the one with its menu entry
# Sites with the projects of many people: there the folder counts too
SHARED = ("github.com", "gitlab.com", "gitlab.gnome.org", "codeberg.org", "sourceforge.net", "bitbucket.org", "launchpad.net")


def plain_id(text):
    return re.sub(r"\.desktop$", "", str(text or "")).lower()


def plain_name(text):
    return re.sub(r"[\W_]+", "", (text or "").lower())


def site(address):
    try:
        parts = urlsplit(address or "")
        host = (parts.hostname or "").removeprefix("www.")
    except ValueError:
        return ""
    return host + parts.path.rstrip("/").lower() if host in SHARED else host


def pairs(apt, flat):
    """{package of apt: package of Flathub}, each of them once. apt and flat: apps as Market has them, with "ids"
    (every id the app goes by) and "title" (its name in English)."""
    found, taken = {}, set()

    def join(a, candidates):
        candidates = [f for f in candidates if f["package"] not in taken]
        if a["package"] in found or not candidates:
            return
        # gPodder has two with the same old id: the one with the same name
        best = next((f for f in candidates if plain_name(f.get("title")) == plain_name(a.get("title"))), candidates[0])
        found[a["package"]] = best["package"]
        taken.add(best["package"])

    by_package = {f["package"].partition(":")[2]: f for f in flat}
    by_id, by_name = {}, {}
    for f in flat:
        for i in {plain_id(i) for i in [*(f.get("ids") or []), f["package"].partition(":")[2]]}:
            by_id.setdefault(i, []).append(f)
        by_name.setdefault(plain_name(f.get("title")), []).append(f)
    for a in apt:
        if BY_HAND.get(a["package"]) in by_package:
            join(a, [by_package[BY_HAND[a["package"]]]])
    for a in apt:
        join(a, [f for i in a.get("ids") or [] for f in by_id.get(plain_id(i), [])])
    for a in apt:
        home, name = site(a.get("homepage")), plain_name(a.get("title"))
        if home and name:
            join(a, [f for f in by_name.get(name, []) if site(f.get("homepage")) == home])
    return found

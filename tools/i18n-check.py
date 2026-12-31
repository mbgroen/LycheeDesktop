#!/usr/bin/env python3
"""Check the translations of every language: texts in the code without a
translation, translations that are no longer used, placeholders (%1, %s) and
tags that differ from the English, unfinished plurals, menu entries without
Name[..], and help that does not have the topics and pictures of en.md.

    tools/i18n-check.py              all languages
    tools/i18n-check.py nl de        only Dutch and German
    tools/i18n-check.py --same de    also list the texts that are the same as the English

The code is English. Each part has its own i18n/<language>.json (the apps
also use the shared one in apps/common/i18n) with
"English": "translation" (for a plural: "singular": ["singular", "plural"]; three
forms for Polish, Czech, Slovak, Russian and Ukrainian: one, a few, many).
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PARTS = {   # translation folder: the code that uses it
    "shell/i18n": ["shell/*.qml", "shell/pi/*.qml"],
    "apps/common/i18n": ["apps/common/*.py", "apps/common/qml/*.qml"],
    "apps/pilab/i18n": ["apps/pilab/*.py", "apps/pilab/qml/*.qml"],
    "apps/settings/i18n": ["apps/settings/*.py", "apps/settings/qml/*.qml",
                           "session/labwc/shortcuts.json", "apps/settings/pages.json"],
    "apps/market/i18n": ["apps/market/*.py", "apps/market/qml/*.qml", "apps/market/picks.json"],
    "apps/backup/i18n": ["apps/backup/*.py", "apps/backup/qml/*.qml"],
    "apps/drives/i18n": ["apps/drives/*.py", "apps/drives/qml/*.qml"],
    "apps/camera/i18n": ["apps/camera/*.py", "apps/camera/qml/*.qml"],
    "apps/photos/i18n": ["apps/photos/*.py", "apps/photos/qml/*.qml"],
    "apps/assistant/i18n": ["apps/assistant/*.py", "apps/assistant/qml/*.qml"],
    "apps/music/i18n": ["apps/music/*.py", "apps/music/qml/*.qml"],
    "apps/greeter/i18n": ["apps/greeter/*.py", "apps/greeter/qml/*.qml"],
    "apps/setup/i18n": ["apps/setup/*.py", "apps/setup/qml/*.qml"],
}
THREE_FORMS = ("pl", "cs", "sk", "ru", "uk")
SHARED = "apps/common/i18n"   # the apps also use these translations
STRING = r'"((?:[^"\\]|\\.)*)"'
CALLS = [re.compile(r'\b(?:qsTr|I18n\.tr|_|words)\(\s*' + STRING),   # words(): search words in Apps.qml
         re.compile(r'\bI18n\.trn\(\s*' + STRING)]
PLACEHOLDER = re.compile(r"%(?:\([a-z_]+\)[sd]|[0-9]|[sdn])?")
TAG = re.compile(r"</?[a-zA-Z][^<>]*>")
DESKTOP = ["apps/*/*.desktop", "session/lychee.desktop"]
LABEL = re.compile(r'"(?:label|words|says|summary|description)"\s*:\s*' + STRING)   # data files: what Settings translates of them


def unescape(s):
    return s.encode().decode("unicode_escape").encode("latin-1").decode()


def texts(patterns):
    found = {}
    for pattern in patterns:
        for path in sorted(ROOT.glob(pattern)):
            for n, line in enumerate(path.read_text().splitlines(), 1):
                if line.lstrip().startswith(("//", "#")):
                    continue
                for call in (CALLS if path.suffix != ".json" else [LABEL]):
                    for m in call.finditer(line):
                        found.setdefault(unescape(m.group(1)), f"{path.relative_to(ROOT)}:{n}")
    return found


def marks(text):
    """What a translation has to keep: placeholders, tags and line breaks."""
    return sorted(PLACEHOLDER.findall(text)), sorted(TAG.findall(text)), text.count("\n")


def languages():
    return sorted({f.stem for folder in PARTS for f in (ROOT / folder).glob("*.json")})


def load(path):
    def unique(pairs):
        keys = [k for k, _ in pairs]
        if len(keys) != len(set(keys)):
            raise ValueError("a key is there twice")
        return dict(pairs)
    return json.loads(path.read_text(), object_pairs_hook=unique)


def check_tables(lang, show_same):
    problems, same = 0, []
    reference = {folder: load(ROOT / folder / "nl.json") for folder in PARTS}
    for folder, patterns in PARTS.items():
        used = texts(patterns)
        try:
            table = load(ROOT / folder / (lang + ".json"))
        except (OSError, ValueError) as e:
            print(f"{folder}/{lang}.json: {e}")
            problems += 1
            continue
        shared = {}
        if folder.startswith("apps/") and folder != SHARED:
            try:
                shared = load(ROOT / SHARED / (lang + ".json"))
            except (OSError, ValueError):
                pass
        missing = [t for t in used if not table.get(t) and not shared.get(t)]
        unused = [t for t in table if t not in used]
        bad = []
        for text, value in table.items():
            dutch = reference[folder].get(text)
            if isinstance(dutch, list) != isinstance(value, list):
                bad.append(("plural", text))
                continue
            forms = value if isinstance(value, list) else [value]
            if isinstance(value, list) and (len(value) != (3 if lang in THREE_FORMS else 2) or not all(value)):
                bad.append(("plural", text))
                continue
            # the singular is the English key; the plural's placeholders are those of the Dutch plural
            wanted = [text] + ([dutch[1]] * (len(value) - 1) if isinstance(value, list) else [])
            if isinstance(value, list) and lang in ("ru", "uk"):
                wanted[0] = dutch[1]     # also used for 21, 31…: it keeps the number
            # in a singular the number may be written out ("1 update" for "%n update(s)")
            def kept(f, w, one):
                got, want = marks(f), marks(w)
                if one:
                    got, want = [[[p for p in m[0] if p not in ("%n", "%1")]] + list(m[1:]) for m in (got, want)]
                return got == want
            if not all(kept(f, w, i == 0 and isinstance(value, list) and lang not in ("ru", "uk")) for i, (f, w) in enumerate(zip(forms, wanted))):
                bad.append(("marks", text))
            if value == text:
                same.append(text)
        print(f"{folder}/{lang}.json: {len(used)} texts, {len(missing)} missing, {len(unused)} unused, {len(bad)} wrong")
        for t in missing:
            print(f"  missing  {used[t]}: {t}")
        for t in unused:
            print(f"  unused   {t}")
        for kind, t in bad:
            print(f"  {kind:8} {t!r}: {table[t]!r}")
        problems += len(missing) + len(unused) + len(bad)
    if show_same:
        for t in dict.fromkeys(same):
            print(f"  same as English ({lang}): {t!r}")
    return problems


def check_desktop(lang):
    problems = 0
    for pattern in DESKTOP:
        for path in sorted(ROOT.glob(pattern)):
            lines = path.read_text().splitlines()
            have = {line.split("=", 1)[0] for line in lines if "=" in line}
            for key in sorted(k[:-4] for k in have if k.endswith("[nl]")):
                if f"{key}[{lang}]" not in have:
                    print(f"  missing  {path.relative_to(ROOT)}: {key}[{lang}]")
                    problems += 1
    return problems


def shape(path):
    """Of every help topic: its pages and pictures."""
    topics = []
    for line in path.read_text().splitlines():
        if line.startswith("## "):
            topics.append(([], []))
        elif topics and re.fullmatch(r"<!--\s*pages:.*-->", line.strip()):
            topics[-1][0].extend(line.split(":", 1)[1].replace("-->", "").split())
        elif topics and line.startswith("!["):
            # Dutch has pictures of its own; the other languages show the English ones
            topics[-1][1].append(line.rsplit("(", 1)[1].replace("-nl.png", ".png"))
    return topics


def check_help(lang):
    problems = 0
    for english in sorted(ROOT.glob("apps/*/help/en.md")):
        path = english.with_name(lang + ".md")
        name = path.relative_to(ROOT)
        if not path.is_file():
            print(f"  missing  {name}")
            problems += 1
        elif shape(path) != shape(english):
            print(f"  wrong    {name}: not the topics, pages and pictures of en.md")
            problems += 1
    return problems


def main():
    args = sys.argv[1:]
    show_same = "--same" in args
    only = [a for a in args if a != "--same"] or languages()
    problems = 0
    for lang in only:
        problems += check_tables(lang, show_same) + check_desktop(lang) + check_help(lang)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Check the translations: which texts in the code have no translation yet,
and which translations are no longer used.

    tools/i18n-check.py            all languages
    tools/i18n-check.py nl         only Dutch

The code is English. Each part has its own i18n/<language>.json (the apps
also use the shared one in apps/common/i18n) with
"English": "translation" (for a plural: "singular": ["singular", "plural"]).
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
                           "session/labwc/shortcuts.json"],
    "apps/market/i18n": ["apps/market/*.py", "apps/market/qml/*.qml"],
    "apps/music/i18n": ["apps/music/*.py", "apps/music/qml/*.qml"],
    "apps/greeter/i18n": ["apps/greeter/*.py", "apps/greeter/qml/*.qml"],
    # Setup also shows the drop-down list of Settings
    "apps/setup/i18n": ["apps/setup/*.py", "apps/setup/qml/*.qml", "apps/settings/qml/Choice.qml"],
}
SHARED = "apps/common/i18n"   # the apps also use these translations
STRING = r'"((?:[^"\\]|\\.)*)"'
CALLS = [re.compile(r'\b(?:qsTr|I18n\.tr|_|words)\(\s*' + STRING),   # words(): search words in Apps.qml
         re.compile(r'\bI18n\.trn\(\s*' + STRING)]
LABEL = re.compile(r'"label"\s*:\s*' + STRING)   # data files: the labels Settings translates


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


def main():
    only = sys.argv[1:]
    problems = 0
    for folder, patterns in PARTS.items():
        used = texts(patterns)
        for file in sorted((ROOT / folder).glob("*.json")):
            lang = file.stem
            if only and lang not in only:
                continue
            table = json.loads(file.read_text())
            shared = {}
            if folder.startswith("apps/") and folder != SHARED:
                try:
                    shared = json.loads((ROOT / SHARED / file.name).read_text())
                except OSError:
                    pass
            missing = [t for t in used if not table.get(t) and not shared.get(t)]
            unused = [t for t in table if t not in used]
            bad = [t for t, v in table.items() if isinstance(v, str) and t.count("%") != v.count("%")]
            print(f"{folder}/{lang}.json: {len(used)} texts, {len(missing)} missing, {len(unused)} unused")
            for t in missing:
                print(f"  missing  {used[t]}: {t}")
            for t in unused:
                print(f"  unused   {t}")
            for t in bad:
                print(f"  check %  {t}")
            problems += len(missing) + len(unused) + len(bad)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())

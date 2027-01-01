"""No text field without the menu for copying and pasting (EditMenu.qml): python3 tools/copy-paste/check.py"""
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parents[2])
WITHOUT = {"shell/lock.qml"}       # on purpose: no pasting at a locked screen
found, bad = 0, []
for path in sorted([*ROOT.glob("apps/**/*.qml"), *ROOT.glob("shell/**/*.qml")]):
    name, text = str(path.relative_to(ROOT)), path.read_text()
    if name in WITHOUT:
        continue
    for m in re.finditer(r"^(?!\s*//).*?\b(TextField|TextInput|TextArea|TextEdit)\s*\{", text, re.M):
        depth, i = 1, m.end()
        while depth and i < len(text):
            depth += {"{": 1, "}": -1}.get(text[i], 0)
            i += 1
        found += 1
        if "EditMenu {" not in text[m.end():i]:
            bad.append(f"{name}:{text.count(chr(10), 0, m.start()) + 1}")
print(f"ok   {found} fields, each with the menu" if not bad else "FAIL without EditMenu: " + ", ".join(bad))
sys.exit(bool(bad))

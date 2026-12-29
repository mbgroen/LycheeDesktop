"""Tests what a theme file may hold (apps/common/themes.py) and what the login screen gets,
with bad files too. Runs anywhere, in a HOME of its own; part of tools/themes-test.sh.

    python3 files.py <lychee folder>
"""
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

code = Path(sys.argv[1])
os.environ["HOME"] = tempfile.mkdtemp()
sys.path.insert(0, str(code / "apps/common"))
import themes as t  # noqa: E402

failed = 0


def check(what, got, wanted=True):
    global failed
    failed += got != wanted
    if got != wanted:
        print(f"FAIL files: {what}: {got!r}, not {wanted!r}")


def refused(raw):
    try:
        t.parse(raw if isinstance(raw, bytes) else json.dumps(raw).encode())
        return ""
    except t.ThemeError as e:
        return e.code


mango = json.loads(re.search(r"```json\n(.*?)```", (code / "docs/themes.md").read_text(), re.S)[1])
good = t.parse(json.dumps(mango).encode())
check("the example of the documentation", good["name"], "Mango")
check("the example is easy to read", t.hard_to_read(good), False)
check("saving and reading again", t.parse(t.file_text("Mango", {k: v for k, v in good.items() if k != "name"}).encode()), good)
check("a byte order mark", refused(b"\xef\xbb\xbf" + json.dumps(mango).encode()), "")
check("unknown parts are left out", "x" in t.parse(json.dumps({**mango, "x": "y"}).encode()), False)
check("built-in themes pass the check too", [refused({**c, "name": "Test", "lychee-theme": 1}) for c in t.THEMES.values()], [""] * 5)

for what, change, code_ in [
        ("a built-in name", {"name": "kiwi"}, "builtin"), ("no name", {"name": ""}, "name"), ("a long name", {"name": "a" * 31}, "name"),
        ("a name with a quote", {"name": 'a"b'}, "name"), ("a name with a new line", {"name": "a\nb"}, "name"),
        ("a name with markup", {"name": "<b>x"}, "name"), ("a comment in CSS", {"name": "a*/b"}, "name"), ("a path", {"name": "../x"}, "name"),
        ("an option as a name", {"name": "-x"}, "name"), ("a number as a name", {"name": 5}, "name"),
        ("a colour in words", {"accent": "red"}, "colour"), ("a colour with more", {"accent": "#B45309;x"}, "colour"),
        ("a colour with a new line", {"accent": "#B45309\n"}, "colour"), ("a list as a colour", {"accent": ["#B45309"]}, "colour"),
        ("a colour missing", {"accent": None}, "missing"), ("no night", {"night": None}, "missing"), ("a text as night", {"night": "x"}, "colour"),
        ("a colour of the night", {"night": {**mango["night"], "sun": "x"}}, "colour"), ("a newer file", {"lychee-theme": 2}, "newer")]:
    check(what, refused({**mango, **change}), code_)
for what, raw in [("not a theme", b"{}"), ("empty", b""), ("a picture", b"\x89PNG\r\n\xff\xfe"), ("a list", b"[]"),
                  ("very deep", b"[" * 60000), ("very large", b" " * (t.MAX_SIZE + 1))]:
    check(what, refused(raw), "format")
check("names in other scripts", [refused({**mango, "name": n}) for n in ("Crème brûlée", "Cre\u0300me", "芒果", "आम")], [""] * 4)

# your own themes
check("adding", t.add(dict(good)), False)
check("adding again updates", t.add({**good, "accent": "#112233"}), True)
check("other capitals update too", (t.add({**good, "name": "MANGO"}), list(t.load_own())), (True, ["MANGO"]))
saved = json.loads(t.own_file().read_text())
t.own_file().write_text(json.dumps(saved + [{"name": "Bad", "accent": "x"}, 3, {**good, "name": "Kiwi"}]))
check("bad ones in the list are skipped", list(t.load_own()), ["MANGO"])
t.own_file().write_text("{broken")
check("a broken list", t.load_own(), {})
t.save_own({f"Theme {n}": {k: v for k, v in good.items() if k != "name"} for n in range(t.MAX_OWN)})
try:
    t.add(dict(good))
    check("too many", False)
except t.ThemeError as e:
    check("too many", e.code, "many")

# the login screen
t.GREETER_FILE = Path(os.environ["HOME"]) / "state" / "greeter"
check("no choice yet", t.read_greeter(), (t.THEMES["Lychee"], "light"))
t.write_greeter("Kiwi", "dark")
check("a built-in theme", (t.GREETER_FILE.read_text(), t.read_greeter()), ("Kiwi dark\n", (t.THEMES["Kiwi"], "dark")))
t.write_greeter("Kiwi", "auto")
check("automatic", t.read_greeter(), (t.THEMES["Kiwi"], "auto"))
check("automatic is dark from 20:00 to 7:00", [h for h in range(24) if t.is_night("auto", h)], [*range(7), *range(20, 24)])
check("light and dark do not look at the clock", (t.is_night("light", 23), t.is_night("dark", 12)), (False, True))
t.write_greeter("-", "light", json.dumps(mango).encode())
check("an own theme", t.read_greeter(), (good, "light"))
t.write_greeter("-", "auto", json.dumps(mango).encode())
check("an own theme, automatic", t.read_greeter(), (good, "auto"))
check("everyone may read it", oct(t.GREETER_FILE.stat().st_mode & 0o777), "0o644")
before = t.GREETER_FILE.read_text()
for args in [("Mango", "light"), ("Kiwi", "x"), ("-", "dark", b"{}"), ("../x", "dark")]:
    try:
        t.write_greeter(*args)
        check(f"refused: {args}", False)
    except t.ThemeError:
        check("what was there stays", t.GREETER_FILE.read_text(), before)
for bad in ("", "Nope dark", '{"mode": "dark"}', '{"theme": 1', "{" * 9):
    t.GREETER_FILE.write_text(bad)
    check(f"a broken file {bad!r}", t.read_greeter()[0], t.THEMES["Lychee"])

# as the scripts use it
command = [sys.executable, "-I", "-B", str(code / "apps/common/themes.py")]
check("builtin", [subprocess.run([*command, "builtin", n]).returncode for n in ("Kiwi", "Nope")], [0, 1])
check("own", json.loads(subprocess.run([*command, "own", "Theme 3"], capture_output=True).stdout)["accent"], good["accent"])
check("own, built-in name", subprocess.run([*command, "own", "Kiwi"], capture_output=True).stdout, b"")
check("gnome", subprocess.run([*command, "gnome", "Mango", "#B45309"], capture_output=True, text=True).stdout, "orange\n")
print("ok   files" if not failed else f"{failed} failed")
sys.exit(failed > 0)

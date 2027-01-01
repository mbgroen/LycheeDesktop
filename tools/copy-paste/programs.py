"""Copies and pastes between programs, off-screen; run by tools/copy-paste-test.sh.

    python3 programs.py <lychee folder> <folder for the pictures> between|keep|terminal|office|shell|lock"""
import os
import subprocess
import sys
import time
import traceback
from pathlib import Path
from shutil import which

code, out, part = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
here = Path(__file__).resolve().parent
sys.path[:0] = [str(here), str(here.parent / "desktop-icons")]
from hands import RIGHT_BUTTON, Hands   # noqa: E402

home, failed, started = Path.home(), 0, []


def check(what, got, wanted=True):
    global failed
    ok = got == wanted
    failed += not ok
    print(("ok   " if ok else "FAIL ") + f"{part}: {what}" + ("" if ok else f": {got!r}, not {wanted!r}"), flush=True)


def go(*command, wait=2.5, **env):
    p = subprocess.Popen(command, env={**os.environ, **env}, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    started.append(p)
    time.sleep(wait)
    return p


def end(p):
    p.terminate()
    try:
        p.wait(3)
    except subprocess.TimeoutExpired:
        p.kill()
        p.wait()
    time.sleep(0.8)


def until(test, wanted, seconds=5):
    stop = time.time() + seconds
    while time.time() < stop and test() != wanted:
        time.sleep(0.1)
    return test()


def copied(*more):
    return subprocess.run(["timeout", "3", "wl-paste", "--no-newline", *more], capture_output=True).stdout.decode(errors="replace")


def copy(text):
    # The type by name: wl-copy guesses, and then a text that begins with "From " is a mailbox
    subprocess.run(["wl-copy", "--type", "text/plain"], input=text if isinstance(text, bytes) else text.encode(), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(0.5)


def stop_ours(name):
    """Only in this session: another part, or the desktop of a real person, has one too."""
    for p in subprocess.run(["pgrep", "-u", str(os.getuid()), "-x", name], capture_output=True, text=True).stdout.split():
        try:
            if f"XDG_RUNTIME_DIR={os.environ['XDG_RUNTIME_DIR']}\0".encode() in Path(f"/proc/{p}/environ").read_bytes():
                os.kill(int(p), 15)
        except OSError:
            pass


def picture(name):
    subprocess.run(["grim", str(out / f"copy-paste-{name}.png")])


def ours(text=""):
    """A window of ours with one field (apps/common), which writes what is in it to a file."""
    (home / "field.txt").write_text("")
    return go(sys.executable, "-B", str(here / "field.py"), str(code), str(home / "field.txt"), text)


def field():
    return (home / "field.txt").read_text()


def note(name, text, **env):
    path = home / name
    path.write_text(text)
    return go("mousepad", "--disable-server", str(path), **env), path


def between(hand):
    """A note, a program on Xwayland and the terminal, with an app of ours; the note is closed before pasting."""
    for what, env in (("a note", {"GDK_BACKEND": "wayland"}), ("a program on Xwayland", {"GDK_BACKEND": "x11"})):
        p, _ = note("from.txt", "Copied in " + what, **env)
        hand.click(600, 400)
        hand.key("ctrl+a")
        hand.key("ctrl+c", 0.6)
        q = ours()
        hand.click(600, 400, RIGHT_BUTTON)
        picture("between")
        hand.key("down")
        hand.key("enter")
        check(f"from {what} to ours, with the menu", until(field, "Copied in " + what), "Copied in " + what)
        hand.key("ctrl+a")
        hand.key("delete")
        hand.key("ctrl+v")
        check(f"from {what} to ours, with Ctrl+V", until(field, "Copied in " + what), "Copied in " + what)
        end(p)
        hand.key("ctrl+a")
        hand.key("delete")
        hand.key("ctrl+v")
        check(f"from {what} that has closed", until(field, "Copied in " + what), "Copied in " + what)
        end(q)
        q = ours("Copied in Lychee")
        hand.click(600, 400)
        hand.key("ctrl+a")
        hand.click(600, 400, RIGHT_BUTTON)
        hand.key("down")
        hand.key("down")
        hand.key("enter")
        check("Copy in the menu of ours", copied(), "Copied in Lychee")
        end(q)
        p, path = note("to.txt", "", **env)
        hand.click(600, 400)
        hand.key("ctrl+v", 0.6)
        hand.key("ctrl+s", 0.6)
        check(f"from ours, closed, to {what}", until(lambda: path.read_text().strip(), "Copied in Lychee"), "Copied in Lychee")
        end(p)
    (home / "read.sh").write_text(f"IFS= read -r x; printf %s \"$x\" > {home}/read.txt; sleep 20\n")
    copy("For the terminal")
    for how in ("ctrl+shift+v", "menu"):
        (home / "read.txt").write_text("")
        p = go("lxterminal", "--no-remote", "--geometry=90x25", "-e", f"bash {home}/read.sh", wait=4)
        hand.click(600, 400)
        if how == "menu":
            hand.click(600, 400, RIGHT_BUTTON)
            time.sleep(0.5)
            for _ in range(4):
                hand.key("down")
            picture("terminal-menu")
        hand.key(how if how != "menu" else "enter", 0.6)
        hand.key("enter")
        check(f"into the terminal, with {how}", until((home / "read.txt").read_text, "For the terminal"), "For the terminal")
        end(p)


def keep(hand):
    """What stays when the program closes, and what must not. session/lychee-clipboard runs."""
    hand.key("shift")
    files = Path(os.environ["XDG_RUNTIME_DIR"]) / "lychee-clipboard"

    def gone(*command, given=None, types=None):
        """Offered by a program that then closes: what can be pasted after that."""
        p = subprocess.Popen(["wl-copy", "--foreground", *command], stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        p.stdin.write(given)
        p.stdin.close()
        time.sleep(1)
        before = copied(*(types or ()))
        end(p)
        return before, copied(*(types or ()))
    check("text stays", gone("--type", "text/plain", given="Anna – ☕\nline 2\n".encode()), ("Anna – ☕\nline 2\n",) * 2)
    check("and again, when what kept it goes", (stop_ours("wl-copy"), time.sleep(1), copied())[2], "Anna – ☕\nline 2\n")
    check("only for you", oct(files.stat().st_mode & 0o777), "0o700")
    png = subprocess.run(["grim", "-g", "0,0 40x30", "-"], capture_output=True).stdout
    gone("--type", "image/png", given=png)
    check("a picture stays", subprocess.run(["wl-paste", "--type", "image/png"], capture_output=True).stdout == png and len(png) > 50)
    gone("--type", "text/uri-list", given=b"file:///tmp/x\n")
    check("copied files do not come back as something else", copied(), "")
    gone("--type", "text/plain", given=b"a" * 17_000_000)
    check("nor does something very large", copied(), "")
    copy("before the secret")
    p = go(sys.executable, str(here / "secret.py"), "my secret", wait=2)
    hand.click(600, 400)
    hand.key("c", 1)
    check("a password manager can copy", [copied(), "x-kde-passwordManagerHint" in copied("--list-types")], ["my secret", True])
    kept = "".join(f.read_text(errors="replace") for f in files.iterdir())
    check("but its secret is not kept", "secret" in kept, False)
    end(p)
    check("and is gone when it closes", copied(), "")
    copy("old")
    copy("new")
    check("the newest wins", copied(), "new")
    left = [str(f) for f in Path("/tmp").glob("wl-copy-buffer-*") if f.stat().st_uid == os.getuid() and any(x.is_file() and b"my secret" in x.read_bytes() for x in f.iterdir())]
    check("nothing of it in /tmp", left, [])


def terminal(hand):
    """Pit Crew in LXTerminal: its question and the field for the key."""
    notes = home / "fields.txt"
    notes.write_text("")
    copy("\nsk-pretend-0123\n")
    p = go("lxterminal", "--no-remote", "--geometry=100x30", "-e", f"env PATH={os.environ['PATH']} {sys.executable} -B {here}/pitcrew.py {code} {notes}", wait=5)
    hand.click(600, 400)
    hand.key("ctrl+v", 0.6)
    check("Ctrl+V in the question", until(notes.read_text, repr("\nsk-pretend-0123\n")), repr("\nsk-pretend-0123\n"))
    hand.key("ctrl+a")
    hand.key("enter", 0.8)
    hand.key("ctrl+v", 0.6)
    check("Ctrl+V in the field for the key", until(notes.read_text, "'sk-pretend-0123'"), "'sk-pretend-0123'")
    hand.key("ctrl+a")
    for _ in range(20):
        hand.key("backspace", 0.03)
    hand.key("end")
    for _ in range(20):
        hand.key("backspace", 0.03)
    hand.key("ctrl+shift+v", 0.6)
    check("Ctrl+Shift+V there", until(notes.read_text, "'sk-pretend-0123'"), "'sk-pretend-0123'")
    for _ in range(20):
        hand.key("backspace", 0.03)
    hand.click(600, 220, RIGHT_BUTTON)
    time.sleep(0.6)
    check("a right-click pastes there", until(notes.read_text, "'sk-pretend-0123'"), "'sk-pretend-0123'")
    picture("pitcrew")
    end(p)


def office(hand):
    """Chromium and LibreOffice, where they are (on the test Pi)."""
    page = home / "page.html"
    page.write_text("<title>wait</title><body style='margin:0'><textarea autofocus style='width:100vw;height:95vh' oninput='document.title=this.value'></textarea>")
    for name, command in (("chromium", ["chromium", "--ozone-platform=wayland", "--no-first-run", "--password-store=basic", f"--user-data-dir={home}/chromium", "--start-maximized", f"file://{page}"]),
                          ("libreoffice", ["libreoffice", "--writer", "--norestore", "--nologo"])):
        if not which(name):
            print(f"     {part}: {name} is not installed here")
            continue
        copy("first")
        p = go(*command, wait=12 if name == "chromium" else 20, SAL_USE_VCLPLUGIN="gtk3")
        for k in ("esc",) if name == "libreoffice" else ():
            hand.key(k, 0.5)
        hand.click(600, 450)
        q = ours("Copied in Lychee")
        hand.key("ctrl+a")
        hand.key("ctrl+c")
        end(q)
        hand.click(600, 450)
        hand.key("ctrl+v", 1)
        hand.write("x")
        hand.key("ctrl+a")
        copy("other")
        hand.key("ctrl+c", 1)
        picture(name)
        check(f"from ours to {name} and back", copied().strip(), "Copied in Lycheex")
        subprocess.run(["pkill", "-TERM", "-f", str(home)] if name == "chromium" else ["pkill", "-TERM", "-P", str(p.pid)])
        end(p)
        time.sleep(1.5)
        q = ours()
        hand.click(600, 400)
        hand.key("ctrl+v")
        check(f"from {name}, closed, to ours", until(lambda: field().strip(), "Copied in Lycheex"), "Copied in Lycheex")
        end(q)


def ipc(*call):
    return subprocess.run(["timeout", "5", "qs", "-p", str(code / "shell"), "ipc", "call", *call], capture_output=True, text=True).stdout.strip()


def shell_fields(hand):
    """The fields of the shell: Compass, and the new name of a file on the desktop."""
    (home / "Desktop").mkdir(exist_ok=True)
    (home / "Desktop" / "One.txt").write_text("x")
    go("qs", "-p", str(code / "shell"), wait=7)
    copy("2*21")
    ipc("compass", "open")
    time.sleep(1.5)
    hand.key("ctrl+v")
    hand.key("ctrl+a")
    hand.key("ctrl+c")
    check("Compass: Ctrl+V, Ctrl+C", copied(), "2*21")
    hand.key("delete")
    copy("from the menu")
    hand.click(600, 84, RIGHT_BUTTON)
    picture("compass")
    hand.key("down")
    hand.key("enter")
    hand.key("ctrl+a")
    copy("x")
    hand.click(600, 84, RIGHT_BUTTON)
    hand.key("down")
    hand.key("down")
    hand.key("enter")
    check("Compass: Paste and Copy in the menu", copied(), "from the menu")
    hand.click(600, 84, RIGHT_BUTTON)
    hand.key("esc")
    check("Compass: Escape closes only the menu", ipc("compass", "isOpen"), "true")
    hand.key("esc", 0.6)
    check("and Compass the next time", ipc("compass", "isOpen"), "false")
    hand.click(66, 205)
    hand.key("f2", 0.5)
    copy("Two")
    hand.click(66, 246, RIGHT_BUTTON)
    picture("rename")
    hand.key("down")
    hand.key("down")
    hand.key("down")
    hand.key("enter")
    hand.key("enter", 1)
    check("the name of a file on the desktop: Paste in the menu", sorted(f.name for f in (home / "Desktop").iterdir()), ["Two.txt"])


def lock(hand):
    """Nobody reads what was copied at a locked Pi."""
    go("qs", "-p", str(code / "shell"), wait=6)
    copy("my letter")
    subprocess.run(["wl-copy", "--primary", "--type", "text/plain"], input=b"my letter", stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    ipc("lock", "lock")
    time.sleep(4)
    hand.key("shift")

    def seen():
        """The field for the password, without its cursor: the word Password, or dots."""
        hand.move(20, 400)
        time.sleep(0.3)
        return subprocess.run(["grim", "-t", "ppm", "-g", "462,490 190x24", "-"], capture_output=True).stdout
    empty = seen()
    check("it is locked", ipc("lock", "isLocked"), "true")
    hand.key("ctrl+v", 0.5)
    check("Ctrl+V does nothing", seen() == empty)
    hand.key("shift+insert", 0.5)
    check("nor Shift+Insert", seen() == empty)
    hand.click(600, 502, 274)            # the middle button
    check("nor the middle button", seen() == empty)
    picture("locked")
    hand.write("abc")
    check("typing does", seen() != empty)
    hand.key("ctrl+a")
    hand.key("ctrl+c")
    check("and what was typed is not copied", copied(), "my letter")


try:
    {"between": between, "keep": keep, "terminal": terminal, "office": office, "shell": shell_fields, "lock": lock}[part](Hands())
except Exception:
    traceback.print_exc()
    print(f"FAIL {part}: stopped halfway")
    failed += 1
for p in started:
    if p.poll() is None:
        p.kill()
sys.stdout.flush()
os._exit(bool(failed))

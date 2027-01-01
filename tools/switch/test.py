#!/usr/bin/env python3
"""Uses Switch person as two people would, in the virtual machine of tools/switch-test.sh: the real LightDM,
labwc, logind, PAM and VNC server of Raspberry Pi OS, with keys of a pretend keyboard.
Usage: test.py [part…]; without parts all of them, each from a login screen where nobody is logged in.
"""
import json
import re
import subprocess
import sys
import time
from pathlib import Path

VM = Path(__file__).with_name("vm.sh")
SHOTS = Path(__file__).resolve().parents[2] / "shots" / "switch"
WORD = {"anna": "anna-test", "bob": "bob-test"}       # made for this machine only (Dockerfile)
bad = []


def vm(command, *more):
    return subprocess.run([str(VM), command, *more], capture_output=True, text=True, timeout=60).stdout.strip()


def ssh(command):
    return vm("ssh", command)


def as_(who, command):
    return ssh(f"u=$(id -u {who}); runuser -u {who} -- env LANG=C.UTF-8 XDG_RUNTIME_DIR=/run/user/$u WAYLAND_DISPLAY=wayland-0 "
               f"DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus {command} 2>/dev/null")


def ipc(who, call):
    return as_(who, f"timeout 4 qs -p /usr/share/lychee/shell ipc call {call}")


def keys(*names):
    vm("key", *names)


def write(text):
    keys(*["minus" if c == "-" else c for c in text], "ret")


def check(what, got, wanted=True):
    ok = got == wanted
    print(f"  {'ok   ' if ok else 'WRONG'} {what}" + ("" if ok else f": {got!r}, not {wanted!r}"), flush=True)
    if not ok:
        bad.append(what)


def until(test, seconds=12.0):
    end = time.time() + seconds
    while time.time() < end:
        got = test()
        if got:
            return got
        time.sleep(0.3)
    return test()


def sessions(who):
    """The sessions of someone at the screen (not those over SSH), and which session is on it now."""
    return [s["session"] for s in json.loads(ssh("loginctl list-sessions --json=short") or "[]") if s["seat"] and s["user"] == who]


def on_screen():
    now = ssh("loginctl show-session $(loginctl show-seat seat0 -p ActiveSession --value) -p Name -p Id --value")
    return (now.split() + ["", ""])[:2][::-1] if now else ["", ""]


def shown(who):
    return until(lambda: on_screen()[0] == who or on_screen()[1] == who)


def name():
    return next((n for n in on_screen() if n in ("anna", "bob", "lightdm")), "")


def shot(what):
    SHOTS.mkdir(parents=True, exist_ok=True)
    raw = SHOTS / f"{what}.ppm"
    vm("shot", str(raw))
    data = raw.read_bytes()
    subprocess.run(["sips", "-s", "format", "png", str(raw), "--out", str(SHOTS / f"{what}.png")], capture_output=True)
    raw.unlink()
    return data


def colours(data):
    """How many colours a picture has: a screen that only covers what was there has very few."""
    body = data[-(1280 * 800 * 3):]
    return len({body[i:i + 3] for i in range(0, len(body), 3 * 97)})


def log_in(who, chosen=False):
    """At the login screen: choose someone with the arrow keys, and type the password."""
    until(lambda: name() == "lightdm" and ssh("pgrep -fc '^python3 .*greeter.py'") != "0")
    time.sleep(2.5)
    if not chosen:
        keys(*(["up"] if who == "anna" else ["down"]))
        time.sleep(0.3)
    write(WORD[who])


def desktop(who):
    return until(lambda: name() == who and ipc(who, "lock isLocked") == "false", 20)


def locked(who):
    return ipc(who, "lock isLocked") == "true"


def console(who):
    """Ctrl+Alt+F7 and further: straight to the screen of someone, past the login screen."""
    keys("ctrl-alt-f" + ssh(f"loginctl show-session {sessions(who)[-1]} -p VTNr --value"))


def switch(who):
    """Lock, and press Switch person with the keyboard: Tab from the password to the button at the end."""
    ipc(who, "lock lock")
    check(f"{who} is locked before the switch", bool(until(lambda: ipc(who, "lock isCovered") == "true")))
    time.sleep(0.6)
    keys("tab", "tab", "tab", "tab", "spc")
    check("the login screen opens", bool(until(lambda: name() == "lightdm")))


def fresh(automatic=""):
    ssh("sed -i '/^autologin-user=/d' /etc/lightdm/lightdm.conf; "
        + (f"sed -i '/^\\[Seat/a autologin-user={automatic}' /etc/lightdm/lightdm.conf; " if automatic else "")
        + "systemctl stop lightdm; loginctl terminate-user anna bob 2>/dev/null; pkill -9 -u anna,bob; rm -rf /var/lib/lightdm/.cache/lychee-greeter; "
        "for i in $(seq 30); do pgrep -u anna,bob >/dev/null || break; sleep 0.2; done; systemctl reset-failed; systemctl start lightdm")


def card():
    """Whether the speaker (of QEMU, silent) is in use: "closed" or who has it."""
    return ssh("cat /proc/asound/card*/pcm0p/sub0/status | head -1") or "no speaker"


def since():
    """When the speaker began to play: it stays the same as long as the sound was never interrupted."""
    return ssh("grep -h trigger_time /proc/asound/card*/pcm0p/sub0/status")


def music(who):
    return as_(who, "busctl --user get-property org.mpris.MediaPlayer2.lychee_music /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player PlaybackStatus")


def sound():
    """The music goes on at the login screen, and stops only when someone else has logged in."""
    log_in("anna")
    check("Anna's desktop", bool(desktop("anna")))
    subprocess.run([str(VM), "ssh", "cat > /tmp/player.py"], input=Path(__file__).with_name("player.py").read_bytes(), timeout=20)
    as_("anna", "sh -c 'setsid python3 /tmp/player.py >/dev/null 2>&1 &'")
    as_("anna", "sh -c 'setsid pacat -p /dev/zero >/dev/null 2>&1 &'")
    check("her music plays", until(lambda: card().startswith("state") and "Playing" in music("anna")))
    ipc("anna", "keys playPause")
    check("the first press of the media key pauses", bool(until(lambda: "Paused" in music("anna"))))
    ipc("anna", "keys playPause")
    check("the second plays", bool(until(lambda: "Playing" in music("anna"))))
    began = since()
    switch("anna")
    time.sleep(5)
    check("it goes on at the login screen", (card(), since(), music("anna")), ("state: RUNNING", began, 's "Playing"'))
    check("which has no sound of its own", ssh("pgrep -u lightdm -x wireplumber"), "")
    log_in("anna")
    check("Anna is back", bool(desktop("anna")))
    time.sleep(2)
    check("and the music never stopped", (card(), since(), music("anna")), ("state: RUNNING", began, 's "Playing"'))
    switch("anna")
    time.sleep(2)
    keys("down")
    write("wrong")
    time.sleep(4)
    check("a wrong password for Bob does not stop it", (card(), since()), ("state: RUNNING", began))
    write(WORD["bob"])
    check("Bob's desktop", bool(desktop("bob")))
    check("now it pauses", bool(until(lambda: "Paused" in music("anna"))))
    check("Bob has a speaker", bool(until(lambda: "alsa_output" in as_("bob", "pactl get-default-sink"))))
    check("which is free", bool(until(lambda: card() == "closed")))
    as_("bob", "sh -c 'setsid pacat -p /dev/zero >/dev/null 2>&1 &'")
    check("and plays for him", until(lambda: card() == "state: RUNNING"))
    ssh("pkill -TERM -u bob -x labwc")
    until(lambda: name() == "lightdm")
    check("after logging out he lets go of the sound", bool(until(lambda: ssh("pgrep -u bob -x wireplumber") == "")))
    log_in("anna")
    check("Anna is back again", bool(desktop("anna")))
    check("with her speaker", until(lambda: card() == "state: RUNNING"))
    check("and the music waits for her", music("anna"), 's "Paused"')


def there_and_back():
    log_in("anna")
    check("Anna's desktop", bool(desktop("anna")))
    first = sessions("anna")
    as_("anna", "sh -c 'setsid sleep 7777 >/dev/null 2>&1 &'")       # a program of hers
    as_("anna", "sh -c 'setsid pacat -p /dev/zero >/dev/null 2>&1 &'")
    check("her sound has the speaker", until(lambda: card().startswith("state")))
    switch("anna")
    time.sleep(4)
    shot("1-login-screen")
    log_in("bob", chosen=True)                                       # the other one is chosen already
    check("Bob's desktop", bool(desktop("bob")))
    check("the speaker is free", bool(until(lambda: card() == "closed")))
    shot("2-bob")
    check("Anna is still locked", locked("anna"))
    check("one session for each", (sessions("anna") == first, len(sessions("bob"))), (True, 1))
    as_("bob", "sh -c 'setsid pacat -p /dev/zero >/dev/null 2>&1 &'")
    check("Bob's sound has the speaker", until(lambda: card().startswith("state")))
    print("       memory with two desktops:", ssh("free -m | awk 'NR==2 { print $3 \" MB used\" }'"))
    ipc("bob", "power ask")
    time.sleep(1.5)
    shot("3-warning")
    keys("esc")
    switch("bob")
    log_in("anna", chosen=True)
    check("Anna is back without a second password", bool(desktop("anna")))
    check("in the same session", sessions("anna"), first)
    check("her program still runs", ssh("pgrep -u anna -fc '^sleep 7777'"), "1")
    check("she has her sound again", until(lambda: card().startswith("state")))
    check("Bob is locked", locked("bob"))
    shot("4-anna-again")
    switch("anna")
    log_in("bob")
    desktop("bob")
    ssh("pkill -TERM -u bob -x labwc")       # what logging out does
    check("after logging out: the login screen", bool(until(lambda: name() == "lightdm")))
    check("Anna is still there, locked", (sessions("anna") == first, locked("anna")), (True, True))
    time.sleep(4)
    shot("5-bob-is-gone")
    check("only Anna counts as logged in", ssh("cd /usr/share/lychee/apps/common && python3 -Bc 'import people; print(people.logged_in())'"), "['anna']")


def safe():
    log_in("anna")
    desktop("anna")
    first = sessions("anna")
    switch("anna")
    time.sleep(4)
    keys("up")
    write("wrong")
    time.sleep(4)
    check("a wrong password opens nothing", (name(), locked("anna")), ("lightdm", True))
    console("anna")
    check("Ctrl+Alt+F-key goes to Anna's desktop", bool(until(lambda: name() == "anna")))
    time.sleep(1.5)
    check("which is locked", locked("anna"))
    shot("6-by-keys")
    console("lightdm")
    until(lambda: name() == "lightdm")
    # Her own programs can ask logind to unlock: not while she is away
    as_("anna", f"loginctl unlock-session {first[0]}")
    time.sleep(6)
    console("anna")
    until(lambda: name() == "anna")
    time.sleep(1)
    check("unlocking from a distance does nothing", locked("anna"))
    ssh(f"loginctl unlock-session {first[0]}")
    time.sleep(1)
    check("nor on the screen itself", locked("anna"))
    ssh("pkill -9 -u anna -f lock.qml")
    time.sleep(0.4)
    check("a crash of the lock screen shows nothing", colours(shot("7-crash")) < 8)
    check("and it comes back", bool(until(lambda: ipc("anna", "lock isCovered") == "true")))
    ssh("pkill -9 -u anna -x qs")
    time.sleep(0.6)
    check("a crash of the whole shell shows nothing", colours(shot("8-crash-shell")) < 8)
    console("lightdm")
    until(lambda: name() == "lightdm")
    old = ssh("pgrep -u lightdm -x labwc")
    ssh("pkill -9 -u lightdm -x labwc")
    check("a crash of the login screen brings a new one", bool(until(lambda: name() == "lightdm" and ssh("pgrep -u lightdm -x labwc") not in ("", old))))
    log_in("bob")
    check("where Bob can log in", bool(desktop("bob")))
    keys("ctrl-alt-f1")
    time.sleep(2)
    check("a desktop someone leaves with the keys is locked", locked("bob"))


def asked():
    """Someone else (over SSH) asks LightDM for the login screen: the desktop that was open locks."""
    log_in("anna")
    desktop("anna")
    ssh("runuser -u bob -- busctl call org.freedesktop.DisplayManager /org/freedesktop/DisplayManager/Seat0 org.freedesktop.DisplayManager.Seat SwitchToGreeter")
    check("the login screen comes", bool(until(lambda: name() == "lightdm")))
    check("the open desktop locks", bool(until(lambda: locked("anna"))))
    ssh("systemctl --version >/dev/null")
    vm("power")
    time.sleep(2.5)
    check("the power button asks first", ssh("systemctl is-system-running") not in ("", "stopping"))
    shot("9-power-button")


def automatic():
    check("Anna is logged in by herself", bool(desktop("anna")))
    first = sessions("anna")
    switch("anna")
    log_in("bob", chosen=True)
    check("Bob's desktop", bool(desktop("bob")))
    switch("bob")
    log_in("anna", chosen=True)
    check("Anna is back in the same session", (bool(desktop("anna")), sessions("anna")), (True, first))


def viewer(who, host="localhost", more=""):
    """A real VNC viewer (TigerVNC, on an X screen of its own) logs in as someone."""
    ssh("pgrep -x Xvfb >/dev/null || (setsid Xvfb :9 -screen 0 1280x800x24 >/dev/null 2>&1 &); sleep 0.5; "
        f"DISPLAY=:9 VNC_USERNAME={who} VNC_PASSWORD={WORD[who]} setsid xtigervncviewer -SecurityTypes=X509Plain "
        f"-X509CA=/etc/wayvnc/tls_cert.pem -AlertOnFatalError=0 -ReconnectOnError=0 -FullScreen {more} {host}::5900 >/tmp/viewer.log 2>&1 &")


def watching():
    listed = ssh("wayvncctl -S /run/wayvnc/wayvncctl.sock -j client-list")
    return [c.get("username") for c in json.loads(listed or "[]")]


def shows():
    """Whose desktop the VNC server is connected to: the other end of its connection is their labwc. (This
    machine has no graphics chip, and then the server of the Pi sends an empty picture; so not by looks.)"""
    out = ssh("ss -xpnH")
    ends = {}
    for line in out.splitlines():
        found = re.search(r'(\d+)\s+\S+\s+(\d+)\s+users:\(\("([\w-]+)",pid=(\d+)', line)
        if found:
            ends[found[1]] = found.groups()[1:]
    pids = {ends[peer][2] for peer, program, _pid in ends.values() if program == "wayvnc" and ends.get(peer, ("", "", ""))[1] == "labwc"}
    return sorted(ssh(f"ps -o user= -p {pid}") for pid in pids)


def vnc():
    log_in("anna")
    desktop("anna")
    check("the follower runs", ssh("systemctl is-active wayvnc wayvnc-control lychee-vnc-follow").split(), ["active"] * 3)
    viewer("anna")
    check("Anna watches", until(watching), ["anna"])
    check("and sees her desktop", shows(), ["anna"])
    # Taken over from a second computer, while the first one stays connected (backlog item 70)
    as_("anna", "sh -c 'mkdir -p ~/.config/lychee; echo on >~/.config/lychee/airplay'")
    parts = lambda: [ssh(f"pgrep -u anna -f '{p}'").split() for p in ("session/lychee-airplay", "^wireplumber$|/wireplumber$", "lychee/shell")]
    before = until(lambda: (lambda p: p if all(p) else None)(parts()))
    time.sleep(3)
    before = parts()
    viewer("anna", more="-Shared=1")
    check("a second computer: both watch", until(lambda: len(watching()) == 2 and watching()), ["anna", "anna"])
    time.sleep(3)
    check("the shell, sound and AirPlay parts go on, each once", (all(before), parts()), (True, before))
    viewer("anna", more="-Shared=0")
    check("a third one takes over", bool(until(lambda: len(watching()) == 1)))
    time.sleep(3)
    check("they go on then too", (watching(), parts()), (["anna"], before))
    switch("anna")
    time.sleep(3)
    check("she sees the login screen", (watching(), shows()), (["anna"], ["lightdm"]))
    check("the login screen knows that she watches",
          bool(until(lambda: ssh("runuser -u lightdm -- cat /run/lychee-vnc/viewers") == "anna")))
    shot("10-vnc")
    log_in("bob", chosen=True)
    desktop("bob")
    check("but not Bob's desktop", bool(until(lambda: watching() == [])))
    check("and nobody is left in the list", until(lambda: ssh("cat /run/lychee-vnc/viewers") == ""))
    viewer("anna")
    time.sleep(2)
    check("nor can she come back while he is there", watching(), [])
    viewer("bob")
    check("Bob can", until(watching), ["bob"])
    check("and sees his own", shows(), ["bob"])
    console("anna")
    until(lambda: name() == "anna")
    check("Bob does not see Anna's lock screen", bool(until(lambda: watching() == [])))


def remove():
    """Settings → People removes someone who logged out, also while helpers of their desktop still run. The last part: Bob is gone."""
    helper = "SUDO_USER=anna /usr/libexec/lychee/lychee-users remove bob delete 2>&1"
    log_in("anna")
    desktop("anna")
    switch("anna")
    log_in("bob", chosen=True)
    desktop("bob")
    check("not while his desktop is open", "logged in" in ssh(helper) and ssh("id -u bob") == "1001")
    ssh("pkill -TERM -u bob labwc")
    until(lambda: name() == "lightdm")
    check("something of him still runs after logging out", ssh("pgrep -u bob >/dev/null && echo yes"), "yes")
    ssh(helper)
    check("he is removed", ssh("id -u bob 2>/dev/null"), "")
    check("with his files", ssh("ls -d /home/bob 2>/dev/null"), "")
    check("nothing of him runs", ssh("pgrep -u 1001"), "")
    check("Anna's desktop is still there, locked", locked("anna"))


def name_of_pi():
    """A new name in Setup (backlog item 69): at once the Pi is found by it and no longer by the old one, and a VNC
    app that checks the certificate connects to it. The last part: the machine has another name after it."""
    def found(host):
        return bool(ssh(f"timeout 2 avahi-resolve -4 -n {host} 2>/dev/null"))

    def certificate(what):
        return ssh(f"openssl x509 -in /etc/wayvnc/tls_cert.pem -noout {what}")

    def connects(host):
        viewer("anna", host)
        return until(lambda: "pixel format" in (log := ssh("cat /tmp/viewer.log")) and "connected"
                     or "match given server name" in log and "another name", 6)

    helper = "/usr/libexec/lychee/lychee-setup hostname"
    ssh("hostnamectl hostname raspberrypi; printf '127.0.0.1 localhost\\n127.0.1.1\\traspberrypi\\n' > /etc/hosts; rm -f /etc/wayvnc/*.pem; "
        "/usr/sbin/wayvnc-generate-keys.sh; systemctl restart avahi-daemon wayvnc; usermod -s /usr/sbin/nologin anna; usermod -s /usr/sbin/nologin bob")
    key = certificate("-pubkey")
    check("the first name is found", bool(until(lambda: found("raspberrypi.local"))))
    check("a space is refused", "letters, digits and hyphens" in ssh(f"{helper} 'Pi 5' 2>&1") and ssh("hostname") == "raspberrypi")
    ssh(f"{helper} pi5; usermod -s /bin/bash anna; usermod -s /bin/bash bob; systemctl restart wayvnc")      # as the step that makes the account does
    check("the new name is found", bool(until(lambda: found("pi5.local"))))
    check("the old one is not", found("raspberrypi.local"), False)
    check("Lychee shows the new one", ssh("python3 -B /usr/share/lychee/apps/common/netname.py"), "pi5.local")
    check("the certificate is for the new name", "DNS:pi5.local" in certificate("-ext subjectAltName"))
    check("with the same key, so apps that know this Pi still do", certificate("-pubkey") == key and bool(key))
    check("VNC connects to the new name", connects("pi5.local"), "connected")
    ssh("/usr/libexec/lychee/lychee-system hostname kitchen")       # as Settings does: used everywhere after a restart
    check("after a new name in Settings, Lychee shows the one that works until the restart",
          ssh("hostname; python3 -B /usr/share/lychee/apps/common/netname.py").split(), ["kitchen", "pi5.local"])
    ssh("openssl req -x509 -key /etc/wayvnc/tls_key.pem -days 9 -subj /CN=my.own -out /etc/wayvnc/tls_cert.pem; /usr/libexec/lychee/lychee-system hostname pi6")
    check("a certificate of your own stays", "my.own" in certificate("-subject"))


PARTS = {"there": there_and_back, "sound": sound, "safe": safe, "asked": asked, "automatic": automatic, "vnc": vnc, "remove": remove, "name": name_of_pi}

if __name__ == "__main__":
    for part in sys.argv[1:] or PARTS:
        print(f"-- {part}", flush=True)
        fresh("anna" if part == "automatic" else "")
        began = time.time()
        PARTS[part]()
        print(f"       ({time.time() - began:.0f} seconds)")
    print("WRONG: " + "; ".join(bad) if bad else "All good.")
    sys.exit(bool(bad))

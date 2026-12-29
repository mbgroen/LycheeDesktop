#!/usr/bin/env bash
# Tests that Automatic (Settings → Appearance: dark from sunset to sunrise) changes the desktop and the
# apps by itself while it runs, in Amsterdam (16:33 and 8:50 on 29 December). The parts run at the same time, each with a desktop of its own:
#   evening  sunset passes       morning  sunrise passes       summer  sunset on 21 June, 22:06
#   off      sunset passes with the screen off
#   choose   Automatic is chosen while the desktop runs, for the first time, and then sunset passes
#   update   the files of the shell are replaced while it runs, as an update does, and sunset passes
#   begin    after logging in, the first picture is already in your own theme, light or dark
#   login    the login screen gets "auto" from lychee-theme, and changes while it is there
#   lock     sunset passes with the screen locked
#   jump     the clock is moved, as after sleep or when the time comes from the internet
# The clock is a pretend one (tools/daynight/clock.c), so it runs in a container on this Mac:
#
#   tools/docker.sh start; tools/daynight-test.sh [part…]      (a minute)
set -euo pipefail
export ON=docker
. "$(dirname "$0")/lib.sh"
name="lychee-test${DOCKER_PORT:+-$DOCKER_PORT}"
docker exec "$name" sh -c 'command -v gcc >/dev/null || { apt-get update -qq; apt-get install -y -qq gcc libc6-dev; } >/dev/null 2>&1'

there="$(pi 'mktemp -d /tmp/lychee-daynight.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
pi "mkdir -p $there/code"
rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR"/{shell,session,branding,themes,apps} "$PI:$there/code/"
rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/tools/daynight/clock.c" "$PI:$there/"
pi "gcc -shared -fPIC -O1 -o $there/clock.so $there/clock.c"

pi "cat > $there/inner.sh" <<'INNER'
part=$1; code=$there/$1; bad=0      # a copy of its own: one part replaces files
cp -R $there/code $code
export LYCHEE_DIR=$code LYCHEE_TEST=1 TZ=Europe/Amsterdam PRETEND_CLOCK=$HOME/clock
day=2026-12-29; [ $part != summer ] || day=2026-06-21
# The same file is written over, never replaced: it is mapped
clock() { python3 -c 'import struct, sys; f = open(sys.argv[1], "r+b" if len(sys.argv) > 3 else "wb"); f.write(struct.pack("l", int(sys.argv[2])))' \
    $PRETEND_CLOCK $(( $(date -d "$day $1" +%s) - $(date +%s) )) ${2:-}; }
get() { timeout 5 qs -p $code/shell ipc call theme get 2>/dev/null; }
is() {   # is <what> <light|dark>: the shell, and what lychee-theme gave the apps
    now="$(get), apps $(sed 's/.*"mode": "\([a-z]*\)".*/\1/' $HOME/.config/lychee/colors)"
    if [ "$now" = "Orange ($2), apps $2" ]; then echo "ok    $part: $1"; else echo "WRONG $part: $1: $now, not $2"; bad=1; fi
}
if [ $part = login ]; then
    clock 16:00; mkdir -p $HOME/bin
    printf '#!/bin/sh\necho "$@" >> $HOME/sudo\n' > $HOME/bin/sudo; chmod +x $HOME/bin/sudo
    PATH=$HOME/bin:$PATH sh $code/session/lychee-theme Orange "#C45410" "#9A3F0A" "#FBE9DD" light auto >/dev/null 2>&1
    [ ! -e $HOME/sudo ] && echo "ok    login: a test leaves the real login screen alone" || { echo "WRONG login: a test changed the login screen"; bad=1; }
    for given in "light auto" "dark"; do
        env -u LYCHEE_TEST PATH=$HOME/bin:$PATH sh $code/session/lychee-theme Orange "#C45410" "#9A3F0A" "#FBE9DD" $given >/dev/null 2>&1
        sent=$(tail -1 $HOME/sudo)
        case "$sent" in *"greeter-theme Orange ${given##* }") echo "ok    login: gets ${given##* }" ;; *) echo "WRONG login: gets $sent, not ${given##* }"; bad=1 ;; esac
    done
    LD_PRELOAD=$there/clock.so QT_QPA_PLATFORM=offscreen python3 -B - $code <<'PY' || bad=1
import struct, os, sys, time
sys.argv, code = ["greeter.py", "--demo"], sys.argv[1]
sys.path.insert(0, code + "/apps/greeter")
import greeter
from PySide6.QtCore import QTimer
from PySide6.QtGui import QGuiApplication
app = QGuiApplication([])
def moved(clock):       # writes the pretend clock over: that time, today
    now = time.localtime()
    h, m = clock
    with open(os.environ["PRETEND_CLOCK"], "r+b") as f:
        old = struct.unpack("l", f.read(8))[0]
        f.seek(0)
        f.write(struct.pack("l", old + (h - now.tm_hour) * 3600 + (m - now.tm_min) * 60 - now.tm_sec))
def wait(ms):
    QTimer.singleShot(ms, app.quit)
    app.exec()
moved((16, 32))
theme = greeter.THEMES["Orange"]
look, fixed = greeter.Look(theme, greeter.is_night("auto")), greeter.Look(theme, False)
look.follow("auto"); fixed.follow("light")
seen = [look._dark]
for clock in ((16, 34), (8, 51)):
    moved(clock); wait(6000); seen.append(look._dark)
right = seen == [False, True, False] and not fixed._dark
print("ok    login: changes at sunset and sunrise" if right else f"WRONG login: dark was {seen}")
sys.exit(not right)
PY
    exit $bad
fi
if [ $part = begin ]; then       # 17:30: dark by the sun, light by the fixed hours
    clock 17:30; mkdir -p $HOME/.config/lychee; echo auto > $HOME/.config/lychee/mode; echo Orange > $HOME/.config/lychee/theme
    export LD_PRELOAD=$there/clock.so
    WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $code/session/labwc >/dev/null 2>&1 & labwc=$!
    for i in $(seq 50); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
    export WAYLAND_DISPLAY=$d; sleep 12
    colour() { grim -g "400,300 1x1" -t ppm - | tail -c 3 | od -An -tx1 | tr -d ' \n'; }
    shell() { for p in $(pgrep -f "qs -p $code/shell"); do grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && kill $p; done; }
    right=$(colour); shell; sleep 2; empty=$(colour)
    qs -p $code/shell >/dev/null 2>&1 &         # the next login
    seen=$(for i in $(seq 120); do colour; echo; sleep 0.03; done | grep -vx "$empty" | uniq | tr '\n' ' ')
    if [ "$seen" = "$right " ] && [ "$right" != "$empty" ]; then echo "ok    begin: in your own theme at once"; else echo "WRONG begin: first $(echo $seen | cut -c1-60), not $right"; bad=1; fi
    shell; kill $labwc; exit $bad
fi
case $part in evening|off|choose|update|lock) at=16:32:35; before=light; after=dark ;; summer) at=22:05:35; before=light; after=dark ;; morning) at=08:49:35; before=dark; after=light ;; jump) at=12:00:35; before=light; after=dark ;; esac
clock $at
mkdir -p $HOME/.config/lychee; [ $part = choose ] || echo auto > $HOME/.config/lychee/mode; echo Orange > $HOME/.config/lychee/theme
LD_PRELOAD=$there/clock.so WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $code/session/labwc >/dev/null 2>&1 &
labwc=$!
for i in $(seq 50); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
export WAYLAND_DISPLAY=$d
sleep 12; is "at the start" $before
case $part in
    choose) echo auto > $HOME/.config/lychee/mode ;;
    update) cp -R $code/shell $HOME/new; for f in $(cd $HOME/new; find . -type f); do cp $HOME/new/$f $code/shell/$f.dpkg-new; mv $code/shell/$f.dpkg-new $code/shell/$f; done ;;
    lock) timeout 5 qs -p $code/shell ipc call lock lock >/dev/null ;;
esac
[ $part != off ] || wlopm --off '*'
[ $part != jump ] || clock 23:00 again
sleep 25
[ $part != off ] || { wlopm --on '*'; sleep 1; }
is "half a minute later" $after
for p in $(pgrep -f "qs -p $code/shell|swayidle"); do
    grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && kill $p
done
kill $labwc; wait $labwc 2>/dev/null
exit $bad
INNER

run() {
    pi "bash -s" <<REMOTE
export there=$there
export HOME=\$(mktemp -d) XDG_RUNTIME_DIR=\$(mktemp -d) LANG=en_GB.UTF-8 LANGUAGE=en
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_DATA_HOME XDG_CONFIG_HOME LC_TIME LC_ALL
chmod 700 "\$XDG_RUNTIME_DIR"
timeout 120 dbus-run-session -- bash $there/inner.sh $1 < /dev/null 2>/dev/null
bad=\$?
rm -rf "\$HOME" "\$XDG_RUNTIME_DIR" 2>/dev/null
exit \$bad
REMOTE
}
[ $# -gt 0 ] || set -- evening morning summer off jump choose update lock login begin
bad=0; runs=()
for part; do run "$part" & runs+=($!); done
for r in "${runs[@]}"; do wait "$r" || bad=1; done
exit $bad

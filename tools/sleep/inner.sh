# The part of tools/sleep-test.sh that runs on the computer. Do not run it by itself.
# $part says which of the parts at the end; each has folders of its own, so they run together.
out=$there/out; c=$HOME/.config/lychee; bad=0
mkdir -p $c $there/bin $there/pam
# Pretend commands: sleeping goes to the pretend logind, and music plays when we say so
printf '#!/bin/sh\n[ "$1" = suspend ] && exec busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager Suspend b false\nexit 1\n' > $there/bin/systemctl
printf '#!/bin/sh\n[ "$1" = list ] && [ -e %s/music ] && echo "Corked: no"\nexit 0\n' $there > $there/bin/pactl
chmod +x $there/bin/*
printf 'auth required pam_permit.so\naccount required pam_permit.so\n' > $there/pam/lychee-lock     # any password is right
export PATH=$there/bin:$PATH LYCHEE_DIR=$code LYCHEE_TEST=1 LYCHEE_LOCK_SECONDS=1 LYCHEE_LOCK_PAM_DIR=$there/pam XDG_SESSION_ID=1
export QT_QPA_PLATFORM=wayland

mine() {
    for p in $(pgrep -f "$1"); do
        grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && echo $p
    done
}
ok() { if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: $2, not $3"; bad=1; fi; }
ipc() { timeout 5 qs -p $code/shell ipc call "$@"; }
sleeps() { wc -l < $out/sleeps; }
lid() { echo $1 > $out/lid.new; mv $out/lid.new $out/lid; }
screen() {   # screen <variables…>: labwc with those screens
    env "$@" WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 & labwc=$!
    for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
    export WAYLAND_DISPLAY=$d; sleep 1
    python3 $tools/logind.py $out 2>> $out/logind.log & logind=$!
    sleep 1
}
start() { echo "$1" > $c/lock.json; qs -p $code/shell >> $out/shell.log 2>&1 & shell=$!; sleep 5
    # a slow computer needs longer; a Pi has no lid to know about
    for i in $(seq 20); do ipc power status | grep -qE "can=false|lid=(open|closed)" && break; sleep 0.5; done; sleep 1; }
stop() {
    kill $shell $(mine swayidle) $(mine "gdbus monitor") 2>/dev/null; wait $shell 2>/dev/null
    kill $(mine "qs -p $code/shell/lock.qml") 2>/dev/null; sleep 0.5
}
unlock() {   # the first key of a new pretend keyboard is sometimes lost
    for i in 1 2 3; do wtype -k Shift_L; wtype -d 50 xx -k Return; sleep 2; [ "$(ipc lock isLocked)" = true ] || return; done
    echo "FAIL  could not unlock"; bad=1
}
finish() {   # finish: stop everything, and show what the shell complained about
    kill -9 $shell; sleep 1; ok "nothing stays behind when the shell stops" "$(mine 'gdbus monitor')" ""
    stop; kill $labwc $logind
    grep -E "TypeError|ReferenceError|(Sleep|LockScreen|lock)\.qml.*(rror|arning)" $out/shell.log | grep -v "No such file" | sort | uniq -c | head
    tail -n 5 $out/logind.log
    exit $bad
}
same() {     # same <picture> <picture>: under the clock, "same" or "different"
    QT_QPA_PLATFORM=offscreen python3 - "$1" "$2" <<'PY'
import sys
from PySide6.QtCore import Qt
from PySide6.QtGui import QImage
a, b = (QImage(f).scaled(64, 36, Qt.IgnoreAspectRatio, Qt.SmoothTransformation) for f in sys.argv[1:])
if a.isNull() or b.isNull():
    sys.exit(print("no picture"))
worst = max(abs(x - y) for i in range(64) for j in range(11, 36)     # not the clock
            for x, y in zip(a.pixelColor(i, j).getRgb(), b.pixelColor(i, j).getRgb()))
print("same" if worst < 24 else "different")
PY
}
slept() {    # slept <what> <how often in all>: it slept, and the lock screen was drawn by then
    n=$(sleeps); ok "$1: sleeps" "$n" "$2"
    ok "$1: ready in time" "$(tail -n 1 $out/sleeps | cut -d' ' -f2)" ready
    sleep 2; ok "$1: locked after waking" "$(ipc lock isLocked)" true
    grim $out/locked.png; ok "$1: the lock screen showed when it went to sleep" "$(same $out/sleep-$n.png $out/locked.png)" same
    ok "$1: and not the desktop" "$(same $out/sleep-$n.png $out/desktop.png)" different
}

# HEADLESS-1 is the screen in the lid, HEADLESS-2 another one that is not connected yet
export LYCHEE_COMPUTER=laptop LYCHEE_LID_SCREEN=HEADLESS-1
two() { screen WLR_HEADLESS_OUTPUTS=2; wlr-randr --output HEADLESS-2 --off; }
status() { ipc power status | grep -o "$1=[a-z]*"; }

case $part in
ways)       # every way to sleep
    two; start '{"blank":0,"powerButton":"sleep"}'; grim $out/desktop.png
    ipc power sleep; sleep 4; slept "asked for" 1
    sleep 2; unlock
    ipc power button; ipc power button; sleep 4; slept "power button" 2
    sleep 2; unlock
    systemctl suspend; sleep 4     # somebody else asks, without telling the shell
    n=$(sleeps); ipc power button; sleep 1; ok "a press just after waking does nothing" "$(sleeps)" $n
    slept "another program" 3
    sleep 2; ipc power button; sleep 3; ok "power button on a locked screen" "$(sleeps)" 4
    finish ;;
idle)       # after the idle time
    touch $there/music; two; start '{"blank":0,"sleep":5}'
    wtype -k Shift_L; sleep 7; ok "idle while music plays: awake" "$(sleeps)" 0
    rm $there/music; sleep 5; ok "and asleep when it stopped" "$(sleeps)" 1
    ok "idle: locked" "$(ipc lock isLocked)" true
    wtype -k Shift_L; sleep 0.5; ok "used again" "$(status idle)" idle=false
    finish ;;
lid)        # closing the lid without another screen
    two; start '{"blank":0}'; grim $out/desktop.png
    lid closed; sleep 4; slept "lid" 1
    lid open; sleep 3; unlock
    lid closed; sleep 13; ok "awake with the lid closed: it sleeps again" "$([ $(sleeps) -ge 3 ] && echo yes)" yes
    finish ;;
docked)     # with another screen
    two; wlr-randr --output HEADLESS-2 --on --custom-mode 1280x720 --pos 1920,0
    wlr-randr --output HEADLESS-1 --scale 1.25 --pos 0,0
    start '{"blank":0}'
    before="$(wlr-randr | sed -n '/^HEADLESS-1/,/^HEADLESS-2/p')"
    on() { wlr-randr | sed -n "/^$1/,/Enabled/s/.*Enabled: //p"; }
    lid closed; sleep 4
    ok "lid with another screen: stays awake" "$(sleeps)" 0
    ok "not locked" "$(ipc lock isLocked)" false
    ok "the screen in the lid is off" "$(on HEADLESS-1)" no
    lid open; sleep 3; ok "open: as it was" "$(wlr-randr | sed -n '/^HEADLESS-1/,/^HEADLESS-2/p')" "$before"
    lid closed; sleep 3; wlr-randr --output HEADLESS-2 --off; sleep 8
    ok "the other screen unplugged: sleeps" "$(sleeps)" 1
    lid open; sleep 3; ok "and the screen in the lid is on" "$(on HEADLESS-1)" yes
    unlock; stop
    wlr-randr --output HEADLESS-2 --on; start '{"blank":0,"lidExternal":"same"}'
    lid closed; sleep 4; ok "the same as without: sleeps" "$(sleeps)" 2
    finish ;;
never)      # when it must stay awake
    two; start '{"blank":0,"lid":"nothing"}'
    lid closed; sleep 4; ok "lid does nothing: awake" "$(sleeps)" 0; ok "and not locked" "$(ipc lock isLocked)" false
    lid open; stop
    cp -r $code $there/code; code=$there/code; export LYCHEE_DIR=$code
    export LYCHEE_COMPUTER=pi4
    start '{"blank":0,"powerButton":"sleep"}'; ipc power sleep; sleep 3; ok "a Pi does not sleep" "$(sleeps)" 0
    ok "nor lock then" "$(ipc lock isLocked)" false; stop
    export LYCHEE_COMPUTER=laptop      # a lock screen that never says it shows
    sed -i 's/lychee-lock: shown/lychee-lock: soon/' $code/shell/lock.qml
    start '{"blank":0}'; ipc power sleep; sleep 6; ok "no lock screen, no sleep" "$(sleeps)" 0
    sleep 11; ok "and it gives up" "$(status going)" going=false
    finish ;;
locks)      # the lid that only locks, with a real screen (TEST-1; the shell never turns HEADLESS ones off)
    export LYCHEE_LID_SCREEN=TEST-1
    lit() { timeout 3 grim $out/lit.png >/dev/null 2>&1 && echo lit || echo dark; }
    screen WLR_HEADLESS_OUTPUTS=0 LABWC_FALLBACK_OUTPUT=TEST-1
    start '{"blank":0,"lid":"lock"}'; lid closed; sleep 5
    ok "lid that locks: awake" "$(sleeps)" 0; ok "locked" "$(ipc lock isLocked)" true; ok "screen off" "$(lit)" dark
    lid open; sleep 2; ok "open: screen on" "$(lit)" lit
    ok "still locked" "$(ipc lock isLocked)" true
    finish ;;
esac

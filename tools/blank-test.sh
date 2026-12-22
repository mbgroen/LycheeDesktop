#!/usr/bin/env bash
# Tests that a screen that was turned off always comes back, on the test Pi,
# off-screen: its own copy of the code, headless labwc, D-Bus session, HOME and
# runtime folder, so the desktop you are using is not touched. TEST-1 stands for
# a real screen, NOOP-1 is the virtual one of a Pi without a monitor (half a
# minute).
#
#   tools/blank-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"

pi 'mkdir -p /tmp/lychee-blank/code'
for dir in shell session branding themes apps; do
    rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:/tmp/lychee-blank/code/$dir/"
done

inner=$(mktemp)
cat > "$inner" <<'INNER'
code=/tmp/lychee-blank/code
export QT_QPA_PLATFORM=wayland LYCHEE_TEST=1 LYCHEE_LOCK_SECONDS=1 LYCHEE_DIR=$code
c=$HOME/.config/lychee; mkdir -p $c
# only what belongs to this test (the desktop has a swayidle of its own)
mine() {
    for p in $(pgrep -f "$1"); do
        grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && echo $p
    done
}
screen() {   # screen <name>: labwc with that one screen
    WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=0 LABWC_FALLBACK_OUTPUT=$1 \
        WLR_LIBINPUT_NO_DEVICES=1 labwc >/dev/null 2>&1 &
    labwc=$!
    for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
    export WAYLAND_DISPLAY=$d
    sleep 1
}
start() { qs -p $code/shell >> $XDG_RUNTIME_DIR/shell.log 2>&1 & shell=$!; sleep 5; }
stop() {   # stop [signal]: the shell and its swayidle
    for p in $shell $(mine swayidle) $(mine "qs -p $code/shell/lock.qml"); do kill -${1:-TERM} $p 2>/dev/null; done
    wait $shell 2>/dev/null
}
ipc() { timeout 5 qs -p $code/shell ipc call "$@"; }
key() { wtype -k Shift_L; sleep 2; }
expect() {   # expect lit|dark "what"
    if timeout 3 grim $XDG_RUNTIME_DIR/screen.png >/dev/null 2>&1; then got=lit; else got=dark; fi
    if [ $got = $1 ]; then echo "ok    $2: $got"; else echo "FAIL  $2: $got, not $1"; fi
}

screen TEST-1
echo '{"blank":8,"lock":-1,"powerButton":"off"}' > $c/lock.json
start; sleep 6; expect dark "idle"
key; expect lit "a key after idle"
sleep 9; expect dark "idle again"
stop KILL; expect dark "shell and swayidle killed"
start; expect lit "shell started again"
ipc power button; sleep 3; expect dark "power button"
key; expect lit "a key after the power button"
stop; kill $labwc; wait $labwc 2>/dev/null

screen NOOP-1
echo '{"blank":8,"powerButton":"off"}' > $c/lock.json
start; sleep 6; expect lit "virtual screen, idle"
[ "$(ipc lock isLocked)" = true ] && echo "ok    virtual screen, idle: locked" || echo "FAIL  virtual screen, idle: not locked"
ipc power button; sleep 3; expect lit "virtual screen, power button"
stop; kill $labwc
grep -E "TypeError|ReferenceError|LockScreen\.qml.*(rror|arning)" $XDG_RUNTIME_DIR/shell.log | grep -v "lock.json failed" | head -5
INNER
scp -q "${SSH_OPTS[@]}" "$inner" "$PI:/tmp/lychee-blank/inner.sh"
rm "$inner"

result=$(pi "bash -s" <<'REMOTE'
export HOME=$(mktemp -d) XDG_RUNTIME_DIR=$(mktemp -d)
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
chmod 700 "$XDG_RUNTIME_DIR"
timeout 150 dbus-run-session -- bash /tmp/lychee-blank/inner.sh < /dev/null 2>/dev/null
rm -rf "$HOME" "$XDG_RUNTIME_DIR" 2>/dev/null || true
REMOTE
)
echo "$result"
[ "$(grep -c '^ok' <<<"$result")" = 10 ] && ! grep -q FAIL <<<"$result"

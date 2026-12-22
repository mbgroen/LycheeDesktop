#!/usr/bin/env bash
# Tests notifications, the lock screen, idle locking and the power button on the
# test Pi, off-screen: its own copy of the code, headless labwc, D-Bus session,
# HOME and runtime folder, so the desktop you are using is not touched.
# It never chooses "shut down". Pictures go to shots/.
#
#   tools/power-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"

pi 'mkdir -p /tmp/lychee-power/code /tmp/lychee-power/out && rm -f /tmp/lychee-power/out/*'
for dir in shell session branding themes apps; do
    rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:/tmp/lychee-power/code/$dir/"
done

cat > /tmp/lychee-power-inner.sh <<'INNER'
code=/tmp/lychee-power/code; out=/tmp/lychee-power/out
# stop only what belongs to this test (the desktop has a swayidle of its own)
pkill_test() {
    for p in $(pgrep -f "$1"); do
        grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && kill $p
    done
}
# TEST-1 stands for a real screen: the shell leaves NOOP and HEADLESS ones on
WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=0 LABWC_FALLBACK_OUTPUT=TEST-1 WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 &
labwc=$!
for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland LYCHEE_TEST=1 LYCHEE_LOCK_SECONDS=1 LYCHEE_DIR=$code
mkdir -p $HOME/.config/lychee
c=$HOME/.config/lychee
echo '{"blank":0}' > $c/lock.json
echo '{"off":["Blocked"],"lockScreen":true}' > $c/notifications.json
qs -p $code/shell > $out/shell.log 2>&1 &
shell=$!
sleep 6
ipc() { timeout 5 qs -p $code/shell ipc call "$@"; }
notify() { timeout 5 notify-send -a "$@"; sleep 0.5; }
notify Allowed "Hello from an allowed app"
notify Blocked "This one must not show"
sleep 1; echo "apps seen: $(cat $c/notification-apps.json)"
grim $out/1-toast.png
ipc power button; sleep 2; grim $out/2-power-dialog.png
ipc lock lock; sleep 4
notify Allowed "Arrived while locked" "secret body"
notify Blocked "Blocked while locked"
sleep 1; echo "lock notes: $(cat $XDG_RUNTIME_DIR/lychee-lock-notes.json)"
grim $out/3-locked.png
kill $shell; wait $shell 2>/dev/null; pkill_test "qs -p $code/shell/lock.qml"

# idle: screen off after 3 s, locked 4 s later
echo '{"blank":3,"grace":4,"powerButton":"nothing"}' > $c/lock.json
qs -p $code/shell > $out/shell2.log 2>&1 &
shell=$!
sleep 5
echo "after 5 s: locked=$(ipc lock isLocked) blank-flag=$([ -e $XDG_RUNTIME_DIR/lychee-blank ] && echo yes || echo no) $(wlopm | tr '\n' ' ')"
sleep 4
echo "after 9 s: locked=$(ipc lock isLocked)"
kill $shell; wait $shell 2>/dev/null; pkill_test "qs -p $code/shell/lock.qml"; pkill_test swayidle

# power button: screen off
rm -f $XDG_RUNTIME_DIR/lychee-blank
echo '{"blank":0,"powerButton":"off"}' > $c/lock.json
qs -p $code/shell > $out/shell3.log 2>&1 &
shell=$!
sleep 5
echo "choice: $(ipc power choice)"
ipc power button; sleep 3; echo "after power button: $(wlopm | tr '\n' ' ')"
kill $shell $labwc 2>/dev/null; pkill_test swayidle
INNER
scp -q "${SSH_OPTS[@]}" /tmp/lychee-power-inner.sh "$PI:/tmp/lychee-power/inner.sh"
rm /tmp/lychee-power-inner.sh

pi "bash -s" <<'REMOTE'
export HOME=$(mktemp -d) XDG_RUNTIME_DIR=$(mktemp -d)
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
chmod 700 "$XDG_RUNTIME_DIR"
# only processes of this test share its runtime folder
timeout 90 dbus-run-session -- bash /tmp/lychee-power/inner.sh < /dev/null 2>/dev/null
rm -rf "$HOME" "$XDG_RUNTIME_DIR" 2>/dev/null || true
cat /tmp/lychee-power/out/shell*.log | grep -iE "error|warn|\.qml\[?:?[0-9]+" | grep -viE "portal|dbus\.|icon|font" | sort | uniq -c | head -20
REMOTE
scp -q "${SSH_OPTS[@]}" "$PI:/tmp/lychee-power/out/*.png" "$REPO_DIR/shots/"
ls "$REPO_DIR"/shots/[123]-*.png

#!/usr/bin/env bash
# Tests the clock (24 or 12 hours) and the first day of the week of Settings →
# Language and region: the top bar and calendar follow a change at once, GTK apps
# get the clock, and so do Settings, the lock screen's file and Market. On the
# test Pi, off-screen: its own copy of the code, headless labwc, D-Bus session,
# HOME and runtime folder. Pictures go to shots/; look at them.
#
#   tools/formats-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"

there="$(pi 'mktemp -d /tmp/lychee-formats.XXXXXX')"
pi "mkdir -p $there/code $there/out"
for dir in shell session branding themes apps; do
    rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/code/$dir/"
done

pi "cat > $there/inner.sh" <<'INNER'
code=$there/code; out=$there/out
export LYCHEE_DIR=$code LYCHEE_TEST=1
WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $code/session/labwc >/dev/null 2>&1 &
labwc=$!
for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
wlr-randr --output HEADLESS-1 --custom-mode 1600x900
sleep 8
ipc() { timeout 5 qs -p $code/shell ipc call "$@" >/dev/null; }
gtk() { echo "$1: GTK apps use a $(gsettings get org.gnome.desktop.interface clock-format) clock"; }
market() { echo "$1: Market writes the time as $(python3 -c "import sys; sys.path.insert(0, '$code/apps/common'); import lychee_app; print(lychee_app.time_format())")"; }

ipc calendar toggle; sleep 2; grim $out/formats-1-default.png
gtk default; market default
echo '{"clock": "12", "weekStart": "sunday"}' > $HOME/.config/lychee/formats.json
sleep 3; grim $out/formats-2-12h-sunday.png      # the calendar is still open
gtk "12-hour"; market "12-hour"
echo '{"clock": "24", "weekStart": "saturday"}' > $HOME/.config/lychee/formats.json
sleep 3; grim $out/formats-3-24h-saturday.png
gtk "24-hour"
ipc calendar toggle
echo '{"clock": "12", "weekStart": "sunday"}' > $HOME/.config/lychee/formats.json
sleep 2

python3 -B $code/apps/settings/settings.py --region >$out/settings.log 2>&1 &
pid=$!; sleep 9; grim $out/formats-4-settings.png; kill $pid; wait $pid 2>/dev/null
gsettings set org.gnome.calendar active-view week 2>/dev/null
gnome-calendar >/dev/null 2>&1 &
pid=$!; sleep 12; grim $out/formats-5-calendar-app.png; kill $pid; wait $pid 2>/dev/null
python3 -B $code/apps/greeter/greeter.py --demo >$out/greeter.log 2>&1 &
pid=$!; sleep 8; grim $out/formats-6-login.png; kill $pid; wait $pid 2>/dev/null

# the login screen of someone with a 24-hour language, after a 12-hour choice
echo 12 > $there/greeter-clock
sed -i "s|/var/lib/lychee/greeter-clock|$there/greeter-clock|" $code/apps/greeter/greeter.py
python3 -B $code/apps/greeter/greeter.py --demo >>$out/greeter.log 2>&1 &
pid=$!; sleep 8; grim $out/formats-7-login-12h.png; kill $pid; wait $pid 2>/dev/null
# setting the time by hand on a 12-hour clock: only the copy of the shell thinks
# the time is not automatic, nothing changes on the Pi
sed -i 's/root.automatic = v\["NTP"\] === "yes";/root.automatic = false;/' $code/shell/TimeSettings.qml
for p in $(pgrep -f "qs -p $code/shell"); do
    grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && kill $p
done
sleep 2; qs -p $code/shell > $out/shell-by-hand.log 2>&1 &
sleep 8; ipc calendar toggle; sleep 3; grim $out/formats-9-by-hand-12h.png; ipc calendar toggle; sleep 1
ipc lock lock; sleep 5; grim $out/formats-8-lock-12h.png

grep -ihE "error|traceback|\.qml:[0-9]+" $out/settings.log $out/greeter.log $HOME/.cache/lychee/shell.log | grep -iE "format|calendar|region|greeter|topbar|timesettings|Main\.qml" | head
for p in $(pgrep -f "qs -p $code/shell|swayidle"); do
    grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && kill $p
done
kill $labwc; wait $labwc 2>/dev/null
INNER

pi "bash -s" <<REMOTE
export there=$there
export HOME=\$(mktemp -d) XDG_RUNTIME_DIR=\$(mktemp -d) LANG=en_GB.UTF-8 LANGUAGE=en
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_DATA_HOME XDG_CONFIG_HOME LC_TIME LC_ALL
chmod 700 "\$XDG_RUNTIME_DIR"
timeout 300 dbus-run-session -- bash $there/inner.sh < /dev/null 2>/dev/null
rm -rf "\$HOME" "\$XDG_RUNTIME_DIR" 2>/dev/null || true
REMOTE

rm -f "$REPO_DIR"/shots/formats-*.png
scp -q "${SSH_OPTS[@]}" "$PI:$there/out/formats-*.png" "$REPO_DIR/shots/"
pi "rm -rf $there"
ls "$REPO_DIR"/shots/formats-*.png

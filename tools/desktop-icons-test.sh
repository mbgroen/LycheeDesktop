#!/usr/bin/env bash
# Tests placing the desktop icons: the places themselves (on this Mac), then
# dragging with a pretend mouse on the test Pi, off-screen: its own copy of the
# code, headless labwc, D-Bus session, HOME and runtime folder, so the real
# desktop is never touched. Pictures go to shots/.
#
#   tools/desktop-icons-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
node "$TOOLS_DIR/desktop-layout-test.js"

there="$(pi 'mktemp -d /tmp/lychee-icons.XXXXXX')"
pi "mkdir -p $there/code $there/out"
for dir in shell session branding themes apps tools/desktop-icons; do
    rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/code/$(basename $dir)/"
done

pi "cat > $there/inner.sh" <<'INNER'
code=$there/code; out=$there/out
export LYCHEE_DIR=$code LYCHEE_TEST=1
WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $code/session/labwc >/dev/null 2>&1 &
labwc=$!
for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
wlr-randr --output HEADLESS-1 --custom-mode 1600x900
sleep 9
python3 -B $code/desktop-icons/drag.py $code $out 2>$out/drag.log; echo $? > $out/status
for p in $(pgrep -f "qs -p $code/shell|swayidle"); do
    grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && kill $p
done
kill $labwc; wait $labwc 2>/dev/null
INNER

pi "bash -s" <<REMOTE
export there=$there
export HOME=\$(mktemp -d) XDG_RUNTIME_DIR=\$(mktemp -d) LANG=en_GB.UTF-8 LANGUAGE=en
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_DATA_HOME XDG_CONFIG_HOME
chmod 700 "\$XDG_RUNTIME_DIR"
mkdir -p "\$HOME/Desktop/Holiday photos" "\$HOME/.config/lychee"
echo "Buy milk" > "\$HOME/Desktop/Shopping list.txt"; echo "Notes" > "\$HOME/Desktop/Work.txt"
timeout 300 dbus-run-session -- bash $there/inner.sh < /dev/null 2>/dev/null
rm -rf "\$HOME" "\$XDG_RUNTIME_DIR" 2>/dev/null || true
REMOTE

rm -f "$REPO_DIR"/shots/icons-*.png
scp -q "${SSH_OPTS[@]}" "$PI:$there/out/icons-*.png" "$REPO_DIR/shots/"
status="$(pi "cat $there/out/status")"; pi "tail -4 $there/out/drag.log" || true
pi "rm -rf $there"
ls "$REPO_DIR"/shots/icons-*.png
exit "$status"

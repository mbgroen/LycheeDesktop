#!/usr/bin/env bash
# Tests that the Wastebasket on the desktop and in the Dock shows when it is full,
# also when Files puts something in or empties it. On the test Pi, off-screen: its
# own copy of the code, headless labwc, D-Bus session, HOME and runtime folder,
# so the real Wastebasket is never touched. Pictures go to shots/.
#
#   tools/wastebasket-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"

there="$(pi 'mktemp -d /tmp/lychee-waste.XXXXXX')"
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
count() { gio list -h trash:/// | grep -c ""; }
step() { sleep 5; echo "$1: $(count) in the Wastebasket"; grim "$out/waste-$2.png"; }
step "at the start" 1-empty
echo test > "$HOME/Desktop/Old notes.txt"; gio trash "$HOME/Desktop/Old notes.txt"
step "after gio trash" 2-full
gio trash --empty
step "after emptying" 3-empty
# Files itself: select the file in its folder and press Delete
mkdir -p "$HOME/Papers"; echo test > "$HOME/Papers/From Files.txt"
pcmanfm "$HOME/Papers" >/dev/null 2>&1 &
files=$!; sleep 6
wtype -M ctrl -k a -m ctrl; sleep 1; wtype -k Delete; sleep 2; wtype -k Return
step "after Delete in Files" 4-files-full
kill $files; wait $files 2>/dev/null
# and empty it from Files: everything in the Wastebasket, Shift+Delete, confirm
pcmanfm trash:/// >/dev/null 2>&1 &
files=$!; sleep 6
wtype -M ctrl -k a -m ctrl; sleep 1; wtype -M shift -k Delete -m shift; sleep 2; wtype -k Return
step "after emptying in Files" 5-files-empty
kill $files; wait $files 2>/dev/null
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
mkdir -p "\$HOME/Desktop" "\$HOME/.config/lychee"
echo on > "\$HOME/.config/lychee/dock-trash"
timeout 300 dbus-run-session -- bash $there/inner.sh < /dev/null 2>/dev/null
rm -rf "\$HOME" "\$XDG_RUNTIME_DIR" 2>/dev/null || true
REMOTE

rm -f "$REPO_DIR"/shots/waste-*.png
scp -q "${SSH_OPTS[@]}" "$PI:$there/out/waste-*.png" "$REPO_DIR/shots/"
pi "rm -rf $there"
ls "$REPO_DIR"/shots/waste-*.png

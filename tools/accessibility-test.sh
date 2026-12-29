#!/usr/bin/env bash
# Tests Accessibility on the test Pi, off-screen: its own copy of the code in
# /tmp/lychee-a11y, headless labwc, D-Bus session, HOME and runtime folder, so the
# desktop you are using (and ~/lychee) is not touched. Pictures go to shots/.
#
#   tools/accessibility-test.sh          contrast, magnifier, on-screen keyboard, sticky keys,
#                                        the lock and login screens, what a screen reader gets, less motion
#   tools/accessibility-test.sh lock dark    only these parts (see tools/accessibility/session.sh)
#   tools/accessibility-test.sh slow     slow keys, on a pretend keyboard (needs root on the
#                                        Pi: asks for the sudo password, so run it in a Terminal tab)
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
pi 'mkdir -p /tmp/lychee-a11y/code /tmp/lychee-a11y/out'
for dir in shell session branding themes apps; do
    rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:/tmp/lychee-a11y/code/$dir/"
done
rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/accessibility/" "$PI:/tmp/lychee-a11y/test/"
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/drives-pages/pretend.py" "$PI:/tmp/lychee-a11y/test/"

if [ "${1:-}" = slow ]; then
    exec ssh -t "${SSH_OPTS[@]}" "$PI" 'sudo python3 -B /tmp/lychee-a11y/test/slow-keys.py /tmp/lychee-a11y/code/session/lychee-keys'
fi

rm -f "$REPO_DIR"/shots/a11y-*.png
pi "bash -s" "$@" <<'REMOTE'
[ $# -gt 0 ] || set -- page touch contrast dark largest reader drives speech lock login motion
cd /tmp/lychee-a11y && rm -f out/*
# wvkbd and the AT-SPI bindings, unpacked here when the Pi does not have them
if ! ls root/usr/lib/*/girepository-1.0/DBus-1.0.typelib >/dev/null 2>&1; then
    mkdir -p debs && (cd debs && apt-get download wvkbd gir1.2-atspi-2.0 gir1.2-freedesktop >/dev/null 2>&1)
    for d in debs/*.deb; do dpkg -x "$d" root; done
fi
python3 -B test/sticky-keys.py code/session/lychee-labwc
part() (       # every part has a screen, a HOME and a D-Bus of its own
    export HOME=$(mktemp -d) XDG_RUNTIME_DIR=$(mktemp -d)
    unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
    chmod 700 "$XDG_RUNTIME_DIR"
    timeout 60 dbus-run-session -- bash test/session.sh $1 </dev/null >out/$1.txt 2>/dev/null
    rm -rf "$HOME" "$XDG_RUNTIME_DIR" 2>/dev/null || true
)
# Four at a time, so the Pi does not get too busy to be a fair test
while [ $# -gt 0 ]; do
    for i in 1 2 3 4; do [ $# -gt 0 ] || break; part $1 & shift; done; wait
done
cat out/*.txt | grep -v "^SpiRegistry"
cat out/*.log | grep -iE "error|warn|\.qml\[?:?[0-9]+" | grep -viE "portal|dbus\.|pipewire|File does not exist|has a missing icon" | sort | uniq -c | head -20 || true
REMOTE
rsync -a -e "ssh ${SSH_OPTS[*]}" --include="*.png" --exclude="*" "$PI:/tmp/lychee-a11y/out/" "$REPO_DIR/shots/"
ls "$REPO_DIR"/shots/a11y-*.png 2>/dev/null || true

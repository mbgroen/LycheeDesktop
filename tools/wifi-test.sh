#!/usr/bin/env bash
# Tests choosing a Wi-Fi network in Settings → Wi-Fi and network, off-screen, with a pretend NetworkManager (tools/wifi/nm.py)
# on a D-Bus of its own and a pretend nmcli: the list, joining with a wrong and a right password, known, open and hidden
# networks, trouble, the keyboard, what a screen reader hears; and joining as the first start does (session/lychee-wifi-join). The network of the computer itself is never touched.
# Pictures: shots/wifi-*.png. Half a minute.
#
#   tools/wifi-test.sh              on the Pi
#   ON=docker tools/wifi-test.sh    in the container of tools/docker.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-wifi.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps" "$REPO_DIR/shell" "$REPO_DIR/themes" "$REPO_DIR/branding" "$REPO_DIR/session" "$TOOLS_DIR/wifi" "$PI:$there/"
code=0
pi "bash -s" "$there" <<'REMOTE' || code=1
export there=$1 LYCHEE_TEST=1 LANG=en_GB.UTF-8 LANGUAGE=en
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
export HOME=$there/home XDG_RUNTIME_DIR=$there/run PATH=$there/wifi:$PATH
mkdir -p $HOME/.config/lychee $there/out; mkdir -m 700 $XDG_RUNTIME_DIR
# At the same time, on a bus of its own: joining as the first start does
timeout -k 5 100 dbus-run-session -- bash -c 'DBUS_SYSTEM_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS python3 -B $there/wifi/join.py $there' </dev/null >$there/join.log 2>&1 & join=$!
timeout -k 5 150 dbus-run-session -- bash -c '
  export DBUS_SYSTEM_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS
  WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 & labwc=$!
  for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
  export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
  wlr-randr --output HEADLESS-1 --custom-mode 1100x1000 >/dev/null 2>&1
  python3 -B $there/wifi/page.py $there $there/out 2>$there/log; code=$?
  kill $labwc; exit $code' </dev/null 2>/dev/null
code=$?
wait $join || code=1; cat $there/join.log
grep -E -A12 "Traceback|Error|\.qml:[0-9]+" $there/log | grep -v portal | head -40
exit $code
REMOTE
rsync -a -e "ssh ${SSH_OPTS[*]}" "$PI:$there/out/" "$REPO_DIR/shots/"
exit $code

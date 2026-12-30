#!/usr/bin/env bash
# Measures on the Pi how fluid Camera Studio records, off-screen with a pretend camera; one after
# another, under a minute.   tools/camera-measure.sh [1280x720 …]
set -euo pipefail
. "$(dirname "$0")/lib.sh"
there="$(pi 'mktemp -d /tmp/lychee-camera.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps" "$REPO_DIR/shell" "$REPO_DIR/themes" "$REPO_DIR/session" "$TOOLS_DIR/camera" "$PI:$there/"
pi "bash -s" "$there" "$@" <<'REMOTE'
export there=$1 LANGUAGE=en; shift
[ $# -gt 0 ] || set -- 1280x720 1920x1080
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
. $there/camera/env.sh
export HOME=$there/home XDG_RUNTIME_DIR=$there/run; mkdir -p $HOME; mkdir -m 700 $XDG_RUNTIME_DIR
dbus-run-session -- bash -c '
  WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 labwc >/dev/null 2>&1 & labwc=$!; sleep 2
  export WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$") QT_QPA_PLATFORM=wayland
  for size; do for kind in rgb jpeg; do timeout 50 python3 -B $there/camera/measure.py $there $size $kind 2>$there/log || grep -vE "qt.multimedia.ffmpeg|SpiReg" $there/log | head -6; done; done
  kill $labwc' _ "$@" 2>/dev/null
REMOTE

#!/usr/bin/env bash
# Uses Camera Studio with the real USB camera in the Pi and its microphone, off-screen (a minute). It prints only
# numbers; what it records is thrown away and the settings of the camera are put back. Close Camera Studio on the Pi first.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
there="$(pi 'mktemp -d /tmp/lychee-camera.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps" "$REPO_DIR/shell" "$REPO_DIR/themes" "$REPO_DIR/session" "$TOOLS_DIR/camera" "$PI:$there/"
pi "bash -s" "$there" <<'REMOTE'
export there=$1 LANGUAGE=en
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
. $there/camera/env.sh
export PULSE_SERVER=unix:/run/user/$(id -u)/pulse/native      # the real microphone
export HOME=$there/home XDG_RUNTIME_DIR=$there/run; mkdir -p $HOME; mkdir -m 700 $XDG_RUNTIME_DIR
dbus-run-session -- bash -c '
  WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 labwc >/dev/null 2>&1 & labwc=$!; sleep 2
  export WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$") QT_QPA_PLATFORM=wayland
  timeout 110 python3 -B $there/camera/real.py $there 2>$there/log; code=$?
  grep -vE "SpiReg|TypeError: Cannot read|qt.multimedia.ffmpeg: Using" $there/log | sort | uniq -c | sort -rn | cut -c1-220 | head -12
  kill $labwc; exit $code' 2>/dev/null
REMOTE

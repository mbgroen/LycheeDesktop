#!/usr/bin/env bash
# Tests on the Pi the help of every app: the button, the topics and pictures, English,
# Dutch, German, Finnish and the fallback to English (Japanese), all without a network. Off-screen, with its
# own copy of the code, headless labwc, D-Bus session, HOME and runtime folder.
# Pictures of the help window go to shots/help-*.png.
#
#   tools/help-test.sh             all apps
#   tools/help-test.sh music       only this one
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-help.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps" "$REPO_DIR/themes" "$REPO_DIR/shell" "$TOOLS_DIR/help/check.py" "$PI:$there/"
pi "bash -s" "$there" "$@" <<'REMOTE'
export there=$1; shift
[ $# -gt 0 ] || set -- settings market music pilab backup drives camera photos assistant
export apps="$*" LYCHEE_TEST=1 LANG=en_GB.UTF-8 HOME=$there/home XDG_RUNTIME_DIR=$there/run
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
mkdir -p $there/out $HOME; mkdir -m 700 $XDG_RUNTIME_DIR
# unshare: no network at all, the help has to work without it (only for the app: labwc 0.8.3
# of Debian does not start in it)
timeout -k 5 200 dbus-run-session -- bash -c '
  WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 & labwc=$!
  for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
  export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
  wlr-randr --output HEADLESS-1 --custom-mode 1200x800 >/dev/null 2>&1
  for app in $apps; do for lang in en nl de fi ja; do
      LANGUAGE=$lang timeout 40 unshare --map-current-user --net python3 -B $there/check.py $there $app $there/out 2>>$there/errors.log || echo "FAIL $app $lang: did not finish"
  done; done
  kill $labwc' < /dev/null 2>/dev/null
grep -E "Traceback|Error|\.qml:[0-9]+" $there/errors.log 2>/dev/null | grep -v portal | sort | uniq -c | head -15 || true
grep -B4 "Errno 101" $there/errors.log | grep -m3 "File \"$there/apps" | sed "s|$there/||" || true
REMOTE
rm -f "$REPO_DIR"/shots/help-*.png
rsync -a -e "ssh ${SSH_OPTS[*]}" "$PI:$there/out/" "$REPO_DIR/shots/"

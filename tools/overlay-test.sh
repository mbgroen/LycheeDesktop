#!/usr/bin/env bash
# Tests "Forget changes at restart" (the overlay file system, Settings →
# Startup and speed) on the test Pi without a restart and without a password: the
# helper lychee-system and the Pi's own raspi-config run in a namespace of their
# own, with a pretend boot partition, /etc and overlay. Nothing real is changed.
# Then it clicks through the page, off-screen. Pictures go to shots/overlay-*.png.
#
#   tools/overlay-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-overlay.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps" "$REPO_DIR/shell" "$REPO_DIR/themes" "$REPO_DIR/session" "$TOOLS_DIR"/overlay/* "$PI:$there/"
code=0
pi "bash -s" "$there" <<'REMOTE' || code=$?
export there=$1 LYCHEE_TEST=1 LANG=en_GB.UTF-8 LANGUAGE=en
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
mkdir $there/out
world() { unshare -Urm bash $there/helper.sh $there $1 >$there/$1.txt 2>&1 || echo "FAIL $1 stopped halfway" >>$there/$1.txt; }
page() (
    export HOME=$there/home-$1 XDG_RUNTIME_DIR=$there/run-$1
    mkdir -p $HOME/.config/lychee; mkdir -m 700 $XDG_RUNTIME_DIR
    timeout -k 5 50 dbus-run-session -- bash -c '
      WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 & labwc=$!
      for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
      export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
      wlr-randr --output HEADLESS-1 --custom-mode 1100x760 >/dev/null 2>&1
      python3 -B $there/page.py $there $there/out 2>$there/page.log; code=$?
      kill $labwc; exit $code' >$there/page.txt 2>/dev/null </dev/null || echo "FAIL page" >>$there/page.txt
)
world normal & world overlay & page one & wait      # they share nothing
cat $there/*.txt | grep -v ^SpiRegistry
grep -E "Traceback|Error|File|\.qml:[0-9]+" $there/page.log | grep -v portal | sort | uniq -c | head -20
! grep -q FAIL $there/*.txt
REMOTE
rsync -a -e "ssh ${SSH_OPTS[*]}" "$PI:$there/out/" "$REPO_DIR/shots/"
ls "$REPO_DIR"/shots/overlay-*.png
exit $code

#!/usr/bin/env bash
# Clicks through the app Backup (My files, also without a disk; the whole system, for this and for a second computer)
# and Settings → Startup and speed (config.txt), the proxy server, completely off and Advanced, off-screen, with a pretend sudo and a config.txt
# of its own: nothing real is copied or changed. All at the same time, under a minute.
# Pictures go to shots/boot-pages-*.png.
#
#   tools/boot-pages-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-boot-pages.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps" "$REPO_DIR/shell" "$REPO_DIR/themes" "$REPO_DIR/session" "$TOOLS_DIR/boot-pages/pages.py" "$PI:$there/"
code=0
pi "bash -s" "$there" <<'REMOTE' || code=$?
export there=$1 LYCHEE_TEST=1 LANG=en_GB.UTF-8 LANGUAGE=en
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
mkdir $there/out
one() (
    export part=$1 HOME=$there/home-$1 XDG_RUNTIME_DIR=$there/run-$1
    mkdir -p $HOME/.config/lychee; mkdir -m 700 $XDG_RUNTIME_DIR
    timeout -k 5 50 dbus-run-session -- bash -c '
      WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 & labwc=$!
      for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
      export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
      wlr-randr --output HEADLESS-1 --custom-mode 1100x760 >/dev/null 2>&1
      python3 -B $there/pages.py $there $there/out $part 2>$there/$part.log; code=$?
      kill $labwc; exit $code' >$there/$part.txt 2>/dev/null </dev/null || echo "FAIL $part" >>$there/$part.txt
)
for part in home none system second boot network power advanced tv; do one $part & done; wait
cat $there/*.txt | grep -v ^SpiRegistry
cat $there/*.log | grep -E "Traceback|Error|File|\.qml:[0-9]+" | grep -v portal | sort | uniq -c | head -20
! grep -q FAIL $there/*.txt
REMOTE
rsync -a -e "ssh ${SSH_OPTS[*]}" "$PI:$there/out/" "$REPO_DIR/shots/"
ls "$REPO_DIR"/shots/boot-pages-*.png
exit $code

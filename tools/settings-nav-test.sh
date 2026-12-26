#!/usr/bin/env bash
# Tests on the Pi that every page of Settings can be reached with the mouse and with the
# keyboard, by its name and by a search. Off-screen, with its own copy of the code,
# headless labwc, D-Bus session, HOME and runtime folder. Pictures go to shots/nav-*.png.
#
#   tools/settings-nav-test.sh             all parts, at the same time (under a minute)
#   tools/settings-nav-test.sh keys nl     only these: mouse, pieces, keys, search, largest, laptop (a
#                                          pretend one: what only a Pi has is not there), or a
#                                          language (a picture of the overview in it)
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-nav.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps" "$REPO_DIR/shell" "$REPO_DIR/themes" "$REPO_DIR/branding" "$REPO_DIR/session" "$TOOLS_DIR/settings-nav/nav.py" "$PI:$there/"
pi "bash -s" "$there" "$@" <<'REMOTE'
export there=$1 LYCHEE_TEST=1 LANG=en_GB.UTF-8; shift
[ $# -gt 0 ] || set -- mouse pieces keys search largest laptop nl
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
mkdir $there/out
one() (          # one <part>: a screen, a HOME and a D-Bus of its own
    export part=$1 HOME=$there/home-$1 XDG_RUNTIME_DIR=$there/run-$1 LANGUAGE=en
    mkdir -p $HOME/.config/lychee; mkdir -m 700 $XDG_RUNTIME_DIR
    timeout -k 5 50 dbus-run-session -- bash -c '
      WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 & labwc=$!
      for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
      export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
      wlr-randr --output HEADLESS-1 --custom-mode 1100x760 >/dev/null 2>&1
      case $part in
      mouse|pieces|keys|search|largest|laptop) python3 -B $there/nav.py $there $there/out $part 2>$there/$part.log ;;
      *) LANGUAGE=$part python3 -B $there/apps/settings/settings.py 2>$there/$part.log & sleep 9; grim $there/out/nav-$part.png; kill -9 $! ;;
      esac
      kill $labwc' >$there/$part.txt 2>/dev/null </dev/null || { [ $? = 124 ] && echo "FAIL $part: not finished in 50 s" >>$there/$part.txt; }
)
for part in "$@"; do one $part & done; wait
cat $there/*.txt | grep -v ^SpiRegistry
cat $there/*.log | grep -E "Traceback|Error|\.qml:[0-9]+" | grep -v portal | sort | uniq -c | head -20 || true
REMOTE
rm -f "$REPO_DIR"/shots/nav-*.png
rsync -a -e "ssh ${SSH_OPTS[*]}" "$PI:$there/out/" "$REPO_DIR/shots/"
ls "$REPO_DIR"/shots/nav-*.png

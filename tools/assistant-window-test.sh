#!/usr/bin/env bash
# Uses the window of Pit Crew with a pretend mouse, keyboard, model and keyring, off-screen on
# the test Pi: no key, no costs. All at the same time, half a minute. Pictures: shots/assistant-*.png.
#
#   tools/assistant-window-test.sh [talk|faults|flow|extensions|look-light|look-dark|look-largest|look-<language>…]
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-assistant-window.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps" "$REPO_DIR/themes" "$REPO_DIR/shell" "$TOOLS_DIR/assistant" "$REPO_DIR/packaging/goose.json" "$PI:$there/"
rm -f "$REPO_DIR"/shots/assistant-*.png
code=0
pi "bash -s" "$there" "$@" <<'REMOTE' || code=$?
export there=$1 LYCHEE_TEST=1 LANG=en_GB.UTF-8; shift
[ $# -gt 0 ] || set -- talk faults flow extensions look-light look-dark look-largest look-de
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
goose=$(bash $there/assistant/goose.sh $there/goose.json) || exit 1; export goose
mkdir $there/out
one() (
    export part=$1 HOME=$there/home-$1 XDG_RUNTIME_DIR=$there/run-$1 LANGUAGE=en
    mkdir -p $HOME/.config/lychee; mkdir -m 700 $XDG_RUNTIME_DIR
    case $part in
        look-dark) echo '{"mode": "dark", "accent": "#D9506A", "dark": "#F4A6B7", "soft": "#46242F", "deep": "#B8304F"}' > $HOME/.config/lychee/colors ;;
        look-largest) echo 1.5 > $HOME/.config/lychee/text-size ;;
        talk|faults|flow|extensions|look-light) ;;
        look-*) LANGUAGE=${part#look-} ;;
    esac
    timeout -k 5 100 dbus-run-session -- bash -c '
      WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 & labwc=$!
      for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
      export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
      wlr-randr --output HEADLESS-1 --custom-mode 1040x760 >/dev/null 2>&1
      python3 -B $there/assistant/window.py $there $there/out $goose $part 2>$there/$part.log; code=$?
      kill $labwc; exit $code' >$there/$part.txt 2>/dev/null </dev/null || echo "FAIL $part" >>$there/$part.txt
)
for part in "$@"; do one $part & done; wait
cat $there/*.txt | grep -v ^SpiRegistry
cat $there/*.log | grep -E "Traceback|Error|File|\.qml:[0-9]+" | grep -v portal | sort | uniq -c | head -20
left=$(pgrep -fa "$there" | grep -E 'goose|bwrap' || true); [ -z "$left" ] && echo 'ok   nothing is left running' || { echo "FAIL left running: $left" | tee $there/left.txt; }
! grep -q FAIL $there/*.txt
REMOTE
rsync -a -e "ssh ${SSH_OPTS[*]}" "$PI:$there/out/" "$REPO_DIR/shots/"
exit $code

#!/usr/bin/env bash
# Uses the app Drives with a pretend mouse and keyboard, off-screen, with pretend disks:
# nothing real is touched. All at the same time, half a minute. Pictures go to shots/drives-*.png.
#
#   tools/drives-pages-test.sh             all parts
#   tools/drives-pages-test.sh keys de     only these: mouse, keys, check, crypt, image, parts, dark, largest, or a language
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-drives-pages.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps" "$REPO_DIR/shell" "$REPO_DIR/themes" "$REPO_DIR/session" "$TOOLS_DIR/drives-pages" "$PI:$there/"
rm -f "$REPO_DIR"/shots/drives-*.png
code=0
pi "bash -s" "$there" "$@" <<'REMOTE' || code=$?
export there=$1 LYCHEE_TEST=1 LANG=en_GB.UTF-8; shift
[ $# -gt 0 ] || set -- mouse keys check crypt image parts dark largest nl de fi
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
mkdir $there/out
one() (
    export part=$1 HOME=$there/home-$1 XDG_RUNTIME_DIR=$there/run-$1 LANGUAGE=en
    mkdir -p $HOME/.config/lychee; mkdir -m 700 $XDG_RUNTIME_DIR
    case $part in
        dark) echo '{"mode": "dark", "accent": "#D9506A", "dark": "#F4A6B7", "soft": "#46242F", "deep": "#B8304F"}' > $HOME/.config/lychee/colors ;;
        largest) echo 1.5 > $HOME/.config/lychee/text-size ;;
        mouse|keys|check|crypt|image|parts) ;;
        *) LANGUAGE=$part ;;
    esac
    timeout -k 5 60 dbus-run-session -- bash -c '
      WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 & labwc=$!
      for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
      export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
      wlr-randr --output HEADLESS-1 --custom-mode 1040x720 >/dev/null 2>&1
      python3 -B $there/drives-pages/pages.py $there $there/out $part 2>$there/$part.log; code=$?
      kill $labwc; exit $code' >$there/$part.txt 2>/dev/null </dev/null || echo "FAIL $part" >>$there/$part.txt
)
for part in "$@"; do one $part & done; wait
cat $there/*.txt | grep -v ^SpiRegistry
cat $there/*.log | grep -E "Traceback|Error|File|\.qml:[0-9]+" | grep -v portal | sort | uniq -c | head -20
! grep -q FAIL $there/*.txt
REMOTE
rsync -a -e "ssh ${SSH_OPTS[*]}" "$PI:$there/out/" "$REPO_DIR/shots/"
ls "$REPO_DIR"/shots/drives-*.png | wc -l
exit $code

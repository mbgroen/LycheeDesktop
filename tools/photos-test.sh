#!/usr/bin/env bash
# Uses Photos off-screen with pretend photos, mouse and keyboard: editing (the original must always stay), finding,
# importing, the window, 6000 photos. The parts run at the same time, under a minute. Pictures go to shots/photos-*.png.
#
#   tools/photos-test.sh                 all parts (ON=docker: in the container on this Mac)
#   tools/photos-test.sh editor de       only these: editing finding bringing (without a window) window deleting
#                                        editor import open
#                                        empty many dark hc largest small, or a language
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-photos.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps" "$REPO_DIR/shell" "$REPO_DIR/themes" "$TOOLS_DIR/photos" "$PI:$there/"
rm -f "$REPO_DIR"/shots/photos-*.png
code=0
pi "bash -s" "$there" "$@" <<'REMOTE' || code=$?
export there=$1 LYCHEE_TEST=1 LANG=en_GB.UTF-8; shift
[ $# -gt 0 ] || set -- editing finding bringing window deleting editor import open empty many dark hc largest small nl de
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
mkdir $there/out
. $there/photos/env.sh
one() (
    export part=$1 HOME=$there/home-$1 XDG_RUNTIME_DIR=$there/run-$1 LANGUAGE=en GIO_USE_VOLUME_MONITOR=unix
    mkdir -p $HOME/.config/lychee; mkdir -m 700 $XDG_RUNTIME_DIR
    case $part in
        dark) echo '{"mode": "dark", "accent": "#D9506A", "dark": "#F4A6B7", "soft": "#46242F", "deep": "#B8304F"}' > $HOME/.config/lychee/colors ;;
        hc) echo '{"mode": "light", "contrast": "high", "accent": "#B8304F", "dark": "#5C1427", "soft": "#FBE4EA", "deep": "#8E1F3B"}' > $HOME/.config/lychee/colors ;;
        largest) echo 1.5 > $HOME/.config/lychee/text-size ;;
        finding) LANGUAGE=nl LANG=nl_NL.UTF-8 ;;
        ??|pt_BR) LANGUAGE=$part; LANG=$(locale -a | grep -m1 "^${part}_\|^$part\." || echo en_GB.utf8) ;;
    esac
    timeout -k 5 60 dbus-run-session -- bash -c '
      case $part in editing|finding|bringing) export QT_QPA_PLATFORM=offscreen; exec python3 -B $there/photos/check.py $there $there/out $part 2>$there/$part.log ;; esac
      WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 & labwc=$!
      for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
      export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
      wlr-randr --output HEADLESS-1 --custom-mode 1200x840 >/dev/null 2>&1
      python3 -B $there/photos/check.py $there $there/out $part 2>$there/$part.log; code=$?
      kill $labwc; exit $code' >$there/$part.txt 2>/dev/null </dev/null || echo "FAIL $part ended with an error" >>$there/$part.txt
)
# Four at a time on a Pi, more where there are more processors; the one that measures goes last, alone
for part in "$@"; do [ $part = many ] && continue; while [ $(jobs -rp | wc -l) -ge $(( $(nproc) > 9 ? $(nproc) / 2 + 2 : 4 )) ]; do sleep 0.2; done; one $part & done; wait
case " $* " in *" many "*) one many ;; esac
cat $there/*.txt | grep -v ^SpiRegistry
cat $there/*.log | grep -E "Traceback|Error|File|\.qml:[0-9]+" | grep -v portal | sort | uniq -c | head -20
! grep -q FAIL $there/*.txt
REMOTE
rsync -a -e "ssh ${SSH_OPTS[*]}" "$PI:$there/out/" "$REPO_DIR/shots/"
exit $code

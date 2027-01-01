#!/usr/bin/env bash
# Copies and pastes as a person does, with a pretend mouse and keyboard, off-screen: in the fields of every app
# and of the shell, by menu and by keys, between programs (a note, Xwayland, the terminal) and after one has closed.
# Each part has its own labwc, D-Bus session, HOME and runtime folder, so nothing touches the real clipboard.
# All at the same time, about a minute. Pictures: shots/copy-paste-*.png.
#
#   ON=docker tools/copy-paste-test.sh                (tools/docker.sh start first)
#   ON=docker tools/copy-paste-test.sh between lock   only these parts
#   CODE=<folder> …                                 the code of another folder, such as an older version
#   tools/copy-paste-test.sh office vnc               on the Pi: Chromium, LibreOffice and the VNC server
#
# Parts: the apps (settings music market backup drives photos assistant setup greeter), and
#   fields    no field is without the menu (on this Mac)
#   between   a note, a program on Xwayland and the terminal, with an app of ours
#   keep      what stays when a program closes, and what must not (session/lychee-clipboard)
#   terminal  Pit Crew in the terminal
#   shell     Compass and the name of a file on the desktop
#   lock      no pasting at the lock screen
#   office    Chromium and LibreOffice, where they are
#   vnc       text to and from a VNC viewer
# It needs wl-clipboard, mousepad and lxterminal; what the Pi does not have it borrows from the container.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
code=0
[ $# -gt 0 ] || set -- fields settings music market backup drives photos assistant setup greeter between keep terminal shell lock vnc
parts=""
for part in "$@"; do if [ "$part" = fields ]; then python3 -B "$TOOLS_DIR/copy-paste/check.py" "${CODE:-$REPO_DIR}" || code=1; else parts="$parts $part"; fi; done
[ -n "$parts" ] || exit $code
there="$(pi 'mktemp -d /tmp/lychee-copy-paste.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
pi "mkdir -p $there/code $there/tools $there/bin $there/out"
for dir in shell session branding themes apps; do rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "${CODE:-$REPO_DIR}/$dir/" "$PI:$there/code/$dir/" & done
for dir in copy-paste desktop-icons login assistant drives-pages; do rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/$dir/" "$PI:$there/tools/$dir/" & done; wait
for program in wl-copy wl-paste; do
    pi "command -v $program >/dev/null" || docker exec "lychee-test${DOCKER_PORT:+-$DOCKER_PORT}" cat /usr/bin/$program | pi "cat > $there/bin/$program; chmod +x $there/bin/$program"
done
# shellcheck disable=SC2086   # a list
pi "bash -s" "$there" $parts <<'REMOTE' || code=1
export there=$1 code=$1/code LYCHEE_DIR=$1/code LYCHEE_TEST=1 LANG=en_GB.UTF-8 LANGUAGE=en LYCHEE_COMPUTER=pi5 SIZE=1200x800 PATH=$1/bin:$PATH; shift
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_CONFIG_HOME XDG_DATA_HOME
printf '#!/bin/sh\necho "$DISPLAY" > "$XDG_RUNTIME_DIR/display"\n' > $there/bin/display; chmod +x $there/bin/display
one() (
    export part=$1 HOME=$there/home-$1 XDG_RUNTIME_DIR=$there/run-$1
    mkdir -p $HOME/.config/lychee; mkdir -m 700 $XDG_RUNTIME_DIR
    timeout -k 5 150 dbus-run-session -- bash -c '
      WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -s "$there/bin/display" >/dev/null 2>&1 & labwc=$!
      for i in $(seq 50); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.1; done
      export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
      for i in $(seq 20); do [ -s $XDG_RUNTIME_DIR/display ] && break; sleep 0.1; done; export DISPLAY=$(cat $XDG_RUNTIME_DIR/display)
      wlr-randr --output HEADLESS-1 --custom-mode $SIZE >/dev/null 2>&1
      [ ! -x $code/session/lychee-clipboard ] || $code/session/lychee-clipboard & sleep 0.3
      case $part in
        between|keep|terminal|office|shell|lock) python3 -B $there/tools/copy-paste/programs.py $code $there/out $part ;;
        vnc) python3 -B $there/tools/copy-paste/vnc.py ;;
        *) python3 -B $there/tools/copy-paste/app.py $code $there/out $part ;;
      esac 2>$there/$part.log; result=$?
      kill $labwc; exit $result' >$there/$part.txt 2>/dev/null </dev/null || echo "FAIL $part: not good (or too slow)" >>$there/$part.txt
)
for part in "$@"; do one $part & done; wait
for part in "$@"; do grep -v ^SpiRegistry $there/$part.txt; done
grep -hE "Traceback|^\w*Error|File|\.qml:[0-9]+" $there/*.log | grep -vE "portal|of null$" | sort | uniq -c | head -20
! grep -q FAIL $there/*.txt
REMOTE
rsync -a -e "ssh ${SSH_OPTS[*]}" "$PI:$there/out/" "$REPO_DIR/shots/"
exit $code

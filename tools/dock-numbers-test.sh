#!/usr/bin/env bash
# Tests the numbers on the icons in the Dock, off-screen: notifications (by the id of an app or its name), apps that
# give a number themselves (com.canonical.Unity.LauncherEntry) and the unread mails of a pretend mailbox of Mail,
# each part with a D-Bus session and HOME of its own, so never with your mail. The parts run at the same time.
# Pictures: shots/numbers-*.png. A minute.
#
#   tools/dock-numbers-test.sh             on the Pi
#   tools/dock-numbers-test.sh mail        only that part (notes, own, mail, look)
#   ON=docker tools/dock-numbers-test.sh   in the container of tools/docker.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-numbers.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
pi "mkdir -p $there/code $there/pictures"
for dir in shell session branding themes apps; do rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/code/$dir/" & done; wait
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/desktop-icons" "$TOOLS_DIR/dock-numbers" "$PI:$there/code/"
one() {      # one <part>
    pi "bash -s" "$there" "$1" <<'REMOTE'
export part=$2 there=$1/$2 code=$1/code out=$1/$2/out LYCHEE_DIR=$1/code LYCHEE_TEST=1 LANG=en_GB.UTF-8 LANGUAGE=en USER=pi
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_CONFIG_HOME XDG_DATA_HOME
export HOME=$there/home XDG_RUNTIME_DIR=$there/run LYCHEE_COMPUTER=pi5 PATH=$there/bin:$PATH
menu=$HOME/.local/share/applications; mkdir -p $out $there/bin $HOME/.config/lychee $menu; mkdir -m 700 $XDG_RUNTIME_DIR
# what the shell says aloud, and how often it looks in the mailbox
printf '#!/bin/sh\necho "$@" >> $HOME/spoken\n' > $there/bin/spd-say; printf '#!/bin/sh\nexec sleep 100\n' > $there/bin/orca
printf '#!/bin/sh\ncase "$1" in *lychee-unread-mail) echo x >> $HOME/looks ;; esac\nexec /usr/bin/python3 "$@"\n' > $there/bin/python3; chmod +x $there/bin/*
for e in $code/apps/*/lychee-*.desktop; do a=${e%/*}; sed "s|@DIR@|$a|" "$e" > "$menu/${e##*/}"; done
entry() { printf '[Desktop Entry]\nType=Application\nName=%s\nIcon=%s\nExec=true\n' "$2" "$1" > "$menu/$1.desktop"; }
entry org.gnome.Geary Geary; entry org.example.App "Chat example"; entry org.telegram.desktop Telegram; entry org.other.App "Other example"; entry chromium Chromium
printf '%s\n' chromium org.gnome.Geary lychee-market lychee-drives lychee-music org.example.App org.other.App org.telegram.desktop > $HOME/.config/lychee/dock
echo on > $HOME/.config/lychee/dock-trash
echo '{"screenReader": true}' > $HOME/.config/lychee/accessibility.json
timeout -k 5 170 dbus-run-session -- bash -c '
  WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $code/session/labwc >/dev/null 2>&1 & labwc=$!
  for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
  export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
  wlr-randr --output HEADLESS-1 --custom-mode 1600x900
  sleep 8
  /usr/bin/python3 -B $code/dock-numbers/walk.py $code $out $part > $out/result.txt 2>&1; echo $? > $out/status
  cp $HOME/.cache/lychee/shell.log $out/shell.log 2>/dev/null
  mine() { for p in $(pgrep "$@"); do grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && echo $p; done; }
  for p in $(mine -f "[q]s -p $code/shell|[s]wayidle|$there/bin/[o]rca"); do kill -9 $p; done
  sleep 1; left=$(mine -x busctl)
  if [ -z "$left" ]; then echo "ok   nothing keeps listening when the shell is gone"; else echo "FAIL busctl keeps running"; echo 1 > $out/status; kill $left; fi >> $out/result.txt
  kill $labwc' >/dev/null 2>&1 </dev/null
sed "s/^/$part  /" $out/result.txt
cp $out/numbers-*.png $1/pictures/ 2>/dev/null
sed "s/\x1b\[[0-9;]*m//g" $out/shell.log 2>/dev/null | grep -E "\.qml:[0-9]+" | grep -vE "portal|pipewire" | sort | uniq -c | head
exit "$(cat $out/status 2>/dev/null || echo 1)"
REMOTE
}
code=0; pids=()
for part in ${@:-notes own mail look}; do one "$part" & pids+=($!); done
for p in "${pids[@]}"; do wait "$p" || code=1; done
scp -q "${SSH_OPTS[@]}" "$PI:$there/pictures/numbers-*.png" "$REPO_DIR/shots/" 2>/dev/null || true      # only the part look makes them
exit $code

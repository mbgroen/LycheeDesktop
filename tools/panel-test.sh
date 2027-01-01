#!/usr/bin/env bash
# Uses the Dock, Compass and the quick panel with a pretend mouse and keyboard, off-screen: the search button and typing
# at once, choosing apps and finding settings and files in Compass, every part of the panel with Tab, what a screen reader hears, one step deeper and back, and that the panel stays
# above the Dock, on a normal and a small screen. Pictures: shots/panel-*.png. Under a minute.
#
#   tools/panel-test.sh             on the Pi, which borrows wtype from the container of tools/docker.sh
#   ON=docker tools/panel-test.sh   in that container
#   SIZES=1024x600 tools/panel-test.sh   only that screen
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-panel.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
pi "mkdir -p $there/code $there/bin"
for dir in shell session branding themes apps; do rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/code/$dir/" & done; wait
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/desktop-icons" "$TOOLS_DIR/panel" "$PI:$there/code/"
if ! pi 'command -v wtype >/dev/null'; then
    docker exec "lychee-test${DOCKER_PORT:+-$DOCKER_PORT}" cat /usr/bin/wtype | pi "cat > $there/bin/wtype; chmod +x $there/bin/wtype"
fi
one() {      # one <width x height>
    pi "bash -s" "$there" "$1" <<'REMOTE'
export there=$1 SIZE=$2 code=$1/code out=$1/out-$2 LYCHEE_DIR=$1/code LYCHEE_TEST=1 LANG=en_GB.UTF-8 LANGUAGE=en USER=pi
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_CONFIG_HOME XDG_DATA_HOME
export HOME=$there/home-$2 XDG_RUNTIME_DIR=$there/run-$2 LYCHEE_COMPUTER=pi5 PATH=$there/bin:$there/bin-$2:$PATH
mkdir -p $HOME/.config/lychee $out $there/bin-$2; mkdir -m 700 $XDG_RUNTIME_DIR
printf '#!/bin/sh\necho "$@" >> $HOME/spoken\n' > $there/bin-$2/spd-say; printf '#!/bin/sh\nexec sleep 100\n' > $there/bin-$2/orca; for app in xdg-open nemo; do printf '#!/bin/sh\necho "%s $@" >> $HOME/opened\n' $app > $there/bin-$2/$app; done
printf '#!/bin/sh\n[ "$1" = open ] || exec /usr/bin/gio "$@"\necho "gio $@" >> $HOME/opened\n' > $there/bin-$2/gio; chmod +x $there/bin-$2/*
mkdir -p "$HOME/Documents/Zebra trip" $HOME/.zebra; touch "$HOME/Documents/Zebra (1) & café.txt" $HOME/.zebra/zebra-hidden.txt
mkdir -p $HOME/.local/share/applications      # a bare computer or container has no apps of its own
printf '[Desktop Entry]\nType=Application\nName=Htop\nExec=true\n' > $HOME/.local/share/applications/htop.desktop       # these two are left out of Compass
printf '[Desktop Entry]\nType=Application\nName=Schermafdruk\nExec=true\n' > $HOME/.local/share/applications/org.gnome.Screenshot.desktop
while read -r id cat name; do printf '[Desktop Entry]\nType=Application\nName=%s\nComment=Pretend app\nCategories=%s;\nExec=true\n' "$name" $cat > $HOME/.local/share/applications/lychee-test-$id.desktop; done <<'APPS'
draw Graphics Drawing board
paint Graphics Paint box
maps Education World maps
chess Game Chess club
notes Office Note book
radio AudioVideo Radio stations
code Development Code garden
mail Network Letter box
APPS
echo '{"screenReader": true}' > $HOME/.config/lychee/accessibility.json
timeout -k 5 130 dbus-run-session -- bash -c '
  WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $code/session/labwc >/dev/null 2>&1 & labwc=$!
  for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
  export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
  wlr-randr --output HEADLESS-1 --custom-mode $SIZE
  sleep 7
  python3 -B $code/panel/walk.py $code $out > $out/result.txt 2>&1; echo $? > $out/status
  cp $HOME/.cache/lychee/shell.log $out/shell.log 2>/dev/null
  for p in $(pgrep -f "[q]s -p $code/shell|[s]wayidle|bin-$SIZE/[o]rca"); do
      grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && kill $p
  done
  sleep 1; left=0
  for p in $(pgrep -x nmcli); do grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && { left=$((left + 1)); kill $p; }; done
  if [ $left = 0 ]; then echo "ok   nothing of the shell keeps running"; else echo "FAIL nothing of the shell keeps running: $left nmcli"; echo 1 > $out/status; fi >> $out/result.txt
  kill $labwc' >/dev/null 2>&1 </dev/null
sed "s/^/$SIZE  /" $out/result.txt
sed "s/\x1b\[[0-9;]*m//g" $out/shell.log 2>/dev/null | grep -E "\.qml:[0-9]+" | grep -vE "portal|pipewire" | sort | uniq -c | head
exit "$(cat $out/status 2>/dev/null || echo 1)"
REMOTE
}
code=0; pids=()
for size in ${SIZES:-1600x900 1024x600}; do one $size & pids+=($!); done
for p in "${pids[@]}"; do wait "$p" || code=1; done
scp -q "${SSH_OPTS[@]}" "$PI:$there/out-*/panel-*.png" "$REPO_DIR/shots/" || true
exit $code

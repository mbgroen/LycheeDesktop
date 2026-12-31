#!/usr/bin/env bash
# Tests the shortcuts for windows (halves, quarters, Show the desktop) and pulling at the edges and
# corners (resize: of any window, resize-app: of our own apps, also just inside), and pictures the title
# bars and the list of Alt+Tab, off-screen: its own copy of the code, headless labwc, D-Bus
# session, HOME and runtime folder. Meant for both labwc versions: ON=docker has the
# 0.8.3 of Debian, the Pi 0.20. The Pi has no wtype: it borrows the one of the container
# (tools/docker.sh start). Pictures go to shots/windows-*.png. A minute and a half.
#
#   ON=docker tools/windows-test.sh [snap|desktop|resize|resize-app]    one part, or all, two at a time
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
case "${1:-}" in
    snap|desktop|resize|resize-app) part=$1 ;;
    *) "$0" snap & snap=$!; "$0" desktop & desktop=$!
       bad=0; wait $snap || bad=1; wait $desktop || bad=1
       # Not all four at once: the keys of snap come too late then
       "$0" resize & resize=$!; "$0" resize-app & app=$!
       wait $resize || bad=1; wait $app || bad=1; exit $bad ;;
esac
there="$(pi 'mktemp -d /tmp/lychee-windows.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
pi "mkdir -p $there/code $there/out $there/bin"
for dir in shell session branding themes apps; do
    rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/code/$dir/"
done
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/windows/" "$TOOLS_DIR/desktop-icons/mouse.py" "$PI:$there/code/windows/"
if ! pi 'command -v wtype >/dev/null'; then
    docker info >/dev/null 2>&1 || { echo "No wtype there: start Docker and tools/docker.sh first, to borrow it."; exit 1; }
    docker exec "lychee-test${DOCKER_PORT:+-$DOCKER_PORT}" cat /usr/bin/wtype | pi "cat > $there/bin/wtype && chmod +x $there/bin/wtype"
fi
code=0
pi "bash -s" "$there" "$part" <<'REMOTE' || code=$?
export part=$2 there=$1 code=$1/code out=$1/out LYCHEE_DIR=$1/code LYCHEE_TEST=1 LANG=en_GB.UTF-8 LANGUAGE=en
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_CONFIG_HOME XDG_DATA_HOME LABWC_PID
export HOME=$there/home XDG_RUNTIME_DIR=$there/run PATH=$there/bin:$PATH
mkdir -p $HOME/.config/lychee; mkdir -m 700 $XDG_RUNTIME_DIR
# A pretend sudo: the theme of this test must not reach the real login screen
printf '#!/bin/sh\nexit 1\n' > $there/bin/sudo; chmod +x $there/bin/sudo
labwc --version | cut -d" " -f1,2
timeout -k 5 110 dbus-run-session -- bash -c '
  sh $code/session/lychee-theme Lychee "#B8304F" "#8E1F3B" "#FBE4EA" light
  WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $HOME/.config/lychee/labwc >$out/labwc.log 2>&1 & labwc=$!
  for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
  export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
  wlr-randr --output HEADLESS-1 --custom-mode 1600x900
  for i in $(seq 40); do timeout 2 qs -p $code/shell ipc call windows list >/dev/null 2>&1 && break; sleep 0.3; done
  sleep 2
  # A key of the test only: the window loose again, so that every line starts the same
  sed -i "s#</keyboard>#<keybind key=\"W-u\"><action name=\"UnMaximize\"/><action name=\"UnSnap\"/></keybind></keyboard>#" $HOME/.config/lychee/labwc/rc.xml
  cp $HOME/.config/lychee/labwc/rc.xml $out/rc.xml
  kill -HUP $labwc; sleep 1
  if [ $part = resize-app ]; then python3 -B $code/windows/app.py 2>>$out/window.log & red=$!
  else python3 -B $code/windows/window.py red "#ff0000" 2>>$out/window.log & red=$!; fi
  sleep 2
  press() { for k in $1; do case $k in
      Super+*) wtype -M logo -k ${k#Super+} -m logo ;;
      esac; sleep 0.4; done; }
  note() { echo "$1: $(grim -t ppm - | python3 -B $code/windows/where.py)" >> $out/result.txt; }
  if [ $part = snap ]; then
  for keys in Left Right Up Down "Left Up" "Left Down" "Right Up" "Right Down" "Up Left" "Up Right" "Down Left" "Down Right" \
              "Left Up Up" "Left Up Down" "Left Up Left" "Left Up Right" "Right Down Down" "Right Down Up" "Right Down Right" "Right Down Left" \
              "Up Down" "Left Right" "Left Up Down Down" "a Left" "a Up"; do      # a: maximised first
      press "$(printf "Super+%s " $keys)"; note "$keys"
      press Super+u
  done
  elif [ $part != desktop ]; then
      # 44: the title bar. Just outside a window labwc pulls, in the outermost strip of our own apps the window
      if [ $part = resize ]; then grips="1 10"; else grips="-3 0"; fi
      python3 -B $code/windows/resize.py 44 $grips >$out/result.txt 2>>$out/window.log
  else
  python3 -B $code/windows/window.py blue "#0000ff" 2>>$out/window.log & blue=$!
  sleep 2
  press "Super+u Super+Right"; note "two windows"
  grim $out/windows-titles.png
  wtype -M alt -k Tab -s 1500 -m alt & sleep 1; grim $out/windows-alt-tab.png; wait $!
  sleep 0.5
  press Super+d; note "show desktop"
  press Super+d; note "and back"
  kill $red; sleep 1
  press Super+d; note "desktop, one closed"
  press Super+d; note "back, one closed"
  kill $blue
  fi
  cp $HOME/.cache/lychee/shell.log $out/shell.log 2>/dev/null
  for p in $(pgrep -f "qs -p $code/shell|swayidle"); do
      grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && kill $p
  done
  kill $labwc' >/dev/null 2>$out/session.log </dev/null
# What labwc 0.20 does by itself; every version has to do the same
if [ $part = snap ]; then sed -i "s/red //; s/, blue hidden//" $out/result.txt; cat > $out/wanted.txt <<'SNAP'
Left: left
Right: right
Up: top
Down: bottom
Left Up: top left
Left Down: bottom left
Right Up: top right
Right Down: bottom right
Up Left: top left
Up Right: top right
Down Left: bottom left
Down Right: bottom right
Left Up Up: top
Left Up Down: left
Left Up Left: left
Left Up Right: top
Right Down Down: bottom
Right Down Up: right
Right Down Right: right
Right Down Left: bottom
Up Down: bottom
Left Right: right
Left Up Down Down: bottom left
a Left: left
a Up: top
SNAP
elif [ $part != desktop ]; then
    if [ $part = resize ]; then grips="+1 +10"; else grips="-3 +0"; fi
    for grip in $grips; do
        printf '%s\n' "left $grip: width" "right $grip: width" "bottom $grip: height"
        [ $part = resize-app ] || echo "top $grip: height"
        for corner in "bottom left" "bottom right"; do echo "$corner $grip: width and height"; done
        [ $part = resize-app ] || for corner in "top left" "top right"; do echo "$corner $grip: width and height"; done
    done > $out/wanted.txt
else cat > $out/wanted.txt <<'DESKTOP'
two windows: red loose, blue right
show desktop: red hidden, blue hidden
and back: red loose, blue right
desktop, one closed: red hidden, blue hidden
back, one closed: red hidden, blue right
DESKTOP
fi
bad=0
if diff $out/wanted.txt $out/result.txt; then echo "ok   $part: all $(wc -l < $out/wanted.txt) as wanted"; else echo "FAIL $part (< wanted, > what it did)"; bad=1; fi
grep -E "ERROR.*(rcxml|theme|action)" $out/labwc.log | cut -d"]" -f3- | sort -u | head
grep -E "Windows\.qml|shell\.qml" $out/shell.log | grep -iE "error|warn" | head -5
[ $bad = 0 ] || tail -18 $out/window.log
exit $bad
REMOTE
for picture in titles alt-tab; do      # a name for each computer: they can run at the same time
    [ "$part" != desktop ] || rsync -a -e "ssh ${SSH_OPTS[*]}" "$PI:$there/out/windows-$picture.png" "$REPO_DIR/shots/windows-$picture-${ON:-pi}.png"
done
exit $code

#!/usr/bin/env bash
# Tests the media keys of a keyboard (brightness, sound, media, flight mode) and the settings of
# mouse and touchpad on the test Pi, off-screen: its own copy of the code, headless labwc,
# D-Bus session, HOME and runtime folder. Keys are pressed with wtype (without it: the shell is told directly), the screen that is
# dimmed and the radios are pretend, and no radio is ever switched. Pictures go to
# shots/keys-*.png. Half a minute.
#
#   tools/keys-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-keys.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
pi "mkdir -p $there/code $there/out"
for dir in shell session branding themes apps; do
    rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/code/$dir/"
done
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/keys/" "$PI:$there/code/keys/"
code=0
pi "bash -s" "$there" <<'REMOTE' || code=$?
export there=$1 code=$1/code out=$1/out LYCHEE_DIR=$1/code LYCHEE_TEST=1 LANG=en_GB.UTF-8 LANGUAGE=en
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_CONFIG_HOME XDG_DATA_HOME
export HOME=$there/home XDG_RUNTIME_DIR=$there/run LYCHEE_COMPUTER=pi5-display
export LYCHEE_BACKLIGHT_DIR=$there/backlight LYCHEE_RFKILL_DIR=$there/rfkill
mkdir -p $HOME/.config/lychee $there/backlight/screen $there/rfkill/rfkill0 $there/bin; mkdir -m 700 $XDG_RUNTIME_DIR
echo 100 > $there/backlight/screen/max_brightness; echo 50 > $there/backlight/screen/brightness
echo 1 > $there/rfkill/rfkill0/soft; echo 0 > $there/rfkill/rfkill0/hard
# A pretend rfkill that says the kernel just switched, as it does at the flight mode key
printf '#!/bin/sh\nwhile sleep 0.3; do echo "1.0: idx 0 type 1 op 2 soft 1 hard 0"; done\n' > $there/bin/rfkill
chmod +x $there/bin/rfkill; export PATH=$there/bin:$PATH
# Settings of before the touchpad had its own, as an update finds them
echo '{"naturalScroll": true, "pointerSpeed": 0.5}' > $HOME/.config/lychee/input.json
python3 -B $code/session/lychee-labwc
cp $HOME/.config/lychee/labwc/rc.xml $out/rc.xml
timeout -k 5 70 dbus-run-session -- bash -c '
  WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $HOME/.config/lychee/labwc >$out/labwc.log 2>&1 & labwc=$!
  for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
  export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
  wlr-randr --output HEADLESS-1 --custom-mode 1600x900
  sleep 10
  ipc() { timeout 5 qs -p $code/shell ipc call "$@"; }
  press() {       # without wtype, call what labwc would call (the key bindings are then not tried)
      if command -v wtype >/dev/null; then wtype -k "$1"
      else ipc keys $(grep -A1 "key=\"$1\"" $code/session/labwc/rc.xml | sed -n "s/.*ipc call keys \([A-Za-z]*\).*/\1/p"); fi
      sleep "${2:-0.9}"; }
  note() { echo "$1 $(ipc keys status)" >> $out/result.txt; }
  press XF86MonBrightnessUp; note up; grim $out/keys-brightness.png
  press XF86MonBrightnessDown; note down
  # A computer that dims the screen itself at the key: told, not stepped again
  echo 30 > $there/backlight/screen/brightness
  press XF86MonBrightnessDown; note itself
  press XF86AudioRaiseVolume; note volume
  press XF86AudioMute; note mute
  press XF86AudioMicMute; note mic
  press XF86AudioPlay; note nothing
  QT_QPA_PLATFORM=offscreen python3 -B $code/keys/player.py $code 2>$out/player.log & player=$!
  sleep 3
  press XF86AudioPlay; note pause; grim $out/keys-media.png
  press XF86AudioNext; note next
  press XF86AudioPrev; note previous
  press XF86RFKill 1.4; note flight; grim $out/keys-flight.png
  sleep 2; echo "gone $(ipc keys status)" >> $out/result.txt
  cp $HOME/.cache/lychee/shell.log $out/shell.log 2>/dev/null
  kill $player
  for p in $(pgrep -f "qs -p $code/shell|swayidle|rfkill"); do
      grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && kill $p
  done
  kill $labwc' >/dev/null 2>&1 </dev/null
bad=0
check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: \"$2\", not \"$3\""; bad=1; fi; }
said() { grep -m1 "^$1 " $out/result.txt | cut -d' ' -f2-; }
check "brightness up" "$(said up)" "Brightness |  | 55"
check "brightness down" "$(said down)" "Brightness |  | 50"
check "a computer that did it itself" "$(said itself)" "Brightness |  | 30"
check "the screen is dimmed" "$(cat $there/backlight/screen/brightness)" 30
check "volume without speakers" "$(said volume)" "No speakers |  | "
check "mute without speakers" "$(said mute)" "No speakers |  | "
check "no microphone" "$(said mic)" "No microphone |  | "
check "media with nothing playing" "$(said nothing)" "Nothing to play |  | "
check "pause" "$(said pause)" "First song | Lychee | "
check "next" "$(said next)" "Second song | Lychee | "
check "previous" "$(said previous)" "First song | Lychee | "
check "flight mode" "$(said flight)" "Flight mode on |  | "
check "the picture goes away" "$(said gone)" ""
rc=$out/rc.xml
check "the touchpad keeps the old scrolling" "$(grep -c '<naturalScroll>yes</naturalScroll>' $rc)" 2
check "and the old speed" "$(grep -c '<pointerSpeed>0.50</pointerSpeed>' $rc)" 2
check "a profile for the touchpad" "$(grep -c '<device category="touchpad">' $rc)" 1
grep -iE "MediaKeys|Mpris|\.qml:[0-9]+" $out/shell.log | grep -iE "error|warn" | head -5
grep -iE "libinput|clickMethod|sendEvents|invalid" $out/labwc.log | grep -iE "error|invalid" | head -5
[ $bad = 0 ] || { head -20 $out/player.log; cat $out/result.txt; }
exit $bad
REMOTE
rsync -a -e "ssh ${SSH_OPTS[*]}" --include='keys-*.png' --exclude='*' "$PI:$there/out/" "$REPO_DIR/shots/"
ls "$REPO_DIR"/shots/keys-*.png
exit $code

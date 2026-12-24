#!/usr/bin/env bash
# Tests on the Pi that the shell shows only what the computer has: the Dock and the quick
# panel on the Pi itself and on pretend computers (apps/common/hardware.py). Off-screen, with
# its own copy of the code, headless labwc, D-Bus session, HOME and runtime folder.
# Pictures go to shots/hardware-*.png. About half a minute.
#
#   tools/hardware-shell-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-hardware.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
pi "mkdir -p $there/code $there/out"
for dir in shell session branding themes apps; do
    rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/code/$dir/"
done
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/battery/" "$PI:$there/code/battery/"
# The laptop has no lychee-pi: a copy without its files (packaging/pi.files)
gone="$(grep -v '^#' "$REPO_DIR/packaging/pi.files" | sed "s|^|$there/pc/|" | tr '\n' ' ')"
pi "cp -r $there/code $there/pc && rm -r $gone"
code=0
pi "bash -s" "$there" <<'REMOTE' || code=$?
export there=$1 code=$1/code out=$1/out LYCHEE_DIR=$1/code LYCHEE_TEST=1 LANG=en_GB.UTF-8 LANGUAGE=en
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_CONFIG_HOME XDG_DATA_HOME
one() (          # one <computer>: "real" is the Pi itself
    export part=$1 HOME=$there/home-$1 XDG_RUNTIME_DIR=$there/run-$1
    [ $1 = real ] || export LYCHEE_COMPUTER=$1
    [ $1 != laptop ] || export code=$there/pc LYCHEE_DIR=$there/pc
    export LYCHEE_BACKLIGHT_DIR=$there/none      # never dim the real screen of a laptop
    # A pretend battery: shown on the laptop only, whatever the test computer has
    # Pretend battery and power profiles, but not for "real", which tells its own
    [ $1 = real ] || export LYCHEE_BATTERY="64 discharging 7800" PATH=$there/code/battery:$PATH
    if [ $1 = pi4 ]; then      # with a pretend screen that can be dimmed
        export LYCHEE_BACKLIGHT_DIR=$there/backlight
        mkdir -p $there/backlight/screen; echo 100 > $there/backlight/screen/max_brightness; echo 90 > $there/backlight/screen/brightness
    fi
    mkdir -p $HOME/.config/lychee $HOME/.local/share/applications; mkdir -m 700 $XDG_RUNTIME_DIR
    for f in $code/apps/*/lychee-*.desktop; do sed "s|@DIR@|$(dirname $f)|g" $f > $HOME/.local/share/applications/$(basename $f); done
    timeout -k 5 60 dbus-run-session -- bash -c '
      WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $code/session/labwc >/dev/null 2>&1 & labwc=$!
      for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
      export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
      wlr-randr --output HEADLESS-1 --custom-mode 1600x900
      sleep 12
      ipc() { timeout 5 qs -p $code/shell ipc call "$@"; }
      echo "dock $(ipc dock list)" > $out/$part.txt
      echo "health $(ipc health status)" >> $out/$part.txt
      echo "battery $(ipc battery status)" >> $out/$part.txt
      echo "bad power $(ipc health simulate 0x50005)" >> $out/$part.txt; ipc health real
      ipc quickpanel open; sleep 4; ipc bar brightness 40; sleep 1; grim $out/hardware-$part.png
      if [ $part = laptop ]; then
          ipc quickpanel close
          echo "low $(ipc battery simulate "8 discharging 1200")" >> $out/$part.txt; sleep 3; grim $out/hardware-battery-low.png
          cp $HOME/.config/lychee/notification-apps.json $out/$part.apps 2>/dev/null
          echo "full $(ipc battery simulate "100 full")" >> $out/$part.txt
          echo "picked $(ipc battery profile power-saver; sleep 1; ipc battery status)" >> $out/$part.txt
      fi
      cp $HOME/.cache/lychee/shell.log $out/$part.log
      for p in $(pgrep -f "qs -p $code/shell|swayidle"); do
          grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && kill $p
      done
      kill $labwc' >/dev/null 2>&1 </dev/null
)
# Pretend power profiles (tools/battery/powerprofilesctl)
for part in real pi4 laptop pc; do one $part & done; wait
bad=0
check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
has() { grep -q "^dock.* $2\( \|$\)" $out/$1.txt && echo yes || echo no; }
pi="$(python3 -I -B $code/apps/common/hardware.py has pi && echo yes || echo no)"
if [ $pi = yes ]; then
check "Pi Lab is in the Dock of this Pi" "$(has real lychee-pilab)" yes
check "Pi health is on this Pi" "$(grep -c '^health.* [1-9][0-9.]* W | [1-9]' $out/real.txt)" 1
check "and warns about the power" "$(grep '^bad power' $out/real.txt)" "bad power Too little power"
else
check "Pi Lab is not in the Dock of this computer" "$(has real lychee-pilab)" no
check "and no warnings of Pi health" "$(grep '^bad power' $out/real.txt)" "bad power All good"
fi
check "and of another Pi" "$(has pi4 lychee-pilab)" yes
check "not of a laptop" "$(has laptop lychee-pilab)" no
check "which has the other apps" "$(has laptop lychee-market)" yes
check "not on a laptop without lychee-pi" "$(grep '^bad power' $out/laptop.txt)" "bad power All good"
check "no fan speed on a Pi without a fan" "$(grep -c 'fan -1' $out/pi4.txt)" 1
check "no power meter on a laptop" "$(grep -c -- '-1.00 W' $out/laptop.txt)" 1
check "a laptop shows its battery and profiles" "$(grep '^battery' $out/laptop.txt)" \
    "battery 64% discharging | 2 h 10 min left | power-saver balanced performance | balanced"
check "a PC without a battery shows nothing" "$(grep '^battery' $out/pc.txt)" "battery no battery"
check "and a Pi without one neither" "$(grep '^battery' $out/pi4.txt)" "battery no battery"
check "an almost empty battery is told" "$(grep -c '"Battery"' $out/laptop.apps)" 1
check "a full one says so" "$(grep -c '^full 100% full | Fully charged' $out/laptop.txt)" 1
check "a power profile can be chosen" "$(grep -c '^picked .*| power-saver$' $out/laptop.txt)" 1
check "a screen that can be dimmed gets its slider" "$(cat $there/backlight/screen/brightness)" 40
grep -h -E '^(health|battery)' $out/real.txt
cat $out/*.log | grep -E "Computer|SystemInfo|Health|Apps|QuickPanel|hardware" | grep -iE "error|warn|qml:[0-9]+" | grep -v "File does not exist" | sort | uniq -c | head
exit $bad
REMOTE
rsync -a -e "ssh ${SSH_OPTS[*]}" --include='hardware-*.png' --exclude='*' "$PI:$there/out/" "$REPO_DIR/shots/"
ls "$REPO_DIR"/shots/hardware-*.png
exit $code

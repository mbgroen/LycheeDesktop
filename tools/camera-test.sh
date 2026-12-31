#!/usr/bin/env bash
# Uses Camera Studio off-screen with a pretend camera, mouse and keyboard: photos, videos, timelapses,
# a full disk, closing halfway, a camera taken out. All at the same time, under a minute. Pictures go to
# shots/camera-*.png. Where Qt's camera parts are not installed they are unpacked for the test.
#
#   tools/camera-test.sh                all parts (ON=docker: in the container on this Mac)
#   tools/camera-test.sh photo de       only these: photo video timelapse full close keys none busy sound (only on the Pi) flat flat-none (a camera module) dark largest small, or a language
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-camera.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps" "$REPO_DIR/shell" "$REPO_DIR/themes" "$REPO_DIR/session" "$TOOLS_DIR/camera" "$PI:$there/"
rm -f "$REPO_DIR"/shots/camera-*.png
code=0
pi "bash -s" "$there" "$@" <<'REMOTE' || code=$?
export there=$1 LYCHEE_TEST=1 LANG=en_GB.UTF-8; shift
[ $# -gt 0 ] || set -- photo video timelapse full close keys none busy sound flat flat-none dark largest small nl de fi
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
mkdir $there/out
. $there/camera/env.sh
one() (
    export part=$1 HOME=$there/home-$1 XDG_RUNTIME_DIR=$there/run-$1 LANGUAGE=en
    mkdir -p $HOME/.config/lychee; mkdir -m 700 $XDG_RUNTIME_DIR
    case $part in
        dark) echo '{"mode": "dark", "accent": "#D9506A", "dark": "#F4A6B7", "soft": "#46242F", "deep": "#B8304F"}' > $HOME/.config/lychee/colors ;;
        largest) echo 1.5 > $HOME/.config/lychee/text-size ;;
        sound)
            command -v pipewire >/dev/null || { echo "     sound: skipped, there is no PipeWire here"; exit; }
            mkdir -p $HOME/.config/pipewire/pipewire.conf.d      # a PipeWire of its own, so nothing is heard or recorded
            { echo "context.objects = ["; for n in "microphone Audio/Source/Virtual" "speaker Audio/Sink"; do set -- $n
              echo "{ factory = adapter args = { factory.name = support.null-audio-sink node.name = $1 node.description = \"Pretend $1\" media.class = $2 audio.position = [ FL FR ] } }"
              done; echo "]"; } > $HOME/.config/pipewire/pipewire.conf.d/pretend.conf ;;
        ??|pt_BR) LANGUAGE=$part ;;
    esac
    timeout -k 5 70 dbus-run-session -- bash -c '
      WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 & labwc=$!
      for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
      export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
      wlr-randr --output HEADLESS-1 --custom-mode 1100x760 >/dev/null 2>&1
      if [ $part = sound ]; then pipewire >/dev/null 2>&1 & a=$!; sleep 1; wireplumber >/dev/null 2>&1 & b=$!; pipewire-pulse >/dev/null 2>&1 & d=$!; sleep 3; fi
      python3 -B $there/camera/check.py $there $there/out $part 2>$there/$part.log; code=$?
      kill $labwc $a $b $d; exit $code' >$there/$part.txt 2>/dev/null </dev/null || echo "FAIL $part ended with an error" >>$there/$part.txt
)
# Four at a time: encoding video is work, and the times are checked
for part in "$@"; do while [ $(jobs -rp | wc -l) -ge 4 ]; do sleep 0.2; done; one $part & done; wait
cat $there/*.txt | grep -v ^SpiRegistry
cat $there/*.log | grep -E "Traceback|Error|File|\.qml:[0-9]+" | grep -v portal | sort | uniq -c | head -20
! grep -q FAIL $there/*.txt
REMOTE
rsync -a -e "ssh ${SSH_OPTS[*]}" "$PI:$there/out/" "$REPO_DIR/shots/"
exit $code

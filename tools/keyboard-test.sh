#!/usr/bin/env bash
# Music, Pi Lab and the calendar with the keyboard only, off-screen on the Pi (it borrows wtype from the
# container of tools/docker.sh, for the calendar). Half a minute.
#
#   tools/keyboard-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
there="$(pi 'mktemp -d /tmp/lychee-keyboard.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
pi "mkdir -p $there/code $there/bin"
for dir in shell session branding themes apps; do rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/code/$dir/" & done; wait
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/keyboard/check.py" "$PI:$there/"
if ! pi 'command -v wtype >/dev/null'; then
    docker exec "lychee-test${DOCKER_PORT:+-$DOCKER_PORT}" cat /usr/bin/wtype | pi "cat > $there/bin/wtype; chmod +x $there/bin/wtype"
fi
pi "bash -s" "$there" <<'REMOTE'
export there=$1 code=$1/code LYCHEE_DIR=$1/code LYCHEE_TEST=1 LANG=en_GB.UTF-8 LANGUAGE=en USER=pi LYCHEE_COMPUTER=pi5
export HOME=$there/home XDG_RUNTIME_DIR=$there/run PATH=$there/bin:$PATH
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_CONFIG_HOME XDG_DATA_HOME
mkdir -p $HOME/.config/lychee; mkdir -m 700 $XDG_RUNTIME_DIR
printf '{"favourites": [%s, %s, %s]}' '{"uuid":"1","name":"Alpha","url":"http://127.0.0.1:8799/a"}' \
    '{"uuid":"2","name":"Bravo","url":"http://127.0.0.1:8799/b"}' '{"uuid":"3","name":"Charlie","url":"http://127.0.0.1:8799/c"}' > $HOME/.config/lychee/music.json
echo '{"screenReader": true}' > $HOME/.config/lychee/accessibility.json
python3 - <<'SONGS'
import os, wave
folder = os.environ["HOME"] + "/Music/Test album"; os.makedirs(folder)
for n in (1, 2, 3):
    with wave.open(f"{folder}/{n:02d} Song {n}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(8000); w.writeframes(bytes(16000))
SONGS
printf '#!/bin/sh\necho "$@" >> $HOME/spoken\n' > $there/bin/spd-say; printf '#!/bin/sh\nexec sleep 100\n' > $there/bin/orca; chmod +x $there/bin/*
sed -i '/^def discover(wait=3.0):/a\    return []' $code/apps/music/dlna.py
timeout -k 5 150 dbus-run-session -- bash -c '
  WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $code/session/labwc >/dev/null 2>&1 & labwc=$!
  for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
  export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
  wlr-randr --output HEADLESS-1 --custom-mode 1600x900
  python3 -c "import socket,time; s=socket.socket(); s.setsockopt(1,2,1); s.bind((\"127.0.0.1\",8799)); s.listen(8); time.sleep(60)" & radio=$!   # a station that never answers
  for app in music pilab; do timeout 60 python3 -B $there/check.py $code $app 2>>$there/errors.log || echo "FAIL $app: did not finish"; done
  qs -p $code/shell >$there/shell.log 2>&1 & qs=$!
  sleep 7; qs -p $code/shell ipc call calendar toggle; sleep 2; wtype -k Shift_L; sleep 1; : > $HOME/spoken
  today() { LC_ALL=en_GB.UTF-8 date -d "$1" "+%-d %B %Y"; }
  said() { sleep 2.5; if tail -1 $HOME/spoken | grep -q "$2"; then echo "ok   calendar: $1"; else echo "FAIL calendar: $1: said \"$(tail -1 $HOME/spoken)\", not $2"; fi; }
  wtype -k Right; said "Right goes to tomorrow" "$(today tomorrow)"
  wtype -k Down; said "Down goes a week on" "$(today "8 days")"
  wtype -k Home; said "Home goes to today" "$(today today)"
  wtype -k Next; said "Page Down goes a month on" "$(today "1 month")"
  wtype -k Tab; wtype -k Tab; sleep 1; tail -1 $HOME/spoken | sed "s/^/     after two Tabs: /"
  wtype -k Escape; sleep 1
  kill $qs $radio $labwc' < /dev/null 2>/dev/null
grep -E "Traceback|Error|\.qml:[0-9]+" $there/errors.log $there/shell.log 2>/dev/null | grep -vE "portal|pipewire|ENETUNREACH" | sed "s|$there/||" | sort | uniq -c | head -15 || true
REMOTE
mkdir -p "$REPO_DIR/shots"
for p in library album; do scp -q "${SSH_OPTS[@]}" "$PI:$there/code/$p.png" "$REPO_DIR/shots/music-$p.png" 2>/dev/null || true; done

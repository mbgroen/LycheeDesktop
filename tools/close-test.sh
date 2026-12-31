#!/usr/bin/env bash
# Tests on the Pi that our apps really end when you close their window, also while they
# are still loading pictures from the internet. Off-screen, with its own copy of the
# code, D-Bus session, HOME and runtime folder.
#
#   tools/close-test.sh                 our apps, closed at several moments
#   tools/close-test.sh music 2 4 8     one app, closed after these seconds
#   tools/close-test.sh load            how busy Music is, idle and playing (a minute, no sound)
set -euo pipefail
. "$(dirname "$0")/lib.sh"
there="$(pi 'mktemp -d /tmp/lychee-close.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps" "$REPO_DIR/shell" "$REPO_DIR/themes" "$REPO_DIR/branding" "$TOOLS_DIR"/close/*.py "$PI:$there/"
pi "bash -s" "$there" "$@" <<'REMOTE' | { bad=0; while IFS= read -r line; do echo "$line"; case "$line" in FAIL*) bad=1 ;; esac; done; exit $bad; }
there=$1; shift
one() (          # one <app> <seconds>: a HOME and a D-Bus of its own
    export HOME=$(mktemp -d $there/home.XXXX) XDG_RUNTIME_DIR=$(mktemp -d $there/run.XXXX) QT_QPA_PLATFORM=offscreen LYCHEE_TEST=1
    unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
    chmod 700 $XDG_RUNTIME_DIR
    dbus-run-session -- bash -c '
        python3 -B $0/close.py $0 $1 $2 >$HOME/log 2>&1 & p=$!
        for i in $(seq 160); do grep -q ^closing $HOME/log && break; kill -0 $p 2>/dev/null || break; sleep 0.25; done
        grep -q ^closing $HOME/log || { echo "FAIL $1, $2 s: did not start"; tail -3 $HOME/log; exit; }
        for i in $(seq 20); do kill -0 $p 2>/dev/null || break; sleep 0.25; done
        if kill -0 $p 2>/dev/null; then
            a=$(awk "{print \$14+\$15}" /proc/$p/stat); sleep 1; b=$(awk "{print \$14+\$15}" /proc/$p/stat)
            echo "FAIL $1, closed after $2 s: still running 5 s later, using $((b-a))% of a core"; kill -9 $p
        else wait $p; echo "ok   $1, closed after $2 s: ended with $?"; fi' $there $1 $2 2>/dev/null
)
busy() (         # busy idle|play
    export HOME=$(mktemp -d $there/home.XXXX) XDG_RUNTIME_DIR=$(mktemp -d $there/run.XXXX) QT_QPA_PLATFORM=offscreen LYCHEE_TEST=1
    unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
    python3 -c "import wave; w = wave.open('$HOME/song.wav', 'w'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100); w.writeframes(bytes(44100 * 4 * 120))"
    timeout 90 dbus-run-session -- python3 -B $there/load.py $there $1 60 2>/dev/null | grep "^music" || echo "FAIL music, $1: did not finish"
)
if [ "${1:-}" = load ]; then busy idle & busy play & wait; exit; fi
if [ $# -gt 0 ]; then app=$1; shift; list=$(printf "$app:%s " "$@")
else list="music:1 music:2 music:3 music:4 music:6 music:9 market:1 market:3 market:6 market:10 settings:3 backup:3 drives:3 camera:3 photos:3 pilab:3 assistant:3 greeter:3 setup:3"; fi
n=0
for x in $list; do one ${x%:*} ${x#*:} & n=$((n+1)); [ $((n % 3)) = 0 ] && wait; done; wait
REMOTE

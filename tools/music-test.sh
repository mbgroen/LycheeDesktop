#!/usr/bin/env bash
# Tests the playing of Music on the Pi with a PipeWire of its own and a pretend speaker, so
# nothing is heard: playing, pausing, moving to another speaker, a playing part that hangs,
# a station that goes silent and a speaker that goes away. All parts at once, about a minute.
# "again": a station on an AirPlay speaker, stopped and played again after a while; the speaker is
# a pretend one (music/receiver.py) that only this test can reach. "volume": the volume of such a speaker
# that never played, in Music and in the bar.
#
#   tools/music-test.sh [play|hang|still|never|gone|missing|close|airplay|again|volume …]
set -euo pipefail
. "$(dirname "$0")/lib.sh"
there="$(pi 'mktemp -d /tmp/lychee-music.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps" "$REPO_DIR/shell" "$REPO_DIR/themes" "$REPO_DIR/session" "$TOOLS_DIR/music" "$PI:$there/"
pi "cp $there/music/volume.qml $there/shell/"
pi "bash -s" "$there" "$@" <<'REMOTE'
there=$1; shift
one() (
    export HOME=$(mktemp -d $there/home.XXXX) XDG_RUNTIME_DIR=$(mktemp -d $there/run.XXXX) QT_QPA_PLATFORM=offscreen LYCHEE_TEST=1
    unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
    mkdir -p $HOME/.config/pipewire/pipewire.conf.d
    for n in nul other; do echo "{ factory = adapter args = { factory.name = support.null-audio-sink node.name = $n media.class = Audio/Sink audio.position = [ FL FR ] } }"; done \
        | { echo "context.objects = ["; cat; echo "]"; } > $HOME/.config/pipewire/pipewire.conf.d/speakers.conf
    timeout 100 dbus-run-session -- bash -c '
        pipewire >/dev/null 2>&1 & a=$!; sleep 1; wireplumber >/dev/null 2>&1 & b=$!; pipewire-pulse >/dev/null 2>&1 & d=$!; sleep 3
        if [ $1 = airplay ]; then      # the helper of the AirPlay speakers ends with the shell
            sh -c "python3 $0/session/lychee-airplay & echo \$! >$HOME/helper; wait" 2>/dev/null & s=$!; sleep 3
            h=$(cat $HOME/helper); kill -0 $h && kill -9 $s; sleep 2
            if kill -0 $h 2>/dev/null || pgrep -f "pipewire -c $XDG_RUNTIME_DIR" >/dev/null; then echo "FAIL airplay: the helper stays behind"; else echo "ok   airplay: the helper ends with the shell"; fi
            kill $a $b $d; exit
        fi
        if [ $1 = again ] || [ $1 = volume ]; then        # the helper, with one pretend speaker in place of those on the network
            cp $0/session/lychee-airplay $0/session/lychee_airplay_titles.py $HOME; port=$((20000 + $$ % 20000))
            sed "s/{ name = libpipewire-module-raop-discover }/{ name = libpipewire-module-raop-sink args = { raop.ip = 127.0.0.1 raop.port = $port raop.transport = udp raop.encryption.type = auth_setup raop.audio.codec = PCM stream.props = { node.name = raop_sink.test.127.0.0.1.$port } } }/" $0/session/pipewire-airplay.conf >$HOME/pipewire-airplay.conf
            python3 -B $0/music/receiver.py $port $HOME/speaker & r=$!; sleep 0.5
            python3 $HOME/lychee-airplay 2>$HOME/helper & s=$!; export SPEAKER=raop_sink.test.127.0.0.1.$port
            # Playing starts when the speaker is there: the helper first looks for speakers that show titles (3 seconds)
            for i in $(seq 75); do pactl list short sinks 2>/dev/null | grep -qF $SPEAKER && break; sleep 0.2; done
        fi
        if [ $1 = volume ]; then
            timeout 60 python3 -B $0/music/volume.py $0 >$HOME/out 2>$HOME/err || echo "FAIL volume: $(tail -3 $HOME/err)"; cat $HOME/out; kill $s $r $a $b $d; exit
        fi
        python3 -B $0/music/check.py $0 $1 >$HOME/out 2>$HOME/err; code=$?
        grep -E "^(ok|FAIL)" $HOME/out
        if [ $1 = close ]; then
            e=$(sed -n "s/^engine //p" $HOME/out); sleep 0.5
            if [ -n "$e" ] && ! kill -0 $e 2>/dev/null; then echo "ok   close: a hanging engine does not stay behind"; else echo "FAIL close: the engine stays behind"; kill -9 $e; fi
        elif [ $code != 0 ]; then echo "FAIL $1: ended with $code"; tail -5 $HOME/err; fi
        if [ $1 = again ]; then echo "     again: $(grep -c "trying again" $HOME/helper) time(s) the helper had to help"; kill $s $r; sleep 0.5; fi
        kill $a $b $d' $there $1 2>/dev/null
)
[ $# -gt 0 ] || set -- play hang still never gone missing close airplay again volume
for part; do one $part & done; wait
REMOTE

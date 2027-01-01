#!/usr/bin/env bash
# Tests the titles on an AirPlay 1 receiver (session/lychee_airplay_titles.py): do title and artist
# arrive, and does the sound stay whole? In Docker on this Mac: per part one container is the Pi
# (PipeWire 1.4.2, as in Raspberry Pi OS, and the real helper), another the receiver (shairport-sync).
# No real receiver hears anything. Many parts at the same time, two minutes and a half.
#
#   tools/airplay-titles-test.sh                 all the parts below
#   tools/airplay-titles-test.sh long 3600       for an hour (and "direct-long 3600")
#
# "direct…": a receiver that takes no titles, so PipeWire plays to it itself, to compare. "auth": a strict
# receiver that wants auth-setup, as a Yamaha does; it checks and counts, and plays nothing. "late": it
# turns up after the helper started. "slow": a station that buffers first. "race": the
# speaker is ready at a moment without sound, and PipeWire forgets to tell it to start. "busy": the Pi has two
# processors and four programs that want them. "volume": the volume of a speaker that never got one, and the
# knob on the speaker itself; "stubborn": a speaker that always says it is at full strength; "yamaha": tells it only over its own control on the network (MusicCast).
# "switch": Music plays, and another of two speakers is chosen, also on a busy Pi; "switch-late": the second one turned up
# while Music played. Logs stay in shots/airplay/<part>/ (not committed).
set -euo pipefail
all="switch switch-late yamaha volume stubborn direct-volume direct titles auth direct-auth password late slow direct-slow race direct-race busy direct-busy speaker-gone direct-speaker-gone"
repo="$(cd "$(dirname "$0")/.." && pwd)"
docker info >/dev/null 2>&1 || { echo "Start Docker first." >&2; exit 1; }
docker build -q -t lychee-airplay-test "$repo/tools/airplay" >/dev/null
if [ $# -eq 0 ]; then       # in three groups: more at once makes Docker stand still, and that is heard as a gap
    logs="$(mktemp -d)"; trap 'rm -rf "$logs"' EXIT; failed=0
    for group in "direct titles auth password busy direct-busy" "switch switch-late yamaha volume stubborn direct-volume direct-auth late" "slow direct-slow race direct-race speaker-gone direct-speaker-gone"; do
        for part in $group; do "$0" "$part" > "$logs/$part" 2>&1 & echo $! > "$logs/$part.pid"; done
        for part in $group; do
            wait "$(cat "$logs/$part.pid")" || failed=1
            echo "== $part"; cat "$logs/$part"
        done
    done
    exit "$failed"
fi
part="$1"; [[ " long direct-long $all " = *" $part "* ]] || { echo "Choose from: long direct-long $all" >&2; exit 2; }
name="lychee-airplay-$part-$$"; out="$repo/shots/airplay/$part"
rm -rf "$out"; mkdir -p "$out"; touch "$out/speaker.jsonl"
clean() { docker rm -f "$name-speaker2" >/dev/null 2>&1 || true; [ -z "${watch:-}" ] || { kill "$watch"; wait "$watch"; } 2>/dev/null || true; docker rm -f "$name-pc" "$name-speaker" >/dev/null 2>&1 || true; docker network rm "$name" >/dev/null 2>&1 || true; }
trap clean EXIT
nr=0; for p in long direct-long $all; do nr=$((nr + 1)); [ "$p" != "$part" ] || break; done
net="172.31.$((100 + nr))"; ip="$net.10"      # its own, so the receiver keeps its address after a restart
docker network create --subnet "$net.0/24" "$name" >/dev/null
password=(); [ "$part" != password ] || password=("geheim 1")
docker run -d --init --name "$name-speaker" --hostname speaker --network "$name" --ip "$ip" -v "$repo:/src:ro" -v "$out:/out" \
    lychee-airplay-test python3 -B /src/tools/airplay/speaker.py "$part" ${password[@]+"${password[@]}"} >/dev/null
if [ "$part" = switch ] || [ "$part" = switch-late ]; then
    mkdir -p "$out/second"; touch "$out/second/speaker.jsonl"
    docker run -d --init --name "$name-speaker2" --hostname speaker2 --network "$name" --ip "$net.11" -v "$repo:/src:ro" -v "$out/second:/out" \
        lychee-airplay-test python3 -B /src/tools/airplay/speaker.py "$part" >/dev/null
fi
if [[ "$part" = *speaker-gone ]]; then        # pulls the plug, and puts it back, when the computer asks
    ( while sleep 0.3; do
        [ ! -e "$out/kill" ] || { docker kill "$name-speaker" >/dev/null; rm "$out/kill"; }
        [ ! -e "$out/start" ] || { docker start "$name-speaker" >/dev/null; rm "$out/start"; }
      done ) & watch=$!
fi
limits=(--cap-add SYS_NICE --ulimit rtprio=95)      # PipeWire gets its real-time priority, as on a real computer
case "$part" in busy) limits+=(--cpuset-cpus 0,1) ;; direct-busy) limits+=(--cpuset-cpus 2,3) ;; esac
docker run --init --name "$name-pc" --hostname pc --network "$name" "${limits[@]}" -e "SPEAKER=$ip" \
    -v "$repo:/src:ro" -v "$out:/out" lychee-airplay-test python3 -B /src/tools/airplay/check.py "$@"

#!/usr/bin/env bash
# The trial of backlog item 54: does the sound to an AirPlay 1 receiver stay whole with a relay
# (tools/airplay/relay.py) in between that adds the title and artist? In Docker on this Mac: per part
# one container is the computer (PipeWire 1.4.2, as in Raspberry Pi OS), another the receiver
# (shairport-sync). No real receiver hears anything. All parts at the same time, a minute.
#
#   tools/airplay-titles-test.sh                 all the parts below
#   tools/airplay-titles-test.sh long 3600       the relay for an hour (and "direct-long 3600" without)
#
# "auth" is a strict receiver that wants auth-setup, as a Yamaha does; it checks and counts, and plays
# nothing. "direct…" is without the relay, to compare. "busy": the computer has two processors and four
# programs that want them. Logs stay in shots/airplay/<part>/ (not committed).
#
# "rehearse" runs tools/airplay/move.py, the trial on a real receiver, on the pretend one ("rehearse-broken": ended halfway).
set -euo pipefail
all="direct titles auth direct-auth password busy direct-busy relay-gone speaker-gone direct-speaker-gone"
repo="$(cd "$(dirname "$0")/.." && pwd)"
docker info >/dev/null 2>&1 || { echo "Start Docker first." >&2; exit 1; }
docker build -q -t lychee-airplay-test "$repo/tools/airplay" >/dev/null
if [ $# -eq 0 ]; then
    logs="$(mktemp -d)"; trap 'rm -rf "$logs"' EXIT; failed=0
    for part in $all; do "$0" "$part" > "$logs/$part" 2>&1 & echo $! > "$logs/$part.pid"; done
    for part in $all; do
        wait "$(cat "$logs/$part.pid")" || failed=1
        echo "== $part"; cat "$logs/$part"
    done
    exit "$failed"
fi
part="$1"; [[ " long direct-long rehearse rehearse-broken $all " = *" $part "* ]] || { echo "Choose from: long direct-long rehearse rehearse-broken $all" >&2; exit 2; }
name="lychee-airplay-$part-$$"; out="$repo/shots/airplay/$part"
rm -rf "$out"; mkdir -p "$out"; touch "$out/speaker.jsonl"
clean() { [ -z "${watch:-}" ] || { kill "$watch"; wait "$watch"; } 2>/dev/null || true; docker rm -f "$name-pc" "$name-speaker" >/dev/null 2>&1 || true; docker network rm "$name" >/dev/null 2>&1 || true; }
trap clean EXIT
nr=0; for p in long direct-long rehearse rehearse-broken $all; do nr=$((nr + 1)); [ "$p" != "$part" ] || break; done
net="172.31.$((100 + nr))"; ip="$net.10"      # its own, so the receiver keeps its address after a restart
docker network create --subnet "$net.0/24" "$name" >/dev/null
speaker=Speaker; [[ "$part" != *auth ]] || speaker=Strict
password=(); [ "$part" != password ] || password=("geheim 1")
docker run -d --init --name "$name-speaker" --hostname speaker --network "$name" --ip "$ip" -v "$repo:/src:ro" -v "$out:/out" \
    lychee-airplay-test python3 -B /src/tools/airplay/speaker.py "$speaker" ${password[@]+"${password[@]}"} >/dev/null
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

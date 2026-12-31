#!/usr/bin/env bash
# Tests ejecting, naming, formatting, checking, repairing, encrypting, writing images and partitions (apps/common/udisks.py) with the real UDisks, on a
# file of 300 MB that acts as a drive: no real drive is touched.
#
#   tools/drives-test.sh         in a container of its own on this Mac (Docker must run; no password)
#   tools/drives-test.sh check   only that part (test: ejecting, naming, formatting; check: checking, repairing; crypt: encrypted drives; image: images; parts: partitions)
#   tools/drives-test.sh real    on the test Pi. Making such a drive needs root, so
#                                sudo asks for your password there: run it in a Terminal tab
#   tools/drives-test.sh disk <model> <GB>
#                                ERASES that USB disk on the test Pi and formats and renames it with
#                                every kind; only when it is empty (sudo: Terminal tab)
set -euo pipefail
. "$(dirname "$0")/lib.sh"

what=test.py args=
if [ "${1:-}" = disk ]; then
    [[ "${2:-}" =~ ^[A-Za-z0-9._-]+$ && "${3:-}" =~ ^[0-9]+$ ]] || { echo "Which model, and how many GB?" >&2; exit 2; }
    what=disk.py args="$2 $3"
elif [ "${1:-}" != real ]; then
    docker build -q -t lychee-drives "$TOOLS_DIR/drives" >/dev/null
    [ $# -gt 0 ] || set -- test check crypt image parts
    out="$(mktemp -d)"; trap 'rm -rf "$out"' EXIT
    jobs=() code=0
    for part in "$@"; do             # each in a container of its own, at the same time
        docker run --rm --privileged -v /dev:/dev -v "$REPO_DIR/apps/common:/common:ro" -v "$TOOLS_DIR/drives:/test:ro" lychee-drives sh -c '
        mkdir -p /run/dbus && dbus-daemon --system --fork
        /lib/systemd/systemd-udevd --daemon 2>/dev/null
        /usr/libexec/udisks2/udisksd >/tmp/udisks.log 2>&1 &
        timeout 90 python3 -B "/test/$1.py" /common' sh "$part" >"$out/$part" 2>&1 </dev/null &
        jobs+=($!)
    done
    for job in "${jobs[@]}"; do wait "$job" || code=1; done
    for part in "$@"; do echo "== $part"; cat "$out/$part"; done
    exit $code
fi
there="$(pi 'mktemp -d /tmp/lychee-drives.XXXXXX')"
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/drives/$what" "$REPO_DIR/apps/common/udisks.py" "$PI:$there/"
ssh -t "${SSH_OPTS[@]}" "$PI" "sudo python3 -B $there/$what $there $args; code=\$?; rm -rf $there; exit \$code"

#!/usr/bin/env bash
# Tests ejecting, naming and formatting (apps/common/udisks.py) with the real UDisks, on a
# file of 300 MB that acts as a drive: no real drive is touched.
#
#   tools/drives-test.sh         in a container of its own on this Mac (Docker must run; no password)
#   tools/drives-test.sh real    on the test Pi (ON=pc: the PC). Making such a drive needs root, so
#                                sudo asks for your password there: run it in a Terminal tab
set -euo pipefail
. "$(dirname "$0")/lib.sh"

if [ "${1:-}" != real ]; then
    docker build -q -t lychee-drives "$TOOLS_DIR/drives" >/dev/null
    exec docker run --rm -i --privileged -v /dev:/dev -v "$REPO_DIR/apps/common:/common:ro" -v "$TOOLS_DIR/drives:/test:ro" lychee-drives sh -c '
        mkdir -p /run/dbus && dbus-daemon --system --fork
        /lib/systemd/systemd-udevd --daemon 2>/dev/null
        /usr/libexec/udisks2/udisksd >/tmp/udisks.log 2>&1 &
        timeout 90 python3 -B /test/test.py /common'
fi
there="$(pi 'mktemp -d /tmp/lychee-drives.XXXXXX')"
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/drives/test.py" "$REPO_DIR/apps/common/udisks.py" "$PI:$there/"
ssh -t "${SSH_OPTS[@]}" "$PI" "sudo python3 -B $there/test.py $there; code=\$?; rm -rf $there; exit \$code"

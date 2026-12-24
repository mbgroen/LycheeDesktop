#!/usr/bin/env bash
# A computer in Docker on this Mac for the off-screen tests, for when the test Pi and the
# test PC are in use:
#
#   tools/docker.sh start        builds it (the first time a few minutes) and starts it
#   ON=docker tools/power-test.sh   (or sleep-test.sh, blank-test.sh, settings-shot.sh…)
#   tools/docker.sh stop         removes it
#
# It has Debian 13 with the programs of the tests, but no systemd, no sudo and no
# graphics chip. It listens only on this Mac. (seccomp: help-test.sh uses unshare.) What works here still needs a real computer.
set -euo pipefail
ON=docker
. "$(dirname "$0")/lib.sh"
case "${1:-}" in
    start)
        docker build -q -t lychee-test "$TOOLS_DIR/docker" >/dev/null
        docker rm -f lychee-test >/dev/null 2>&1 || true
        docker run -d --name lychee-test --init --security-opt seccomp=unconfined -p 127.0.0.1:2222:22 lychee-test >/dev/null
        docker exec -i -u michiel lychee-test sh -c 'mkdir -pm 700 ~/.ssh && cat > ~/.ssh/authorized_keys' < "$PI_KEY.pub"
        pi true && echo "ready: ON=docker tools/<test>" ;;
    stop) docker rm -f lychee-test >/dev/null && echo "removed" ;;
    *) sed -n '2,12s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac

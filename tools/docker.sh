#!/usr/bin/env bash
# A computer in Docker on this Mac for the off-screen tests, for when the test Pi is
# in use:
#
#   tools/docker.sh start        builds it (the first time a few minutes) and starts it
#   ON=docker tools/power-test.sh   (or blank-test.sh, settings-shot.sh…)
#   tools/docker.sh stop         removes it
#
# DOCKER_PORT=2223 before both gives one of your own, when another session uses the first.
#
# It has Debian 13 with the programs of the tests, but no systemd, no sudo and no
# graphics chip. It listens only on this Mac. (seccomp: help-test.sh uses unshare; shm: the pictures of the pretend screens; /tmp in memory, as on the Pi.) What works here still needs a real computer.
set -euo pipefail
ON=docker
. "$(dirname "$0")/lib.sh"
name="lychee-test${DOCKER_PORT:+-$DOCKER_PORT}"
case "${1:-}" in
    start)
        docker build -q -t lychee-test "$TOOLS_DIR/docker" >/dev/null
        docker rm -f "$name" >/dev/null 2>&1 || true
        docker run -d --name "$name" --init --shm-size=1g --tmpfs /tmp:exec,mode=1777 --security-opt seccomp=unconfined -p "127.0.0.1:${DOCKER_PORT:-2222}:22" lychee-test >/dev/null
        docker exec -i -u michiel "$name" sh -c 'mkdir -pm 700 ~/.ssh && cat > ~/.ssh/authorized_keys' < "$PI_KEY.pub"
        pi true && echo "ready: ON=docker tools/<test>" ;;
    stop) docker rm -f "$name" >/dev/null && echo "removed" ;;
    *) sed -n '2,14s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac

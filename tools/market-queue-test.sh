#!/usr/bin/env bash
# Tests the queue of Market (apps/market/jobs.py): one thing after another, one that fails, taking one out, closing
# and opening the window, another program that is busy with apt, the notification, restarting meanwhile.
#
#   tools/market-queue-test.sh [program|window]   with pretend commands, off-screen on the test Pi, nothing is installed
#                                                 (half a minute; also ON=docker); pictures in shots/market-queue/
#   tools/market-queue-test.sh apt                with the real apt and sudo, in a container on this Mac (Docker must run)
set -euo pipefail
. "$(dirname "$0")/lib.sh"
if [ "${1:-}" = apt ]; then
    docker build -q -t lychee-market-file - >/dev/null <<'DOCKER'
FROM debian:trixie
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends python3 sudo >/dev/null
DOCKER
    exec docker run --rm -v "$REPO_DIR/session:/session:ro" -v "$REPO_DIR/apps:/apps:ro" \
        -v "$TOOLS_DIR/market-queue:/test:ro" -v "$TOOLS_DIR/market-safe:/safe:ro" -e PYTHONPATH=/safe lychee-market-file python3 -B /test/apt.py
fi
there="$(pi 'mktemp -d /tmp/lychee-queue.XXXXXX')"; trap 'pi "rm -rf $there"' EXIT
for d in apps themes branding shell; do rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$d/" "$PI:$there/$d/"; done
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/market-queue/" "$PI:$there/test/"
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/market-safe" "$PI:$there/"
one() {     # one <program|window> <light|dark>: each with a home folder of its own, so they run side by side
    local part="$1" look="$2" home="$there/$1-$2"
    pi "export HOME=$home T=$home XDG_RUNTIME_DIR=$home/rt LYCHEE_TEST=1 QT_QPA_PLATFORM=offscreen LANG=en_GB.UTF-8 LANGUAGE=${LOOK_LANGUAGE:-en}
        mkdir -p \$HOME/.config/lychee \$XDG_RUNTIME_DIR $there/shots; chmod 700 \$XDG_RUNTIME_DIR; unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY LYCHEE_DIR
        cp -r $there/apps $there/themes $there/branding $there/shell $there/test \$HOME/; chmod +x \$HOME/test/bin/*; export PATH=\$HOME/test/bin:$there/market-safe/bin:\$PATH
        PYTHONPATH=$there/market-safe timeout 90 dbus-run-session -- python3 -B \$HOME/test/$part.py \$HOME $look </dev/null 2>&1 | grep -v 'Spi\|startTimer' | sed 's/^/$part $look: /'; exit \${PIPESTATUS[0]}"
}
bad=0; parts=()
for part in "${@:-all}"; do
    case "$part" in program|all) one program light & parts+=($!) ;; esac
    case "$part" in window|all) one window light & parts+=($!); one window dark & parts+=($!) ;; esac
done
for part in "${parts[@]}"; do wait "$part" || bad=1; done
mkdir -p "$REPO_DIR/shots/market-queue"
rsync -az -e "ssh ${SSH_OPTS[*]}" "$PI:$there/shots/" "$REPO_DIR/shots/market-queue/"
exit $bad

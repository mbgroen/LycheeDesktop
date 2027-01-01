#!/usr/bin/env bash
# Tests the sources of software of Market: sources.py, and lychee-packages source with the real apt and sudo,
# with a signed source made on the spot, in a container of its own on this Mac (Docker must run; seconds, no password).
#
#   tools/market-sources-test.sh
#   ON=docker tools/market-sources-test.sh page    the page Software sources, off-screen with a pretend sudo and
#                                                  pretend sources (also on the Pi, without ON); pictures in shots/market-sources/
set -euo pipefail
. "$(dirname "$0")/lib.sh"
if [ "${1:-}" = page ]; then
    there="$(pi 'mktemp -d /tmp/lychee-market.XXXXXX')"; trap 'pi "rm -rf $there"' EXIT
    for d in apps themes branding shell; do rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$d/" "$PI:$there/$d/"; done
    rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/market-safe" "$PI:$there/"
    scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/market-sources-page-test.py" "$PI:$there/"
    bad=0; running=()
    for language in en de; do
        pi "export HOME=$there/home-$language XDG_RUNTIME_DIR=$there/rt-$language LYCHEE_TEST=1 PATH=$there/market-safe/bin:\$PATH QT_QPA_PLATFORM=offscreen LANG=en_GB.UTF-8 LANGUAGE=$language
            mkdir -p \$HOME \$XDG_RUNTIME_DIR $there/shots; chmod 700 \$XDG_RUNTIME_DIR; unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
            timeout 60 env PYTHONPATH=$there/market-safe dbus-run-session -- python3 -B $there/market-sources-page-test.py $there $language </dev/null 2>&1 | grep -v 'Spi\|startTimer'; exit \${PIPESTATUS[0]}" & running+=($!)
    done
    for one in "${running[@]}"; do wait "$one" || bad=1; done
    mkdir -p "$REPO_DIR/shots/market-sources"
    rsync -az -e "ssh ${SSH_OPTS[*]}" "$PI:$there/shots/" "$REPO_DIR/shots/market-sources/"
    exit $bad
fi
docker build -q -t lychee-market-sources - >/dev/null <<'DOCKER'
FROM debian:trixie
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends python3 sudo gpg gpg-agent >/dev/null
DOCKER
exec docker run --rm -v "$REPO_DIR/session:/session:ro" -v "$REPO_DIR/apps/market:/market:ro" \
    -v "$TOOLS_DIR/market-sources-test.py:/test.py:ro" -v "$TOOLS_DIR/market-safe:/safe:ro" -e PYTHONPATH=/safe lychee-market-sources python3 -B /test.py

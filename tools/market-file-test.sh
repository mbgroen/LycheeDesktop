#!/usr/bin/env bash
# Tests installing a package file (.deb) with Market: what debfile.py says about it, and lychee-packages
# with the real apt and sudo, also that it always asks for a password. With small packages made on the
# spot, in a container of its own on this Mac (Docker must run; seconds, no password).
#
#   tools/market-file-test.sh
#   ON=docker tools/market-file-test.sh page    the page From a file, off-screen with a pretend sudo (also on the
#                                               Pi, without ON); pictures in shots/market-file/
set -euo pipefail
. "$(dirname "$0")/lib.sh"
if [ "${1:-}" = page ]; then
    there="$(pi 'mktemp -d /tmp/lychee-market.XXXXXX')"; trap 'pi "rm -rf $there"' EXIT
    for d in apps themes branding shell; do rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$d/" "$PI:$there/$d/"; done
    rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/market-safe" "$PI:$there/"
    scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/market-file-page-test.py" "$PI:$there/"
    bad=0; running=()
    for language in en de; do
        pi "export HOME=$there/home-$language XDG_RUNTIME_DIR=$there/rt-$language LYCHEE_TEST=1 PATH=$there/market-safe/bin:\$PATH QT_QPA_PLATFORM=offscreen LANG=en_GB.UTF-8 LANGUAGE=$language
            mkdir -p \$HOME \$XDG_RUNTIME_DIR $there/shots; chmod 700 \$XDG_RUNTIME_DIR; unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
            timeout 60 env PYTHONPATH=$there/market-safe dbus-run-session -- python3 -B $there/market-file-page-test.py $there $language </dev/null 2>&1 | grep -v 'Spi\|startTimer'; exit \${PIPESTATUS[0]}" & running+=($!)
    done
    for one in "${running[@]}"; do wait "$one" || bad=1; done
    mkdir -p "$REPO_DIR/shots/market-file"
    rsync -az -e "ssh ${SSH_OPTS[*]}" "$PI:$there/shots/" "$REPO_DIR/shots/market-file/"
    exit $bad
fi
docker build -q -t lychee-market-file - >/dev/null <<'DOCKER'
FROM debian:trixie
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends python3 sudo >/dev/null
DOCKER
exec docker run --rm -v "$REPO_DIR/session:/session:ro" -v "$REPO_DIR/apps/market:/market:ro" \
    -v "$TOOLS_DIR/market-file-test.py:/test.py:ro" -v "$TOOLS_DIR/market-safe:/safe:ro" -e PYTHONPATH=/safe lychee-market-file python3 -B /test.py

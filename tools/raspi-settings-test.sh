#!/usr/bin/env bash
# Tests what Settings changes with raspi-config (session/lychee-system: Wi-Fi power, link-local, proxy,
# logs, light; session/lychee-boot: boot order, completely off; session/lychee-advanced), in a container of its own on
# this Mac (Docker must run; no password, a few seconds). It uses the real raspi-config, read from
# the test Pi; the bootloader and systemd are pretend ones.
#
#   tools/raspi-settings-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
docker build -q -t lychee-raspi-settings - >/dev/null <<'DOCKER'
FROM debian:trixie
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends python3 procps sudo passwd lsb-release >/dev/null
DOCKER
there="$(mktemp -d)"; trap 'rm -rf "$there"' EXIT
pi 'cat /usr/bin/raspi-config' > "$there/raspi-config"
chmod +x "$there/raspi-config"
docker run --rm -v "$REPO_DIR/session:/lychee/session:ro" -v "$REPO_DIR/apps/common:/lychee/apps/common:ro" \
    -v "$TOOLS_DIR/raspi-settings:/test:ro" -v "$there/raspi-config:/usr/bin/raspi-config:ro" lychee-raspi-settings sh -c '
bad=0; sh /test/system.sh || bad=1; sh /test/advanced.sh || bad=1; python3 -B /test/boot.py || bad=1; [ $bad = 0 ] && echo "All good."; exit $bad'

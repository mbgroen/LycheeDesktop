#!/usr/bin/env bash
# Market with the keyboard and a screen reader: the app of the week, Install on the cards, one update button.
# Off-screen on the test Pi; nothing is installed (half a minute).
#
#   tools/market-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
there="$(pi 'mktemp -d /tmp/lychee-market.XXXXXX')"; trap 'pi "rm -rf $there"' EXIT
for d in apps themes branding shell; do rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$d/" "$PI:$there/$d/"; done
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/market-safe" "$PI:$there/"
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/market-test.py" "$PI:$there/"
pi "export HOME=$there/home XDG_RUNTIME_DIR=$there/rt LYCHEE_TEST=1 PATH=$there/market-safe/bin:\$PATH QT_QPA_PLATFORM=offscreen LANG=en_GB.UTF-8 LANGUAGE=en
    mkdir -p \$HOME \$XDG_RUNTIME_DIR; chmod 700 \$XDG_RUNTIME_DIR; unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
    timeout 90 env PYTHONPATH=$there/market-safe dbus-run-session -- python3 -B $there/market-test.py $there </dev/null 2>&1 | grep -v Spi; exit \${PIPESTATUS[0]}"

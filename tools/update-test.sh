#!/usr/bin/env bash
# Tests the logic of automatic updates and of the Updates page on the test Pi,
# with pretend commands: nothing is installed and no root is needed.
#
#   tools/update-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
there="$(pi 'mktemp -d /tmp/lychee-update-test.XXXXXX')"
for dir in apps session themes; do rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/$dir/"; done
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/market-safe" "$PI:$there/"
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/update-test.py" "$PI:$there/"
status=0
pi "LYCHEE_TEST=1 PATH=$there/market-safe/bin:\$PATH QT_QPA_PLATFORM=offscreen PYTHONPATH=$there/market-safe python3 -B $there/update-test.py $there" || status=$?
pi "rm -rf $there"
exit $status

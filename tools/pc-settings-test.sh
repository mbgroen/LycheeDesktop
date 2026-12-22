#!/usr/bin/env bash
# Tests the system settings of a PC for real (lychee-config, lychee-vnc) on the test PC: changes
# each one with the installed helpers, looks at the system itself, and puts it back. The desktop
# there restarts three times, so save your work. Asks for the sudo password: run it in a Terminal tab.
#
#   tools/pc-settings-test.sh          first: ON=pc tools/package.sh && ON=pc tools/install-test.sh
set -euo pipefail
ON=pc
. "$(dirname "$0")/lib.sh"
there="$(pi 'mktemp -d /tmp/lychee-pc-settings.XXXXXX')"
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR"/pc-settings/* "$PI:$there/"
code=0
ssh -t "${SSH_OPTS[@]}" "$PI" "sudo sh $there/on-pc.sh" || code=$?
pi "rm -rf $there"
exit $code

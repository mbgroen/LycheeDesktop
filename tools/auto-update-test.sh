#!/usr/bin/env bash
# Installs the package from tools/package.sh on the test Pi and runs the automatic
# update once, for real: it installs the updates that are waiting on that Pi.
# Asks for the sudo password, so run it in a Terminal tab. Leaves automatic
# updates as they were.
#
#   tools/package.sh && tools/auto-update-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
ssh -t "${SSH_OPTS[@]}" "$PI" 'sudo sh -c "
    apt-get install -y -q --allow-downgrades \$(ls -t /home/'"$PI_USER"'/lychee-build/out/*.deb | head -1) >/dev/null || exit 1
    was=\$(systemctl is-enabled lychee-update.timer)
    /usr/libexec/lychee/lychee-packages auto on >/dev/null && systemctl list-timers lychee-update.timer --no-pager | head -3
    systemctl start lychee-update.service; echo service result: \$?
    journalctl -u lychee-update.service --no-pager -n 6
    echo note: \$(cat /var/lib/lychee/auto-update.json)
    [ \$was = enabled ] || /usr/libexec/lychee/lychee-packages auto off >/dev/null
    echo timer now: \$(systemctl is-enabled lychee-update.timer), before: \$was
"'

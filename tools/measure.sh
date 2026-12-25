#!/usr/bin/env bash
# Is this code as fluid and light as before? Measures develop (or another commit) and the code here, one after the other,
# off-screen on the graphics chip of the Pi: the shell at rest, opening Compass and the quick panel, a moving window, memory.
#
#   tools/measure.sh [commit]       a minute and a half; run nothing else on the Pi at the same time
set -euo pipefail
. "$(dirname "$0")/lib.sh"
there="$(pi 'mktemp -d /tmp/lychee-measure.XXXXXX')"; old="$(mktemp -d)"; trap 'rm -rf "$old"; pi "rm -rf $there"' EXIT
git -C "$REPO_DIR" archive "${1:-develop}" shell session branding themes apps packaging | tar x -C "$old"
pi "mkdir -p $there/old $there/new"
for d in shell session branding themes apps packaging; do
    rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$old/$d/" "$PI:$there/old/$d/"
    rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$d/" "$PI:$there/new/$d/"
done
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR"/measure/{measure.sh,window.py} "$PI:$there/"
for n in old new; do
    pi "export there=$there n=$n code=$there/$n HOME=$there/home-$n XDG_RUNTIME_DIR=$there/rt-$n LYCHEE_DIR=$there/$n LYCHEE_TEST=1 USER=pi LANG=en_GB.UTF-8 LANGUAGE=en
        mkdir -p \$HOME/.config/lychee \$XDG_RUNTIME_DIR; chmod 700 \$XDG_RUNTIME_DIR; unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
        timeout 80 dbus-run-session -- bash $there/measure.sh </dev/null 2>/dev/null" || echo "$n: did not finish"
done

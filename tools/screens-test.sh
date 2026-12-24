#!/usr/bin/env bash
# Tests external screens off-screen: labwc plugs pretend screens in and out (eDP-1 is the
# laptop's own, DP-1 and HDMI-A-1 others) with the real shell, kanshi and Settings. Its own copy of the code,
# buses, HOME and runtime folder; the screens you use are not touched. It needs wtype
# (ON=docker has it). A minute and a half; the parts run at the same time. The choice of scale and
# known monitors on other connectors: tools/screens-test.py.
#
#   tools/screens-test.sh              everything
#   tools/screens-test.sh lid locked   only these: plug windows key lid locked settings login
#
# WTYPE=<file> takes the program wtype along for a computer that does not have it.
# Pictures go to shots/screens/.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
there="$(pi 'mktemp -d /tmp/lychee-screens.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
[ -z "${WTYPE:-}" ] || { pi "mkdir -p $there/bin"; scp -q "${SSH_OPTS[@]}" "$WTYPE" "$PI:$there/bin/wtype"; }
pi "PATH=$there/bin:\$PATH; command -v wtype >/dev/null" || { echo "No wtype there: use ON=docker, or sudo apt install wtype."; exit 1; }
pi "mkdir -p $there/code"
for dir in shell session branding themes apps; do
    rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/code/$dir/"
done
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/screens/" "$TOOLS_DIR/sleep/logind.py" "$PI:$there/screens/"
code=0
[ $# -gt 0 ] || set -- plug windows key lid locked settings login
pi "bash -s" "$there" "$@" <<'REMOTE' || code=$?
all=$1; shift; export PATH=$all/bin:$PATH
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_CONFIG_HOME
one() (
    export part=$1 code=$all/code tools=$all/screens there=$all/$1 HOME=$all/$1/home XDG_RUNTIME_DIR=$all/$1/run LANG=en_GB.UTF-8
    mkdir -p $HOME $there/out; mkdir -m 700 $XDG_RUNTIME_DIR
    timeout -k 5 100 dbus-run-session -- sh -c 'export DBUS_SYSTEM_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS
        exec dbus-run-session -- bash $tools/inner.sh' </dev/null >$there/result 2>$there/errors
    echo $? > $there/code-of-end
)
most=$(( ($(nproc) + 1) / 2 )); [ $most -ge 2 ] || most=2
for part in "$@"; do
    while [ "$(jobs -rp | wc -l)" -ge $most ]; do wait -n; done
    one $part &
done; wait
bad=0
for part in "$@"; do
    echo "-- $part"; cat $all/$part/result
    code="$(cat $all/$part/code-of-end)"; [ "$code" = 0 ] || bad=1
    [ "$code" -le 1 ] || { echo "FAIL  stopped with $code"; tail -n 5 $all/$part/errors; }
done
exit $bad
REMOTE
mkdir -p "$REPO_DIR/shots/screens"
rsync -am -e "ssh ${SSH_OPTS[*]}" --exclude=/code --include='*/' --include='*.png' --exclude='*' "$PI:$there/" "$REPO_DIR/shots/screens/"
[ $code = 0 ] && echo "All good. Pictures in shots/screens." || echo "Something is wrong. Pictures in shots/screens."
exit $code

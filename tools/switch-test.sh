#!/usr/bin/env bash
# Tests Switch person (docs/technical-design.md §3.2) as two people would use it: the real LightDM, labwc,
# logind, PAM and VNC server of Raspberry Pi OS in virtual machines on this Mac, with a pretend keyboard.
# Docker must run and QEMU must be there (brew install qemu). The Pi is not touched. The two people in it,
# anna and bob, exist only there.
#
#   tools/switch-test.sh             everything (a minute and a half; the first time ten minutes more, to build the machine)
#   tools/switch-test.sh PART…       there (switching and coming back) | sound (the music) | safe (never unlocked) | asked (by another
#                                    program, power button) | automatic automatic (automatic login) | vnc | remove (someone who logged out)
#                                    | name (a new name of the Pi: found by it, and VNC connects to it)
#   tools/switch-test.sh build       builds the machine again: after a change in packaging/ or tools/switch/Dockerfile
#   MEMORY=1024 tools/switch-test.sh there     on a Pi with 1 GB
#
# Each run puts the code of this copy in the machine first. Pictures: shots/switch/. Still to try on a real Pi:
# docs/testing-on-the-pi.md, Switch person.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
vm="$TOOLS_DIR/switch/vm.sh"
work="${LYCHEE_VM:-$HOME/Library/Caches/lychee-switch}"
mkdir -p "$REPO_DIR/shots/switch"
command -v qemu-system-aarch64 >/dev/null || { echo "QEMU is missing: brew install qemu" >&2; exit 1; }
if [ "${1:-}" = build ] || [ ! -s "$work/disk" ]; then
    "$vm" build
    [ "${1:-}" != build ] || exit 0
fi
export MEMORY="${MEMORY:-3072}"
one() {     # one MACHINE PART…
    export VM="$1"; shift
    if "$vm" start >/dev/null && "$vm" code; then python3 -u "$TOOLS_DIR/switch/test.py" "$@"; else echo "WRONG: machine $VM did not start"; false; fi
}
trap 'for i in 1 2 3; do VM=$i "$vm" stop; done' EXIT
[ $# -gt 0 ] || set -- "there remove" "safe asked" "automatic vnc sound name"        # three machines at the same time
[ $# -le 3 ] || set -- "$*"
i=0; jobs=()
for parts in "$@"; do
    i=$((i + 1))
    # shellcheck disable=SC2086
    one $i $parts > "$work/out$i" 2>&1 & jobs+=($!)
done
status=0
for job in "${jobs[@]}"; do wait "$job" || status=1; done
for n in $(seq $i); do cat "$work/out$n"; done
exit $status

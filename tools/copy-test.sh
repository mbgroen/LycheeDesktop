#!/usr/bin/env bash
# Tests copying the system to another disk (session/lychee-copy) on files that act as
# disks: no real disk is written to.
#
#   tools/copy-test.sh            all but real, in containers on this Mac (Docker must run; the
#                                 first time it takes a while: the processor of a PC is imitated)
#   tools/copy-test.sh pi         only the way of a Raspberry Pi, with a small pretend system
#   tools/copy-test.sh pc         only the way of a PC: a real Debian is copied, for this and for
#                                 a second computer, stopped halfway, and to a disk above 2 TB
#   tools/copy-test.sh start      starts that copy in a virtual machine with Secure Boot
#   tools/copy-test.sh refuse     what cannot be copied: BIOS, encryption, LVM, other partitions
#   tools/copy-test.sh real       "pi" on the test Pi (sudo asks for your password: run it in a terminal)
set -euo pipefail
. "$(dirname "$0")/lib.sh"
work=lychee-copy-test       # a volume of Docker: the Mac has no files with holes for Docker

box() {     # box <platform> <image> <command…>: may use loop devices, and has a udev of its own
    platform=$1; image=$2; shift 2
    docker run --rm --privileged --platform "$platform" -v /dev:/dev -v "$REPO_DIR:/src:ro" -v "$work:/work" "$image" \
        sh -c '/usr/lib/systemd/systemd-udevd --daemon >/dev/null 2>&1; exec "$@"' sh "$@"
}
build() { docker build -q --platform linux/amd64 -t lychee-copy-test "$TOOLS_DIR/copy" >/dev/null; }
pi_way() { build; box linux/amd64 lychee-copy-test python3 -B /src/tools/copy/pi.py /src/session/lychee-copy; }
pc_way() {  # its three parts at the same time
    build
    jobs=""; set -- ${1:-stopped second same}
    for part in "$@"; do
        box linux/amd64 lychee-copy-test python3 -B /src/tools/copy/pc.py /src/session/lychee-copy /work $part 2>&1 | sed "s/^/$part: /" &
        jobs="$jobs $!"
    done
    code=0; for job in $jobs; do wait "$job" || code=1; done
    return $code
}
start() {
    docker build -q -t lychee-copy-start - >/dev/null <<'DOCKER'
FROM debian:trixie
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends qemu-system-x86 ovmf python3 >/dev/null
DOCKER
    docker run --rm -v "$REPO_DIR:/src:ro" -v "$work:/work" lychee-copy-start python3 -B /src/tools/copy/start.py /work
}
refuse() { python3 -B "$TOOLS_DIR/copy/refuse.py"; }
real() {
    there="$(pi 'mktemp -d /tmp/lychee-copy.XXXXXX')"
    pi "mkdir -p $there/session $there/apps/common"
    scp -q "${SSH_OPTS[@]}" "$REPO_DIR/session/lychee-copy" "$PI:$there/session/"
    scp -q "${SSH_OPTS[@]}" "$REPO_DIR/apps/common/hardware.py" "$PI:$there/apps/common/"
    scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/copy/pi.py" "$PI:$there/"
    ssh -t "${SSH_OPTS[@]}" "$PI" "sudo python3 -B $there/pi.py $there/session/lychee-copy real; code=\$?; rm -rf $there; exit \$code"
}
case "${1:-all}" in
    all) build; refuse; pi_way & one=$!; pc_way; wait $one; start ;;
    pi) pi_way ;;
    pc) pc_way "${2:-}" ;;
    start|refuse|real) "$1" ;;
    *) sed -n '2,14s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac

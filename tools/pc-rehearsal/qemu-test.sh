#!/bin/bash
# Tries the rehearsal installer in QEMU on this Mac, with a cable instead of
# Wi-Fi and an empty disk that must stay empty. The installer is built on the
# computer itself (it has the disc and dpkg-deb), with no real password.
#
#   tools/pc-rehearsal/qemu-test.sh user@computer disc.iso [KEY]
#
# disc.iso: a copy of the netinst disc in that computer. About ten minutes.
set -eu

host=$1
iso=$2
key=${3:-$HOME/.ssh/rsa_michiel}
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
qemu=
cleanup() {
    [ -n "$qemu" ] && kill "$qemu" 2>/dev/null
    rm -rf "$work"
}
trap cleanup EXIT
ssh_opts="-i $key -o BatchMode=yes -o ConnectTimeout=5"

# Short times, so the return is tested too. $1: name, $2: NET_SECONDS, $3: TOTAL_SECONDS
build() {
    COPYFILE_DISABLE=1 tar --no-xattrs -cf - -C "$here" build-installer.sh preseed.cfg watchdog.sh |
        ssh $ssh_opts "$host" "d=\$(mktemp -d) && trap 'rm -rf \$d' EXIT && tar xf - -C \$d &&
            disc=\$(findmnt -n -l -o TARGET /dev/sr0) &&
            KEYS=\$HOME/.ssh/authorized_keys IFACE=auto NAME=rehearsal NET_SECONDS=$2 TOTAL_SECONDS=$3 \
                sh \$d/build-installer.sh \"\$disc\" \$d/out >&2 && tar cf - -C \$d/out ." |
        (mkdir -p "$work/$1" && tar xf - -C "$work/$1")
}

# $1: name, $2: "yes" for a network. -no-reboot: QEMU ends when the guest restarts.
start() {
    rm -f "$work/disk.img"
    truncate -s 4G "$work/disk.img"
    net="-nic none"
    [ "$2" = yes ] && net="-nic user,model=e1000e,hostfwd=tcp:127.0.0.1:2222-:22"
    # q35 has the same kind of watchdog as Intel laptops; noreboot=false arms it.
    qemu-system-x86_64 -machine q35 -global ICH9-LPC.noreboot=false -m 2048 -smp 2 -no-reboot \
        -kernel "$work/$1/vmlinuz" -initrd "$work/$1/initrd.gz" \
        -append "auto=true priority=critical panic=30 console=ttyS0 ---" \
        -drive file="$iso",media=cdrom,readonly=on \
        -drive file="$work/disk.img",format=raw,if=ide \
        $net -display none -monitor none -serial file:"$work/$1.log" &
    qemu=$!
}

# Waits at most $1 seconds for QEMU to end.
ends() {
    for ((i = 0; i < $1; i += 5)); do
        kill -0 "$qemu" 2>/dev/null || { qemu=; return 0; }
        sleep 5
    done
    return 1
}
guest() {
    ssh -p 2222 -i "$key" -o BatchMode=yes -o ConnectTimeout=5 \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR root@127.0.0.1 "$@"
}
failed=0
ok() { echo "ok    $*"; }
no() { echo "FAIL  $*"; failed=1; }

echo "Building..."
build long 600 900
build short 60 900

echo "1. Remote login"
start long yes
up=
for _ in $(seq 120); do
    guest true 2>/dev/null && up=1 && break
    kill -0 "$qemu" 2>/dev/null || break
    sleep 5
done
if [ -n "$up" ]; then
    ok "root can log in with the key"
    sleep 10
    [ "$(guest 'cat /sys/block/sda/ro')" = 1 ] && ok "the disk is read-only" || no "the disk can be written"
    guest 'grep -q "hardware watchdog: yes" /var/log/syslog' && ok "hardware watchdog in use" || no "no hardware watchdog"
    guest 'grep -q " /target\| /dev/sd" /proc/mounts' && no "a disk is mounted" || ok "no disk mounted"
    echo "2. The installer hangs"
    guest 'kill -STOP $(ps | sed -n "s/^ *\([0-9]*\) .*{S34lychee.*/\1/p" | head -n1)' || no "could not stop the timer"
    ends 180 && ok "the hardware watchdog restarted it" || no "no restart"
else
    no "no remote login"
    tail -n 30 "$work/long.log"
fi
[ -n "$qemu" ] && kill "$qemu" 2>/dev/null && wait "$qemu" 2>/dev/null
qemu=

echo "3. No network"
start short no
ends 600 && ok "restarted by itself" || no "no restart"
exit $failed

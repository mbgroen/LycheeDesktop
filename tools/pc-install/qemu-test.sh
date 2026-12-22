#!/bin/bash
# Tries the remote install in QEMU on this Mac, on a pretend computer with UEFI,
# an EFI partition and an "old system", with a cable instead of Wi-Fi.
#
#   tools/pc-install/qemu-test.sh DISC.iso EFI [back] [freeze] [install]
#
# DISC.iso: the netinst disc. EFI: a copy of /boot/efi/EFI of an Ubuntu computer
# (its shim and GRUB start the installer). Without names: all three, at the same
# time. "back" and "freeze" take ten minutes, "install" about an hour: this Mac
# has to imitate the processor. The logs stay in $WORK (default: a new folder).
set -u
iso=$1
efi=$2
shift 2
key=${KEY:-$HOME/.ssh/rsa_michiel}
here=$(cd "$(dirname "$0")" && pwd)
work=${WORK:-$(mktemp -d)}
mkdir -p "$work"
firmware=$(dirname "$(readlink -f "$(command -v qemu-system-x86_64)")")/../share/qemu/edk2-x86_64-code.fd
model="Test PC"
esp_id=4C594348
echo "Logs: $work"

say() { echo "$(date +%H:%M:%S) [$name] $*"; }
ok() { say "ok    $*"; }
no() { say "FAIL  $*"; failed=1; }

# $1: folder, $2: NET_SECONDS, $3: WAIT_SECONDS
build() {
    KEYS=$key.pub IFACE=auto NAME=lychee-test PRODUCT=$model ESP_UUID=${esp_id:0:4}-${esp_id:4} \
        USERNAME=tester USERHASH=$(printf 'test\n' | openssl passwd -6 -stdin) TIMEZONE=Europe/Amsterdam \
        SWAP_MB=1000 NET_SECONDS=$2 WAIT_SECONDS=$3 EXTRA=console=ttyS0 \
        sh "$here/build-installer.sh" "$work/disc" "$1"
}

# The disk: $1: folder with the installer, $2: name
make_disk() {
    img=$work/$2.esp
    truncate -s 1G "$img"
    dev=$(hdiutil attach -nomount -imagekey diskimage-class=CRawDiskImage "$img" 2>/dev/null | awk 'NR==1 { print $1 }')
    newfs_msdos -F 32 -v ESP -I 0x$esp_id "${dev/disk/rdisk}" >/dev/null 2>&1
    hdiutil detach -quiet "$dev"
    mkdir -p "$work/$2.mnt"
    dev=$(hdiutil attach -nobrowse -mountpoint "$work/$2.mnt" -imagekey diskimage-class=CRawDiskImage "$img" 2>/dev/null | awk 'NR==1 { print $1 }')
    cp -R "$efi" "$work/$2.mnt/EFI"
    cp -R "$1" "$work/$2.mnt/lychee-install"
    # The old system's boot menu, with our entry chosen once.
    { echo "set timeout=1"; cat "$1/once.cfg"; } >"$work/$2.mnt/EFI/ubuntu/grub.cfg"
    hdiutil detach -quiet "$dev"
    python3 "$here/qemu-disk.py" "$work/$2.disk" 12 "$img" "$work/$2.vars"
    rm -f "$img"
}

# $1: "yes" for a network. -no-reboot: QEMU ends when the computer restarts.
start() {
    boot=$((boot + 1))
    net="-nic none"
    [ "$1" = yes ] && net="-nic user,model=e1000e,hostfwd=tcp:127.0.0.1:$port-:22"
    # q35 has the same kind of watchdog as Intel laptops; noreboot=false arms it.
    qemu-system-x86_64 -machine q35 -global ICH9-LPC.noreboot=false -m 1536 -no-reboot \
        -smbios type=1,product="$model" \
        -drive if=pflash,format=raw,readonly=on,file="$firmware" \
        -drive if=pflash,format=raw,file="$work/$name.vars" \
        -drive file="$work/$name.disk",format=raw,if=ide,index=0,cache=unsafe \
        -drive file="$iso",media=cdrom,readonly=on,if=ide,index=2 \
        $net -display none -monitor none -serial file:"$work/$name.$boot.log" 2>"$work/$name.$boot.err" &
    qemu=$!
    say "start $boot (network: $1)"
}
stop() { [ -z "$qemu" ] || { kill -9 "$qemu" 2>/dev/null; wait "$qemu" 2>/dev/null; }; qemu=; }
running() { kill -0 "$qemu" 2>/dev/null; }
# Waits at most $1 seconds for the computer to restart.
restarts() {
    for ((i = 0; i < $1; i += 3)); do
        running || { qemu=; return 0; }
        sleep 3
    done
    return 1
}
on() {
    ssh -p "$port" -i "$key" -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=no \
        -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR "$@"
}
# Waits at most $1 seconds until the rest works on the computer.
until_ok() {
    limit=$((SECONDS + $1))
    shift
    while [ $SECONDS -lt $limit ]; do
        running || return 1
        on "$@" >/dev/null 2>&1 && return 0
        sleep 5
    done
    return 1
}
waiting="root@127.0.0.1 test -e /run/lychee-waiting"

test_back() {
    name=back port=2231
    make_disk "$work/short" back
    start no
    restarts 900 && ok "no network: restarted by itself" || no "no network: no restart"
    grep -q "Linux version" "$work/back.1.log" && ok "the installer had started" || no "the installer did not start"
    stop
    make_disk "$work/patient" back
    before=$(shasum "$work/back.disk")
    start yes
    until_ok 900 $waiting && ok "waits for the go-ahead" || no "not reachable"
    restarts 900 && ok "no go-ahead: restarted by itself" || no "no go-ahead: no restart"
    [ "$before" = "$(shasum "$work/back.disk")" ] && ok "the disk has not changed" || no "the disk has changed"
}

test_freeze() {
    name=freeze port=2232
    make_disk "$work/long" freeze
    start yes
    if until_ok 900 $waiting; then
        on root@127.0.0.1 'lychee-go erase "Other PC"' && no "takes any model" || ok "refuses another model"
        on root@127.0.0.1 'grep -q "hardware watchdog: yes" /var/log/syslog' && ok "hardware watchdog in use" || no "no hardware watchdog"
        on root@127.0.0.1 'kill -STOP $(ps | sed -n "s/^ *\([0-9]*\) .*{S34lychee.*/\1/p" | head -n1)'
        restarts 400 && ok "hangs: the hardware watchdog restarted it" || no "hangs: no restart"
    else
        no "not reachable"
    fi
}

check_debian() {
    user=tester@127.0.0.1
    until_ok 600 $user true && ok "$1: login with the key" || { no "$1: no login"; return 1; }
    until_ok 120 $user 'journalctl --version >/dev/null; ! systemctl is-active -q lychee-online' || no "$1: the online check is still busy"
    on $user '. /etc/os-release; echo "$PRETTY_NAME, $(uname -r)"; systemctl is-system-running; systemctl --failed --no-legend; lsblk -no NAME,SIZE,FSTYPE,MOUNTPOINT /dev/sda' | sed "s/^/          /"
    on $user 'test "$(systemctl get-default)" = multi-user.target -o ! -e /etc/systemd/system/display-manager.service' && ok "$1: no desktop" || no "$1: a desktop"
    on $user 'test "$(busctl get-property org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager HandleLidSwitch)" = "s \"ignore\""' && ok "$1: the lid is ignored" || no "$1: the lid is not ignored"
    on $user 'test -e /usr/lib/firmware/iwlwifi-6000g2a-6.ucode && /usr/sbin/iw --version >/dev/null && test -x /etc/network/if-up.d/lychee-wifi-awake' && ok "$1: Wi-Fi parts" || no "$1: Wi-Fi parts are missing"
    on $user 'echo test | sudo -S -p "" true' && ok "$1: sudo with the password" || no "$1: no sudo"
    on $user '/usr/bin/efibootmgr | grep "^Boot"' | sed "s/^/          /"
}

test_install() {
    name=install port=2233
    make_disk "$work/long" install
    start yes
    until_ok 900 $waiting || { no "not reachable"; tail -n 20 "$work/install.1.log"; return; }
    on root@127.0.0.1 "lychee-go erase '$model'" && ok "go-ahead taken" || no "go-ahead refused"
    until_ok 1200 root@127.0.0.1 'test -d /target/var/lib/dpkg/info' && ok "installing" || { no "does not install"; return; }
    sleep 30
    stop
    say "power cut halfway"
    start yes
    until_ok 900 $waiting && ok "back in the installer" || { no "not reachable after the power cut"; return; }
    on root@127.0.0.1 'grep -q lychee.rescue /proc/cmdline' && ok "started from the EFI partition" || no "not the rescue entry"
    on root@127.0.0.1 "lychee-go erase '$model'" && ok "go-ahead taken again" || no "go-ahead refused"
    restarts 5400 && ok "installed" || { no "not finished"; return; }
    for x in disk vars; do cp -c "$work/install.$x" "$work/offline.$x"; done
    (test_offline) & offline=$!
    start yes
    check_debian "first start" || return
    on $user 'echo test | sudo -S -p "" systemctl reboot'
    restarts 200 || no "no restart"
    start yes
    check_debian "second start" || return
    on $user 'echo test | sudo -S -p "" /usr/local/sbin/lychee-online finish' && ok "installer taken away" || no "finish failed"
    on $user 'echo test | sudo -S -p "" sh -c "ls /boot/efi /boot/efi/EFI; systemctl reboot"' | sed "s/^/          /"
    restarts 200 || no "no restart"
    start yes
    check_debian "after finish"
    stop
    wait $offline || failed=1
}

# Debian is installed but does not get on the network.
test_offline() {
    name=offline port=2234 failed=0 boot=0 qemu=
    trap stop EXIT
    start no
    restarts 1500 && ok "Debian without a network: restarted" || no "Debian without a network: no restart"
    stop
    start yes
    until_ok 900 root@127.0.0.1 grep -q lychee.rescue /proc/cmdline && ok "back in the installer" || no "not back in the installer"
    exit $failed
}

name=build
if [ ! -d "$work/disc/install.amd" ]; then
    mkdir -p "$work/disc"
    bsdtar -xf "$iso" -C "$work/disc" install.amd firmware pool/main/l/linux-signed-amd64
fi
rm -rf "$work/long" "$work/short" "$work/patient"
build "$work/long" 600 3600 & build "$work/short" 60 3600 & build "$work/patient" 600 240 & wait

pids=
[ $# -gt 0 ] || set -- back freeze install
for t in "$@"; do
    (
        failed=0 boot=0 qemu=
        trap stop EXIT
        "test_$t"
        exit $failed
    ) &
    pids="$pids $!"
    # The disks are made one after another: hdiutil does not like company.
    sleep 15
done
bad=0
for p in $pids; do wait "$p" || bad=1; done
[ $bad = 0 ] && echo "All good" || echo "SOMETHING FAILED"
exit $bad

#!/usr/bin/env bash
# The virtual machine of tools/switch-test.sh, on this Mac (Docker and QEMU must be there):
#
#   tools/switch/vm.sh build     the packages of this copy, the system in Docker, and a disk of it (the first time ten minutes)
#   tools/switch/vm.sh start     starts it from that disk, which stays as it was; ready in about ten seconds
#   tools/switch/vm.sh code      puts the code of this copy in it, without building the packages again
#   tools/switch/vm.sh ssh …     a command in it, as root
#   tools/switch/vm.sh key …     presses keys of its keyboard: vm.sh key ctrl-alt-f1
#   tools/switch/vm.sh power     presses its power button
#   tools/switch/vm.sh shot F    a picture of its screen, as a .ppm file
#   tools/switch/vm.sh stop
#
# It listens only on this Mac: SSH on port 2242, VNC (of the Pi, not of QEMU) on 5942. VM=1 (to 9) before a command is
# another machine from the same disk, on ports 2243 and 5943. MEMORY=1024 before start: a small Pi.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
here="$TOOLS_DIR/switch"
work="${LYCHEE_VM:-$HOME/Library/Caches/lychee-switch}"
mkdir -p "$work"
n="${VM:-0}"; case $n in [0-9]) ;; *) echo "VM is 0 to 9" >&2; exit 1 ;; esac
opts=(-i "$PI_KEY" -p $((2242 + n)) -o BatchMode=yes -o IdentitiesOnly=yes -o ConnectTimeout=3 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR)
vm() { ssh "${opts[@]}" root@127.0.0.1 "$@"; }
monitor() { printf '%s\n' "$1" | nc -U -w 1 "$work/monitor$n" >/dev/null; }

case "${1:-}" in
    build)
        rm -rf "${work:?}/context"; mkdir -p "$work/context/debs"
        docker run --rm -v "$REPO_DIR:/src:ro" -v "$work/context/debs:/out" debian:trixie sh -c \
            'apt-get update -qq >/dev/null; apt-get install -y -qq sudo dpkg-dev >/dev/null 2>&1; sh /src/packaging/build.sh "$(cat /src/packaging/VERSION)~test" /out' >/dev/null
        cp -f "$here/Dockerfile" "$work/context/"
        cp -f "$PI_KEY.pub" "$work/context/key.pub"
        [ -s "$work/raspberrypi.pgp" ] || pi 'cat /usr/share/keyrings/raspberrypi-archive-keyring.pgp' > "$work/raspberrypi.pgp"
        cp -f "$work/raspberrypi.pgp" "$work/context/"
        docker build -q -t lychee-switch "${work:?}/context" >/dev/null
        "$0" disk
        echo "ready: tools/switch/vm.sh start" ;;
    disk)        # of the system in Docker
        box=$(docker create lychee-switch)
        docker export "$box" | docker run --rm -i -v "$work:/out" lychee-switch sh -c '
            mkdir /system && tar -C /system --exclude=.dockerenv -xf - && cp /system/boot/vmlinuz-* /out/kernel && cp /system/boot/initrd.img-* /out/initrd
            echo nameserver 10.0.2.3 > /system/etc/resolv.conf; echo switch > /system/etc/hostname; echo "127.0.0.1 localhost switch" > /system/etc/hosts
            truncate -s 0 /out/disk && truncate -s 8G /out/disk && /usr/sbin/mkfs.ext4 -q -F -d /system /out/disk'
        docker rm "$box" >/dev/null ;;
    start)
        [ ! -e "$work/pid$n" ] || "$0" stop
        qemu-system-aarch64 -M virt -accel hvf -cpu host -smp 4 -m "${MEMORY:-4096}" -display none -daemonize -pidfile "$work/pid$n" \
            -kernel "$work/kernel" -initrd "$work/initrd" -append "root=/dev/vda rw quiet net.ifnames=1 console=tty0" \
            -drive "file=$work/disk,format=raw,if=none,id=disk,snapshot=on" -device virtio-blk-pci,drive=disk \
            -device virtio-gpu-pci,xres=1280,yres=800 -device virtio-keyboard-pci -device virtio-tablet-pci \
            -netdev user,id=net,hostfwd=tcp:127.0.0.1:$((2242 + n))-:22,hostfwd=tcp:127.0.0.1:$((5942 + n))-:5900 -device virtio-net-pci,netdev=net \
            -device qemu-xhci -audiodev none,id=sound -device usb-audio,audiodev=sound -monitor "unix:$work/monitor$n,server,nowait" -serial "file:$work/console$n"
        SECONDS=0; until vm true 2>/dev/null; do [ $SECONDS -lt 40 ] || { echo "it does not answer; see $work/console$n" >&2; exit 1; }; sleep 0.5; done
        # Memory that is packed instead of on a disk, as large as the memory, as Raspberry Pi OS has it (rpi-swap)
        vm 'modprobe zram && echo zstd > /sys/block/zram0/comp_algorithm && echo $(($(awk "/^MemTotal/ { print \$2 }" /proc/meminfo) * 1024)) > /sys/block/zram0/disksize && mkswap /dev/zram0 >/dev/null && swapon -p 100 /dev/zram0'
        vm 'for i in $(seq 40); do systemctl is-active -q lightdm && break; sleep 0.5; done; uname -r' ;;
    code)
        for dir in shell session themes branding apps; do
            rsync -a --exclude __pycache__ -e "ssh ${opts[*]}" "$REPO_DIR/$dir/" "root@127.0.0.1:/usr/share/lychee/$dir/"
        done
        vm 'chown -R root:root /usr/share/lychee; for f in /usr/libexec/lychee/*; do cp "/usr/share/lychee/session/$(basename "$f")" "$f"; done' ;;
    ssh) shift; vm "$@" ;;
    key) shift; for key in "$@"; do monitor "sendkey $key"; done ;;
    power) monitor system_powerdown ;;         # its power button
    shot) monitor "screendump $2"; sleep 0.3 ;;
    stop) [ ! -e "$work/pid$n" ] || kill "$(cat "$work/pid$n")" 2>/dev/null || true; rm -f "$work/pid$n" ;;
    *) sed -n '2,14s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac

#!/usr/bin/env bash
# Starts a Lychee image in a container with the files Raspberry Pi Imager puts
# on the card for its settings, and looks what the first start makes of them:
# the person, password, hostname, time zone, keyboard, Wi-Fi, SSH, VNC and
# whether Setup stays away. Also without settings: then Setup must start.
#
#   tools/imager-test.sh <lychee-desktop-….img.zst|.img> [work folder]
#
# Runs on an Arm Mac with Docker (no Pi, no password); about five minutes and
# 20 GB of free space. The session files that matter to the first start are
# taken from this copy of the repository, as a new image would have them.
# Not tried this way: the Pi's firmware, kernel, screen and Wi-Fi radio.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(dirname "$here")"
image="$(cd "$(dirname "${1:?Usage: $0 <image> [work folder]}")" && pwd)/$(basename "$1")"
work="${2:-$(mktemp -d)}"
mkdir -p "$work"
work="$(cd "$work" && pwd)"
root=lychee-imager-root
box=lychee-imager-test-$$
trap 'docker rm -f "$box" >/dev/null 2>&1 || true' EXIT

if ! docker image inspect "$root" >/dev/null 2>&1; then
    case "$image" in
        *.zst) echo "Unpacking the image"; zstd -dqf "$image" -o "$work/lychee.img"; img="$work/lychee.img" ;;
        *) img="$image" ;;
    esac
    echo "Taking its system into Docker (a few minutes)"
    docker run --rm --privileged -v "$(dirname "$img")":/img:ro debian:trixie sh -c '
        apt-get update -qq >/dev/null && apt-get install -y -qq fdisk mount >/dev/null 2>&1
        set -- $(sfdisk -d "/img/'"$(basename "$img")"'" | sed -n "s/.*start= *\([0-9]*\), size= *\([0-9]*\),.*/\1 \2/p")
        mkdir /m
        mount -o ro,noload,loop,offset=$(($3*512)),sizelimit=$(($4*512)) "/img/'"$(basename "$img")"'" /m
        mount -o ro,loop,offset=$(($1*512)),sizelimit=$(($2*512)) "/img/'"$(basename "$img")"'" /m/boot/firmware
        tar -C /m --numeric-owner -cf - .' | docker import - "$root" >/dev/null
    rm -f "$work/lychee.img"
fi

failed=0
check() {   # check "what" command-in-the-container
    if docker exec "$box" sh -c "$2" >/dev/null 2>&1; then echo "  ok    $1"; else echo "  WRONG $1"; failed=1; fi
}

start() {   # start <scenario folder in tools/imager, or "">
    docker rm -f "$box" >/dev/null 2>&1 || true
    docker create --name "$box" --privileged --network none --tmpfs /run --tmpfs /tmp "$root" /sbin/init >/dev/null
    docker cp "$repo/session/lychee-firstnet" "$box:/usr/libexec/lychee/lychee-firstnet"
    docker cp "$repo/session/lychee-firstnet.service" "$box:/usr/lib/systemd/system/lychee-firstnet.service"
    # The mark tools/build-image.sh puts in the image
    printf '' > "$work/vnc-open"
    docker cp "$work/vnc-open" "$box:/var/lib/lychee/vnc-open"
    if [ -n "$1" ]; then
        for file in "$here/imager/$1"/*; do docker cp "$file" "$box:/boot/firmware/$(basename "$file")"; done
    fi
    # A container has no disks, hardware or network: leave out what waits for those
    : > "$work/fstab"
    docker cp "$work/fstab" "$box:/etc/fstab"
    for unit in systemd-networkd-wait-online NetworkManager-wait-online rpi-resize \
        systemd-firstboot systemd-remount-fs; do
        ln -sfn /dev/null "$work/$unit.service"
        docker cp "$work/$unit.service" "$box:/etc/systemd/system/$unit.service"
    done
    # cloud-init restarts these after setting the keyboard: there is no console
    printf '[Service]\nType=oneshot\nRemainAfterExit=yes\nExecStart=/bin/true\n' > "$work/stub.service"
    for unit in console-setup keyboard-setup; do
        docker cp "$work/stub.service" "$box:/etc/systemd/system/$unit.service"
    done
    docker start "$box" >/dev/null
    for _ in $(seq 60); do
        docker exec "$box" sh -c 'cloud-init status 2>/dev/null | grep -Eq "done|error"' && break
        sleep 3
    done
    sleep 10
}

echo "With Imager's settings (user, Wi-Fi, SSH, locale, hostname):"
start all
check "cloud-init finished without errors" 'cloud-init status | grep -q "status: done"'
check "the person exists, with a shell" 'getent passwd anna | grep -q ":/bin/bash$"'
check "with the password of Imager" "[ \"\$(getent shadow anna | cut -d: -f2)\" = '$(sed -n 's/^  passwd: "\(.*\)"$/\1/p' "$here/imager/all/user-data")' ]"
check "in the sudo group, and asked for the password" 'id -nG anna | grep -qw sudo && ! grep -rqs "^anna .*NOPASSWD" /etc/sudoers.d'
check "no placeholder user left" '! getent passwd pi'
check "Setup does not start" '! /usr/libexec/lychee/lychee-setup needed'
check "Raspberry Pi's own first question is off" '[ "$(systemctl is-enabled userconfig.service)" = masked ]'
check "Lychee's login screen, nobody logs in by themselves" 'grep -q "^greeter-session=lychee-greeter" /etc/lightdm/lightdm.conf && ! grep -q "^autologin-user=" /etc/lightdm/lightdm.conf'
check "starts to the desktop" '[ "$(systemctl get-default)" = graphical.target ]'
check "VNC asks for a password" 'grep -q "^enable_auth=true" /etc/wayvnc/config && [ ! -e /var/lib/lychee/vnc-open ]'
check "closed before VNC started" 'journalctl -b -o short-monotonic --no-pager | awk "/VNC asks for a password/ { locked = NR } /Start(ing|ed) wayvnc.service/ && !first { first = NR } END { exit !(locked && (!first || locked < first)) }"'
check "SSH is on" 'systemctl is-enabled ssh.service'
check "hostname" '[ "$(cat /etc/hostname)" = lychee-test ]'
check "time zone" '[ "$(readlink -f /etc/localtime)" = /usr/share/zoneinfo/Europe/Amsterdam ]'
check "keyboard" 'grep -q "XKBLAYOUT=\"\?us" /etc/default/keyboard && grep -q "XKBMODEL=\"\?pc105" /etc/default/keyboard'
check "Wi-Fi network kept" 'grep -rqs "My network" /etc/netplan /run/NetworkManager/system-connections /etc/NetworkManager/system-connections'

echo "Without settings (\"Use custom\"):"
start ""
check "Setup starts" '/usr/libexec/lychee/lychee-setup needed'
check "VNC open for Setup" 'grep -q "^enable_auth=false" /etc/wayvnc/config && [ -e /var/lib/lychee/vnc-open ]'

echo "With settings, but no person (Wi-Fi and locale only):"
start no-user
check "Setup starts" '/usr/libexec/lychee/lychee-setup needed'
check "VNC open for Setup" 'grep -q "^enable_auth=false" /etc/wayvnc/config'
check "time zone, for Setup to show" '[ "$(readlink -f /etc/localtime)" = /usr/share/zoneinfo/Europe/Amsterdam ]'

[ "$failed" = 0 ] && echo "All right." || { echo "Something is wrong."; exit 1; }

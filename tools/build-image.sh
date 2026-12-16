#!/bin/sh
# Builds a Lychee Desktop image: Raspberry Pi OS Lite (64-bit) with Lychee Desktop
# installed, ready to write to an SD card with Raspberry Pi Imager. Imager's own
# settings (user, password, Wi-Fi, SSH) still work, so the image has no user yet.
#
# Runs on a Raspberry Pi with Raspberry Pi OS (arm64), as root:
#
#   sudo tools/build-image.sh <lychee-desktop.deb> <output folder>
#
# It downloads the newest Lite image, makes it 3 GB larger, installs the package
# (with what it recommends) in it with chroot, and packs it as .img.xz.
set -eu

deb="$(readlink -f "${1:?Usage: $0 <lychee-desktop.deb> <output folder>}")"
out="$(readlink -f "${2:?Usage: $0 <lychee-desktop.deb> <output folder>}")"
[ "$(id -u)" = 0 ] || { echo "Run this with sudo." >&2; exit 1; }
[ "$(uname -m)" = aarch64 ] || { echo "Run this on a 64-bit Raspberry Pi." >&2; exit 1; }
[ -f "$deb" ] || { echo "Package not found: $deb" >&2; exit 1; }

src="$(cd "$(dirname "$0")/.." && pwd)"
version="$(dpkg-deb -f "$deb" Version | cut -d~ -f1)"
work="$out/work"
mnt="$work/root"
mkdir -p "$work" "$mnt"

cleanup() {
    set +e
    for m in dev/pts dev proc sys run boot/firmware; do umount "$mnt/$m" 2>/dev/null; done
    umount "$mnt" 2>/dev/null
    [ -n "${loop:-}" ] && losetup -d "$loop" 2>/dev/null
}
trap cleanup EXIT

step() { echo; echo "==> $*"; }

step "Downloading Raspberry Pi OS Lite"
lite="$work/lite.img.xz"
[ -s "$lite" ] || curl -fL --retry 3 -o "$lite" https://downloads.raspberrypi.com/raspios_lite_arm64_latest
img="$work/lychee.img"
xz -dc "$lite" > "$img"

step "Making room (+3 GB)"
truncate -s +3G "$img"
parted -s "$img" resizepart 2 100%
loop="$(losetup -fP --show "$img")"
e2fsck -fy "${loop}p2" >/dev/null || true
resize2fs "${loop}p2" >/dev/null

step "Mounting"
mount "${loop}p2" "$mnt"
mount "${loop}p1" "$mnt/boot/firmware"
for m in dev dev/pts proc sys run; do mkdir -p "$mnt/$m"; mount --bind "/$m" "$mnt/$m"; done
cp /etc/resolv.conf "$mnt/etc/resolv.conf.lychee"
mv "$mnt/etc/resolv.conf" "$mnt/etc/resolv.conf.orig" 2>/dev/null || true
cp /etc/resolv.conf "$mnt/etc/resolv.conf"

step "Installing Lychee Desktop"
cp "$deb" "$mnt/tmp/lychee-desktop.deb"
cp "$src/packaging/install.sh" "$mnt/tmp/lychee-install.sh"
# Services must not start inside the image while it is built
printf '#!/bin/sh\nexit 101\n' > "$mnt/usr/sbin/policy-rc.d"
chmod 755 "$mnt/usr/sbin/policy-rc.d"
chroot "$mnt" /bin/sh -c 'sh /tmp/lychee-install.sh /tmp/lychee-desktop.deb'
# Updates later come from our package repository (the package adds it)
chroot "$mnt" /bin/sh -c 'apt-get update -qq && apt-get clean'

step "Tidying up"
rm -f "$mnt/usr/sbin/policy-rc.d" "$mnt/tmp/lychee-desktop.deb" "$mnt/tmp/lychee-install.sh" "$mnt/etc/resolv.conf.lychee"
rm -f "$mnt/etc/resolv.conf"
mv "$mnt/etc/resolv.conf.orig" "$mnt/etc/resolv.conf" 2>/dev/null || true
rm -rf "$mnt/var/lib/apt/lists/partial"/* "$mnt/var/cache/apt/archives"/*.deb
cleanup
trap - EXIT

step "Packing"
name="lychee-desktop-$version-$(date -u +%Y%m%d)-arm64.img"
mv "$img" "$out/$name"
xz -T0 -6 -f "$out/$name"
(cd "$out" && sha256sum "$name.xz" > "$name.xz.sha256")
echo
echo "Ready: $out/$name.xz"

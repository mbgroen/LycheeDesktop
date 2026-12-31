#!/bin/sh
# Builds a Lychee Desktop image: Raspberry Pi OS Lite (64-bit) with Lychee Desktop
# installed, ready to write to an SD card with Raspberry Pi Imager.
#
# The image has nobody who can log in yet. With Imager's settings (user,
# password, Wi-Fi, SSH; cloud-init) the Pi starts to the login screen as usual;
# without them ("Use custom" offers none), it starts Setup on the screen
# (apps/setup), which asks for the language, Wi-Fi and the first person.
#
# Runs as root on a 64-bit Arm machine: a Raspberry Pi with Raspberry Pi OS,
# or the GitHub Arm runner of .github/workflows/image.yml (for every release):
#
# lychee-pi and lychee-apps of the same version must lie next to the given package.
#
#   sudo tools/build-image.sh <lychee-desktop.deb> <output folder>        → .img.zst
#   sudo tools/build-image.sh --xz <lychee-desktop.deb> <output folder>   → .img.xz (smaller, ~6× slower)
#
# It downloads the newest Lite image, makes it 5 GB larger, installs the package
# (with what it recommends) in it with chroot, shrinks it again to what it holds
# (the Pi grows it to the whole card on its first start), and packs it.
# Next to it comes <image>.imager.json: what the list for Raspberry Pi Imager
# needs (tools/imager-list.py); only for an image that applies Imager's settings.
set -eu

pack=zst
if [ "${1:-}" = --xz ]; then pack=xz; shift; fi
deb="$(readlink -f "${1:?Usage: $0 [--xz] <lychee-desktop.deb> <output folder>}")"
out="$(readlink -f "${2:?Usage: $0 [--xz] <lychee-desktop.deb> <output folder>}")"
[ "$(id -u)" = 0 ] || { echo "Run this with sudo." >&2; exit 1; }
[ "$(uname -m)" = aarch64 ] || { echo "Run this on a 64-bit Arm machine, like a Raspberry Pi." >&2; exit 1; }
[ -f "$deb" ] || { echo "Package not found: $deb" >&2; exit 1; }
beside() { printf '%s\n' "$deb" | sed "s|lychee-desktop_\([^/]*\)\$|$1_\1|"; }
pi="$(beside lychee-pi)"
others="$pi"
for name in lychee-apps lychee-music lychee-photos lychee-camera lychee-pilab lychee-assistant; do others="$others $(beside "$name")"; done
# Pit Crew needs goose, which has a version of its own (packaging/goose.sh build)
others="$others $(ls "$(dirname "$deb")"/lychee-goose_*_arm64.deb 2>/dev/null | sort -V | tail -1)"
for other in $others; do
    [ "$other" != "$deb" ] && [ -f "$other" ] || { echo "Not next to $deb: $(basename "$other")" >&2; exit 1; }
done
case "$others" in *lychee-goose_*) ;; *) echo "lychee-goose is not next to $deb: packaging/goose.sh build <that folder>" >&2; exit 1 ;; esac
packer=zstd; [ "$pack" = xz ] && packer=xz
for tool in parted sfdisk resize2fs dumpe2fs e2fsck losetup fstrim python3 "$packer"; do
    command -v "$tool" >/dev/null || { echo "Missing: $tool" >&2; exit 1; }
done

src="$(cd "$(dirname "$0")/.." && pwd)"
version="$(dpkg-deb -f "$deb" Version | sed -E 's/~~rc([0-9]+)/-rc.\1/' | cut -d~ -f1)"   # 1.0.0, or 1.0.0-rc.1
work="$out/work"
mnt="$work/root"
mkdir -p "$work" "$mnt"

cleanup() {
    set +e
    for m in dev/pts dev proc sys run boot/firmware; do umount "$mnt/$m" 2>/dev/null; done
    umount "$mnt" 2>/dev/null
    [ -n "${loop:-}" ] && losetup -d "$loop" 2>/dev/null
    loop=""
}
trap cleanup EXIT

step() { echo; echo "==> $*"; }
# Commands inside the image get a clean environment: nothing of the person who
# runs this script (SUDO_USER would make raspi-config log *them* in automatically)
in_image() {
    chroot "$mnt" /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin HOME=/root LANG=C.UTF-8 \
        DEBIAN_FRONTEND=noninteractive /bin/sh -c "$1"
}

step "Downloading Raspberry Pi OS Lite"
lite="$work/lite.img.xz"
[ -s "$lite" ] || curl -fL --retry 3 -o "$lite" https://downloads.raspberrypi.com/raspios_lite_arm64_latest
img="$work/lychee.img"
xz -T0 -dc "$lite" > "$img"

step "Making room (+5 GB)"
# The packages and their downloads need about 4 GB; 3 GB was too little.
truncate -s +5G "$img"
parted -s "$img" resizepart 2 100%
loop="$(losetup -fP --show "$img")"
e2fsck -fy "${loop}p2" >/dev/null || true
resize2fs "${loop}p2" >/dev/null

step "Mounting"
mount "${loop}p2" "$mnt"
mount "${loop}p1" "$mnt/boot/firmware"
for m in dev dev/pts proc sys run; do mkdir -p "$mnt/$m"; mount --bind "/$m" "$mnt/$m"; done
mv "$mnt/etc/resolv.conf" "$mnt/etc/resolv.conf.orig" 2>/dev/null || true
cp /etc/resolv.conf "$mnt/etc/resolv.conf"

step "Installing Lychee Desktop"
# Keep the names: install.sh finds the others by the name of lychee-desktop
# shellcheck disable=SC2086   # a list of files
cp "$deb" $others "$mnt/tmp/"
cp "$src/packaging/install.sh" "$mnt/tmp/lychee-install.sh"
# Services must not start inside the image while it is built
printf '#!/bin/sh\nexit 101\n' > "$mnt/usr/sbin/policy-rc.d"
chmod 755 "$mnt/usr/sbin/policy-rc.d"
in_image "sh /tmp/lychee-install.sh '/tmp/$(basename "$deb")'"
# Updates later come from our package repository (the package adds it)
in_image 'apt-get update -qq && apt-get clean'
# Everything you can leave out in Setup is there: Setup must not need the internet
for name in lychee-music lychee-photos lychee-camera lychee-pilab lychee-assistant lychee-goose; do
    in_image "dpkg-query -W -f '\${db:Status-Status}' $name | grep -qx installed" || { echo "$name is not in the image" >&2; exit 1; }
done

step "Preparing the first start"
# Packages that set up "start to the desktop" (rpd-common) also turn on automatic
# login, for a user that does not exist on the card. Nobody logs in by
# themselves: Setup or the login screen comes first.
sed -i -E 's/^autologin-user=.*/#autologin-user=/' "$mnt/etc/lightdm/lightdm.conf"
rm -f "$mnt/etc/systemd/system/getty@tty1.service.d/autologin.conf"
rmdir "$mnt/etc/systemd/system/getty@tty1.service.d" 2>/dev/null || true
# VNC and SSH are on, so a Pi without a screen can be set up from another
# computer. VNC needs no password until Setup has made the first person (there
# is nobody to log in as before that); lychee-setup then turns it back on.
mkdir -p "$mnt/etc/wayvnc"
cat > "$mnt/etc/wayvnc/config" <<'VNC'
use_relative_paths=true
address=::
enable_auth=false
enable_pam=true
private_key_file=tls_key.pem
certificate_file=tls_cert.pem
rsa_private_key_file=rsa_key.pem
VNC
in_image 'systemctl enable wayvnc.service ssh.service lychee-firstnet.service'
# That VNC is open: lychee-firstnet closes it once somebody can log in, also when
# that somebody came from Raspberry Pi Imager and Setup never ran
mkdir -p "$mnt/var/lib/lychee"
touch "$mnt/var/lib/lychee/vnc-open"
# Without a cable: a Wi-Fi file on the boot partition, or else the Pi's own
# Wi-Fi network for Setup (session/lychee-firstnet). An example to copy:
cat > "$mnt/boot/firmware/lychee-wifi-example.txt" <<'WIFI'
Lychee Desktop: Wi-Fi for the first start

To let a new Pi join your Wi-Fi by itself, copy this file to
lychee-wifi.txt (in this same place) and fill in your network:

country = GB
name = My network
password = my password

country is the two letters of your country (NL, DE, US ...).
The Pi removes lychee-wifi.txt once it has read it.

Without this file, and without a network cable, the Pi opens a Wi-Fi
network of its own a minute after it starts: "Lychee-Setup", password
lychee-setup. Join it and open VNC at 10.42.0.1 to set up the Pi.

Step by step: https://github.com/mbgroen/LycheeDesktop/blob/HEAD/docs/getting-started.md
WIFI
if in_image '/usr/libexec/lychee/lychee-setup needed'; then
    echo "Setup starts on the first start, unless Raspberry Pi Imager sets a user."
else
    echo "Warning: the image already has someone who can log in; Setup will not start." >&2
fi

# Imager's settings come as cloud-init files on the boot partition, which
# Raspberry Pi OS applies. Without that the image is not put in Imager's list.
imager=0
if [ -x "$mnt/usr/lib/userconf-pi/userconf" ] && [ -x "$mnt/usr/bin/cloud-init" ] &&
    grep -rqs 'seedfrom: file:///boot/firmware' "$mnt/etc/cloud/cloud.cfg.d"; then
    imager=1
else
    echo "Warning: this image would not apply Raspberry Pi Imager's settings; no file for its list." >&2
fi

step "Tidying up"
rm -f "$mnt/usr/sbin/policy-rc.d" "$mnt"/tmp/lychee-*.deb "$mnt/tmp/lychee-install.sh"
rm -f "$mnt/etc/resolv.conf"
mv "$mnt/etc/resolv.conf.orig" "$mnt/etc/resolv.conf" 2>/dev/null || true
rm -rf "$mnt/var/lib/apt/lists/partial"/* "$mnt/var/cache/apt/archives"/*.deb
rm -f "$mnt/var/cache/man"/*/index.db 2>/dev/null || true
for m in dev/pts dev proc sys run; do umount "$mnt/$m"; done
# Free space is given back to the image file as zeros, which pack to nothing
fstrim "$mnt/boot/firmware" || true
umount "$mnt/boot/firmware"
umount "$mnt"

step "Shrinking to what it holds"
e2fsck -fy "${loop}p2" >/dev/null || true
resize2fs -M "${loop}p2" >/dev/null 2>&1
# 256 MB to spare for the first start; then the Pi grows it to the whole card
blocks="$(dumpe2fs -h "${loop}p2" 2>/dev/null | sed -n 's/^Block count: *//p')"
bsize="$(dumpe2fs -h "${loop}p2" 2>/dev/null | sed -n 's/^Block size: *//p')"
resize2fs "${loop}p2" $((blocks + 268435456 / bsize)) >/dev/null 2>&1
e2fsck -fy -E discard "${loop}p2" >/dev/null || true
blocks="$(dumpe2fs -h "${loop}p2" 2>/dev/null | sed -n 's/^Block count: *//p')"
losetup -d "$loop"; loop=""
start="$(sfdisk -d "$img" | sed -n 's/.*lychee.img2 : start= *\([0-9]*\),.*/\1/p')"
sectors=$((blocks * bsize / 512))
echo "$start,$sectors" | sfdisk --no-reread --no-tell-kernel -N 2 "$img" >/dev/null
truncate -s $(((start + sectors) * 512)) "$img"
echo "The image is $(((start + sectors) / 2048)) MB."
trap - EXIT

step "Packing ($pack)"
name="lychee-desktop-$version-$(date -u +%Y%m%d)-arm64.img"
mv "$img" "$out/$name"
raw_size="$(stat -c %s "$out/$name")"
raw_sha="$(sha256sum "$out/$name" | cut -d' ' -f1)"
if [ "$pack" = xz ]; then
    xz -T0 -6 -f "$out/$name"
    file="$name.xz"
else
    # Raspberry Pi Imager writes .img.zst as it is; much faster to make than xz
    zstd -T0 -9 -q --rm -f "$out/$name"
    file="$name.zst"
fi
(cd "$out" && sha256sum "$file" > "$file.sha256")
if [ "$imager" = 1 ]; then
    python3 -I "$src/tools/imager-list.py" describe "$out/$file" --raw-size "$raw_size" --raw-sha256 "$raw_sha"
fi
echo
echo "Ready: $out/$file"

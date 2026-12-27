#!/bin/sh
# Builds the installer of Lychee Desktop for PCs: an ISO for a USB stick that starts
# Debian 13 with Lychee (to try it) and installs it (Calamares), also without a network.
# The parts are in installer/.
#
# Runs as root on Debian 13 (amd64), or in a container of it (.github/workflows/iso.yml):
#
#   docker run --rm --privileged --platform linux/amd64 -v "$PWD:/src" debian:trixie \
#       sh /src/tools/build-iso.sh /src/build/lychee-desktop_<version>_all.deb /src/build/iso
#
# lychee-pc and lychee-apps of the same version must lie next to the given package.
set -eu

deb="$(readlink -f "${1:?Usage: $0 <lychee-desktop.deb> <output folder>}")"
mkdir -p "${2:?Usage: $0 <lychee-desktop.deb> <output folder>}"
out="$(readlink -f "$2")"
src="$(cd "$(dirname "$0")/.." && pwd)"
[ "$(id -u)" = 0 ] || { echo "Run this as root." >&2; exit 1; }
[ "$(dpkg --print-architecture 2>/dev/null)" = amd64 ] && grep -q '^VERSION_CODENAME=trixie' /etc/os-release && grep -q '^ID=debian' /etc/os-release \
    || { echo "Run this on Debian 13 (amd64), or in a container of it." >&2; exit 1; }
beside() { printf '%s\n' "$deb" | sed "s|lychee-desktop_\([^/]*\)\$|$1_\1|"; }
for file in "$deb" "$(beside lychee-pc)" "$(beside lychee-apps)"; do
    [ -f "$file" ] || { echo "Package not found: $file" >&2; exit 1; }
done
step() { echo; echo "==> $* ($(date +%H:%M:%S))"; }

step "Tools"
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends live-build debootstrap ca-certificates \
    squashfs-tools qt6-l10n-tools xorriso isolinux syslinux-common mtools dosfstools grub-common librsvg2-bin python3 file cpio rsync >/dev/null

version="$(dpkg-deb -f "$deb" Version | sed -E 's/~~rc([0-9]+)/-rc.\1/' | cut -d~ -f1)"   # 1.12.0, or 1.12.0-rc.1
# Not in the output folder: that can be on a disk of the Mac, without devices and owners
work="$(mktemp -d /var/tmp/lychee-iso.XXXXXX)"
trap 'rm -rf "$work"' EXIT
cd "$work"

step "Settings"
lb config noauto \
    --mode debian --distribution trixie --architecture amd64 --archive-areas "main non-free-firmware" \
    --mirror-bootstrap http://deb.debian.org/debian/ --mirror-binary http://deb.debian.org/debian/ \
    --security true --updates true --backports false \
    --binary-image iso-hybrid --bootloaders "grub-pc,grub-efi" --uefi-secure-boot enable \
    --debian-installer none --memtest none --firmware-chroot false --firmware-binary false \
    --linux-packages linux-image --apt-recommends true --apt-indices true --cache false --checksums sha256 \
    --chroot-squashfs-compression-type xz --zsync false \
    --iso-application "Lychee Desktop $version" --iso-publisher "Lychee Desktop" --iso-volume LYCHEE \
    --bootappend-live "boot=live components quiet splash noeject username=live user-fullname=Lychee hostname=lychee" >/dev/null

mkdir -p config/package-lists config/hooks/normal config/includes.chroot_after_packages config/bootloaders config/packages.none
rmdir config/packages.none
cp "$src/installer/packages.list" config/package-lists/lychee.list.chroot
python3 -B "$src/installer/look.py" "$version" "$work/look"
mkdir -p config/bootloaders/grub-pc
cp -R look/boot/. config/bootloaders/grub-pc/

# Files of the stick, and a list of them so the installed computer can take them away
files=config/includes.chroot_after_packages
cp -R "$src/installer/live/." "$files/"
mkdir -p "$files/etc/calamares/branding" "$files/tmp/lychee"
cp -R "$src/installer/calamares/settings.conf" "$src/installer/calamares/modules" "$files/etc/calamares/"
cp -R look/branding/lychee "$files/etc/calamares/branding/"
# The sentences that Calamares has no translation for (it looks here after its own)
mkdir -p "$files/etc/calamares/branding/lychee/lang"
for ts in "$src"/installer/i18n/*.ts; do
    /usr/lib/qt6/bin/lrelease -silent "$ts" -qm "$files/etc/calamares/branding/lychee/lang/$(basename "$ts" .ts).qm"
done
find "$files" \( -name __pycache__ -o -name .DS_Store \) -prune -exec rm -rf {} +
chmod -R go-w,a+rX "$files"
(cd "$files" && find usr etc -type f ! -path 'usr/share/lychee-installer/*') > "$work/list"
mv "$work/list" "$files/usr/share/lychee-installer/files"
# The name of the computer, after the list since these files stay. Not from the hook below:
# live-build has files of its own there while it builds, and puts back these (or the old ones)
echo lychee > "$files/etc/hostname"
printf '127.0.0.1\tlocalhost\n127.0.1.1\tlychee\n\n::1\tlocalhost ip6-localhost ip6-loopback\nff02::1\tip6-allnodes\nff02::2\tip6-allrouters\n' > "$files/etc/hosts"
chmod 644 "$files/etc/hostname" "$files/etc/hosts"
mkdir -p "$files/tmp/lychee/repaint"
cp -R look/repaint/. "$files/tmp/lychee/repaint/"
cp "$deb" "$(beside lychee-pc)" "$(beside lychee-apps)" "$src/packaging/install.sh" "$files/tmp/lychee/"

cat > config/hooks/normal/0100-lychee.hook.chroot <<'HOOK'
#!/bin/sh
# Installs Lychee in the system of the stick, the same way as on any Debian
set -e
export DEBIAN_FRONTEND=noninteractive HOME=/root
sh /tmp/lychee/install.sh /tmp/lychee/lychee-desktop_*_all.deb
# The colours of the page of the disks (only on the stick: Calamares goes after installing)
python3 -B /tmp/lychee/repaint/repaint.py /tmp/lychee/repaint
rm -rf /tmp/lychee
# SSH waits for the switch in Settings, which also makes keys: every computer its own
systemctl disable ssh.service ssh.socket
rm -f /etc/ssh/ssh_host_*
# Comes along with Calamares, and has nothing to do here
rm -f /usr/share/applications/kdesystemsettings.desktop /usr/share/applications/systemsettings.desktop
# The menu entry of Calamares itself: ours takes its place
rm -f /usr/share/applications/calamares.desktop
# The boot loader of the installed computer: BIOS and UEFI cannot be installed together, so
# both wait as packages (the parts they need are installed)
mkdir -p /usr/share/lychee-installer/debs
cd /usr/share/lychee-installer/debs
apt-get download grub-pc grub-efi-amd64
# Everything they need must be installed already, or the installer would need a network
for deb in *.deb; do
    new="$(apt-get install -s "./$deb" | sed -n 's/^Inst \([^ ]*\).*/\1/p' | grep -vx "${deb%%_*}" || true)"
    [ -z "$new" ] || { echo "$deb also needs: $new" >&2; exit 1; }
done
/usr/libexec/lychee/lychee-setup needed || { echo "Somebody can log in already: Setup would not start." >&2; exit 1; }
apt-get clean
HOOK
chmod 755 config/hooks/normal/0100-lychee.hook.chroot

step "Building"
if ! lb build > "$out/build.log" 2>&1; then
    tail -n 60 "$out/build.log" >&2
    exit 1
fi
cp chroot.packages.live "$out/packages.txt" 2>/dev/null || true

step "The ISO"
name="lychee-setup.iso"        # always the same: the version is on the page of the release and in the start menu
mv ./*.iso "$out/$name"
size="$(stat -c %s "$out/$name")"
echo "$((size / 1000000)) MB"
# GitHub takes files up to 2 GiB under a release
[ "$size" -lt 2147483648 ] || { echo "The ISO is too large for a release on GitHub (2 GiB)." >&2; exit 1; }
(cd "$out" && sha256sum "$name" > "$name.sha256")
echo "Ready: $out/$name"

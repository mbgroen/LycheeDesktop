#!/bin/sh
# Installs Lychee Desktop on Raspberry Pi OS Lite (trixie).
#
#   curl -fsSL https://mbgroen.github.io/LycheeDesktop/install.sh | sudo sh
#   sudo sh install.sh lychee-desktop_<version>_all.deb     (a package you have)
#
# With a .deb file, lychee-pi (what only a Raspberry Pi needs) of the same version must lie next to it. lychee-apps (the basic apps) is installed too when
# it lies there; otherwise it comes from the package source. The same goes for our own apps
# (lychee-music, lychee-photos…) and lychee-goose, the engine of Pit Crew.
#
# Lychee Desktop is made for a system without a desktop: it brings everything it
# needs itself and becomes the desktop of the computer.
#
# Adds two package sources: Lychee's own, for updates through apt, and
# Debian's trixie-backports, for Quickshell. Nothing else comes from backports.
set -eu

web=https://mbgroen.github.io/LycheeDesktop/apt
deb="${1:-}"
[ "$(id -u)" = 0 ] || { echo "Run this with sudo." >&2; exit 1; }

# Which system is this? By the system and not the model of the computer: the image is
# made on a computer that is no Pi.
. /etc/os-release
arch="$(dpkg --print-architecture)"
[ "${VERSION_CODENAME:-}" = trixie ] || { echo "Lychee Desktop needs Raspberry Pi OS (trixie); this is ${PRETTY_NAME:-unknown}." >&2; exit 1; }
own=""   # what only a Raspberry Pi needs
if [ -f /etc/rpi-issue ]; then
    case "$arch" in arm64|armhf) own=lychee-pi ;; esac
fi
[ -n "$own" ] || { echo "Lychee Desktop runs on Raspberry Pi OS Lite; this is ${PRETTY_NAME:-unknown} ($arch)." >&2; exit 1; }

if [ -n "$deb" ]; then
    [ -f "$deb" ] || { echo "Package not found: $deb" >&2; exit 1; }
    case "$deb" in /*) ;; *) deb="./$deb" ;; esac
fi
owndeb="" more=""
if [ -n "$deb" ]; then
    beside() { printf '%s\n' "$deb" | sed "s|lychee-desktop_\([^/]*\)\$|$1_\1|"; }
    owndeb="$(beside "$own")"
    [ "$owndeb" != "$deb" ] && [ -f "$owndeb" ] || { echo "Put $own of the same version next to $deb." >&2; exit 1; }
    goose="$(ls "$(dirname "$deb")"/lychee-goose_*.deb 2>/dev/null | sort -V | tail -1)"
    for name in lychee-apps lychee-music lychee-photos lychee-camera lychee-pilab lychee-assistant; do
        one="$(beside "$name")"
        [ ! -f "$one" ] || more="$more $one"
    done
    more="$more $goose"
fi

installed() { dpkg-query -W -f '${Status}\n' "$@" 2>/dev/null | grep -q "ok installed"; }
if installed rpd-wayland-core rpd-x-core; then
    echo "This Pi has the Raspberry Pi desktop. Lychee Desktop is made for" >&2
    echo "Raspberry Pi OS Lite: start with a fresh Lite card, or use the Lychee image." >&2
    exit 1
fi

if ! grep -rqs "trixie-backports" /etc/apt/sources.list /etc/apt/sources.list.d/; then
    echo "Adding Debian trixie-backports (for Quickshell)…"
    cat > /etc/apt/sources.list.d/debian-backports.sources <<EOF
Types: deb
URIs: http://deb.debian.org/debian/
Suites: trixie-backports
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp
EOF
fi

# Lychee's own package source. The package installs these same two files,
# so later updates keep working.
fetch() {   # fetch <address> <file>
    if command -v curl >/dev/null; then curl -fsSL "$1" -o "$2"; else wget -qO "$2" "$1"; fi
}
if [ -z "$deb" ] && [ ! -f /etc/apt/sources.list.d/lychee.sources ]; then
    echo "Adding the Lychee Desktop package repository…"
    tmp=$(mktemp -d)
    fetch "$web/lychee-archive-keyring.asc" "$tmp/key.asc"
    fetch "$web/lychee.sources" "$tmp/lychee.sources"
    grep -q "BEGIN PGP PUBLIC KEY BLOCK" "$tmp/key.asc" || { echo "The key of the package repository is not right." >&2; exit 1; }
    install -D -m 644 "$tmp/key.asc" /usr/share/keyrings/lychee-archive-keyring.asc
    install -m 644 "$tmp/lychee.sources" /etc/apt/sources.list.d/lychee.sources
    rm -rf "$tmp"
fi

# (stdin is this script itself when it comes through a pipe, so nothing else may read it)
apt-get update -qq </dev/null
# A settings file that is there already and differs stays: nobody can answer a question here
# shellcheck disable=SC2086   # a list of files; the folders have no spaces
DEBIAN_FRONTEND=noninteractive apt-get install -y -o Dpkg::Options::=--force-confdef \
    -o Dpkg::Options::=--force-confold "${deb:-lychee-desktop}" "${owndeb:-$own}" $more </dev/null

echo
echo "Lychee Desktop is installed. Restart the Pi to start it: sudo reboot"
echo "Updates come with: sudo apt update && sudo apt upgrade"

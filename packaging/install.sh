#!/bin/sh
# Installs Lychee Desktop on Raspberry Pi OS Lite (trixie).
#
#   curl -fsSL https://mbgroen.github.io/LycheeDesktop/install.sh | sudo sh
#   sudo sh install.sh lychee-desktop_<version>_all.deb     (a package you have)
#
# With a .deb file, lychee-pi (what only a Raspberry Pi needs) of the same version must lie
# next to it. lychee-apps (the basic apps) is installed too when it lies there; otherwise
# it comes from the package source.
#
# Lychee Desktop is made for Raspberry Pi OS Lite: it brings everything it
# needs itself and becomes the desktop of the Pi.
#
# Adds two package sources: Lychee's own, for updates through apt, and
# Debian's trixie-backports, for Quickshell. Nothing else comes from backports.
set -eu

web=https://mbgroen.github.io/LycheeDesktop/apt
deb="${1:-}"
[ "$(id -u)" = 0 ] || { echo "Run this with sudo." >&2; exit 1; }
if [ -n "$deb" ]; then
    [ -f "$deb" ] || { echo "Package not found: $deb" >&2; exit 1; }
    case "$deb" in /*) ;; *) deb="./$deb" ;; esac
fi
pi="" apps=""
if [ -n "$deb" ]; then
    beside() { printf '%s\n' "$deb" | sed "s|lychee-desktop_\([^/]*\)\$|$1_\1|"; }
    pi="$(beside lychee-pi)"
    [ "$pi" != "$deb" ] && [ -f "$pi" ] || { echo "Put lychee-pi of the same version next to $deb." >&2; exit 1; }
    apps="$(beside lychee-apps)"
    [ -f "$apps" ] || apps=""
fi

. /etc/os-release
[ "${VERSION_CODENAME:-}" = trixie ] || { echo "Lychee Desktop needs Raspberry Pi OS trixie; this is ${PRETTY_NAME:-unknown}." >&2; exit 1; }
if dpkg-query -W -f '${Status}' rpd-wayland-core rpd-x-core 2>/dev/null | grep -q "ok installed"; then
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
if [ -z "$deb" ] && [ ! -f /etc/apt/sources.list.d/lychee.sources ]; then
    echo "Adding the Lychee Desktop package repository…"
    tmp=$(mktemp -d)
    curl -fsSL "$web/lychee-archive-keyring.asc" -o "$tmp/key.asc"
    curl -fsSL "$web/lychee.sources" -o "$tmp/lychee.sources"
    grep -q "BEGIN PGP PUBLIC KEY BLOCK" "$tmp/key.asc" || { echo "The key of the package repository is not right." >&2; exit 1; }
    install -D -m 644 "$tmp/key.asc" /usr/share/keyrings/lychee-archive-keyring.asc
    install -m 644 "$tmp/lychee.sources" /etc/apt/sources.list.d/lychee.sources
    rm -rf "$tmp"
fi

apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y "${deb:-lychee-desktop}" "${pi:-lychee-pi}" ${apps:+"$apps"}

echo
echo "Lychee Desktop is installed. Restart the computer to start it: sudo reboot"
echo "Updates come with: sudo apt update && sudo apt upgrade"

#!/bin/sh
# Installs Lychee Desktop on Raspberry Pi OS Lite (trixie), or on a PC with Debian 13
# (trixie, amd64) without a desktop (beta).
#
#   curl -fsSL https://mbgroen.github.io/LycheeDesktop/install.sh | sudo sh
#   wget -qO- https://mbgroen.github.io/LycheeDesktop/install.sh | sudo sh   (a bare Debian has no curl)
#   sudo sh install.sh lychee-desktop_<version>_all.deb     (a package you have)
#
# With a .deb file, lychee-pi (what only a Raspberry Pi needs) or, on a PC, lychee-pc of
# the same version must lie next to it. lychee-apps (the basic apps) is installed too when
# it lies there; otherwise it comes from the package source.
#
# Lychee Desktop is made for a system without a desktop: it brings everything it
# needs itself and becomes the desktop of the computer.
#
# Adds two package sources: Lychee's own, for updates through apt, and
# Debian's trixie-backports, for Quickshell. Nothing else comes from backports.
# On a PC also Debian's firmware (non-free-firmware), when it is not there yet.
set -eu

web=https://mbgroen.github.io/LycheeDesktop/apt
deb="${1:-}"
[ "$(id -u)" = 0 ] || { echo "Run this with sudo." >&2; exit 1; }

# Which system is this? By the system and not the model of the computer: the image is
# made on a computer that is no Pi.
. /etc/os-release
arch="$(dpkg --print-architecture)"
[ "${VERSION_CODENAME:-}" = trixie ] || { echo "Lychee Desktop needs Raspberry Pi OS or Debian 13 (trixie); this is ${PRETTY_NAME:-unknown}." >&2; exit 1; }
own=""   # the package for this kind of computer
if [ -f /etc/rpi-issue ]; then
    case "$arch" in arm64|armhf) own=lychee-pi ;; esac
elif [ "$arch" = amd64 ] && [ "${ID:-}" = debian ]; then
    own=lychee-pc
fi
[ -n "$own" ] || { echo "Lychee Desktop runs on Raspberry Pi OS Lite, and on Debian 13 on a 64-bit PC (amd64);" >&2
                   echo "this is ${PRETTY_NAME:-unknown} ($arch)." >&2; exit 1; }

if [ -n "$deb" ]; then
    [ -f "$deb" ] || { echo "Package not found: $deb" >&2; exit 1; }
    case "$deb" in /*) ;; *) deb="./$deb" ;; esac
fi
owndeb="" apps=""
if [ -n "$deb" ]; then
    beside() { printf '%s\n' "$deb" | sed "s|lychee-desktop_\([^/]*\)\$|$1_\1|"; }
    owndeb="$(beside "$own")"
    [ "$owndeb" != "$deb" ] && [ -f "$owndeb" ] || { echo "Put $own of the same version next to $deb." >&2; exit 1; }
    apps="$(beside lychee-apps)"
    [ -f "$apps" ] || apps=""
fi

installed() { dpkg-query -W -f '${Status}\n' "$@" 2>/dev/null | grep -q "ok installed"; }
if [ "$own" = lychee-pi ] && installed rpd-wayland-core rpd-x-core; then
    echo "This Pi has the Raspberry Pi desktop. Lychee Desktop is made for" >&2
    echo "Raspberry Pi OS Lite: start with a fresh Lite card, or use the Lychee image." >&2
    exit 1
fi
# On a PC: every desktop puts a session in one of these folders. Those named here come
# with Lychee's own packages, so installing again after a power cut works too.
if [ "$own" = lychee-pc ] && ! installed lychee-desktop; then
    desktop=""
    # (LXDE by its own packages: Lychee's bring its session and even lxde-core along)
    ! installed lxde task-lxde-desktop || desktop=LXDE
    for session in /usr/share/xsessions/*.desktop /usr/share/wayland-sessions/*.desktop; do
        [ -e "$session" ] || continue
        case "${session##*/}" in lychee.desktop|labwc.desktop|openbox.desktop|LXDE.desktop|lightdm-xsession.desktop) continue ;; esac
        desktop="$(sed -n 's/^Name=//p' "$session" | head -n1)"
        desktop="${desktop:-${session##*/}}"
        break
    done
    if [ -n "$desktop" ]; then
        echo "This computer already has a desktop: $desktop. Lychee Desktop becomes the desktop" >&2
        echo "itself, so it needs a Debian without one: install Debian 13 and, under \"Software" >&2
        echo "selection\", choose no desktop environment. Nothing was changed." >&2
        exit 1
    fi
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
# The firmware of Wi-Fi, Bluetooth, graphics and sound is in a part of Debian of its own.
# Debian's installer turns that on, but not every Debian has it. (Not from backports:
# those are for Quickshell only.)
if [ "$own" = lychee-pc ] && ! apt-cache madison firmware-iwlwifi | grep -Eq ' (trixie|stable)/non-free-firmware '; then
    echo "Adding Debian's firmware (non-free-firmware)…"
    cat > /etc/apt/sources.list.d/debian-firmware.sources <<EOF
Types: deb
URIs: http://deb.debian.org/debian/
Suites: trixie trixie-updates
Components: non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp

Types: deb
URIs: http://security.debian.org/debian-security/
Suites: trixie-security
Components: non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp
EOF
    apt-get update -qq </dev/null
fi
# A settings file that is there already and differs stays: nobody can answer a question here
DEBIAN_FRONTEND=noninteractive apt-get install -y -o Dpkg::Options::=--force-confdef \
    -o Dpkg::Options::=--force-confold "${deb:-lychee-desktop}" "${owndeb:-$own}" ${apps:+"$apps"} </dev/null

if [ "$own" = lychee-pc ]; then
    # Again: the list of apps for Market comes only once appstream is there
    apt-get update -qq </dev/null || true
    /usr/libexec/lychee/lychee-netmove </dev/null || echo "The network stays as it was." >&2
    if [ -z "$(getent group sudo | cut -d: -f4)" ]; then
        echo
        echo "Nobody on this computer may change its settings yet. Give yourself that right with"
        echo "your own user name: /usr/sbin/usermod -aG sudo NAME"
    fi
fi

echo
echo "Lychee Desktop is installed. Restart the computer to start it: sudo reboot"
echo "Updates come with: sudo apt update && sudo apt upgrade"

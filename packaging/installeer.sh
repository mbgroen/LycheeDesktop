#!/bin/sh
# Installs Lychee Desktop on Raspberry Pi OS (trixie), next to the
# Raspberry Pi desktop.
#
#   curl -fsSL https://mbgroen.github.io/LycheeDesktop/installeer.sh | sudo sh
#   sudo sh installeer.sh lychee-desktop_<versie>_all.deb     (a package you have)
#
# Adds two package sources: Lychee's own, for updates through apt, and
# Debian's trixie-backports, for Quickshell. Nothing else comes from backports.
set -eu

web=https://mbgroen.github.io/LycheeDesktop/apt
deb="${1:-}"
[ "$(id -u)" = 0 ] || { echo "Start dit met sudo." >&2; exit 1; }
if [ -n "$deb" ]; then
    [ -f "$deb" ] || { echo "Pakket niet gevonden: $deb" >&2; exit 1; }
    case "$deb" in /*) ;; *) deb="./$deb" ;; esac
fi

. /etc/os-release
[ "${VERSION_CODENAME:-}" = trixie ] || { echo "Lychee Desktop werkt op Raspberry Pi OS trixie, dit is ${PRETTY_NAME:-onbekend}." >&2; exit 1; }

if ! grep -rqs "trixie-backports" /etc/apt/sources.list /etc/apt/sources.list.d/; then
    echo "Debian trixie-backports toevoegen (voor Quickshell)…"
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
    echo "Pakketbron van Lychee Desktop toevoegen…"
    tmp=$(mktemp -d)
    curl -fsSL "$web/lychee-archive-keyring.asc" -o "$tmp/sleutel.asc"
    curl -fsSL "$web/lychee.sources" -o "$tmp/lychee.sources"
    grep -q "BEGIN PGP PUBLIC KEY BLOCK" "$tmp/sleutel.asc" || { echo "De sleutel van de pakketbron klopt niet." >&2; exit 1; }
    install -D -m 644 "$tmp/sleutel.asc" /usr/share/keyrings/lychee-archive-keyring.asc
    install -m 644 "$tmp/lychee.sources" /etc/apt/sources.list.d/lychee.sources
    rm -rf "$tmp"
fi

apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y "${deb:-lychee-desktop}"
echo
echo "Lychee Desktop is geïnstalleerd. Kies het op het inlogscherm,"
echo "of in het menu: Voorkeuren → Wissel naar Lychee Desktop."
echo "Updates komen voortaan mee met: sudo apt update && sudo apt upgrade"

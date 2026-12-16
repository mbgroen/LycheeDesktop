#!/bin/sh
# Installs Lychee Desktop on Raspberry Pi OS (trixie), next to the
# Raspberry Pi desktop:
#
#   sudo sh installeer.sh lychee-desktop_<versie>_all.deb
#
# Quickshell is not in Raspberry Pi OS itself but in Debian's trixie-backports,
# so that source is added first. Nothing else comes from backports.
set -eu

deb="${1:?Gebruik: sudo sh $0 lychee-desktop_<versie>_all.deb}"
[ "$(id -u)" = 0 ] || { echo "Start dit met sudo." >&2; exit 1; }
[ -f "$deb" ] || { echo "Pakket niet gevonden: $deb" >&2; exit 1; }
case "$deb" in /*) ;; *) deb="./$deb" ;; esac

. /etc/os-release
[ "${VERSION_CODENAME:-}" = trixie ] || { echo "Lychee Desktop werkt op Raspberry Pi OS trixie, dit is ${PRETTY_NAME:-onbekend}." >&2; exit 1; }

bron=/etc/apt/sources.list.d/debian-backports.sources
if ! grep -rqs "trixie-backports" /etc/apt/sources.list /etc/apt/sources.list.d/; then
    echo "Debian trixie-backports toevoegen (voor Quickshell)…"
    cat > "$bron" <<EOF
Types: deb
URIs: http://deb.debian.org/debian/
Suites: trixie-backports
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp
EOF
fi

apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y "$deb"
echo
echo "Lychee Desktop is geïnstalleerd. Kies het op het inlogscherm,"
echo "of in het menu: Voorkeuren → Wissel naar Lychee Desktop."

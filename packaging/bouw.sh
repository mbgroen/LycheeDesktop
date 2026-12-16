#!/bin/sh
# Builds the lychee-desktop Debian package from this repository.
# Runs on Debian or Raspberry Pi OS (it needs dpkg-deb and visudo):
#
#   packaging/bouw.sh <versie> [uitvoermap]
#
# tools/pakket.sh runs this on the test Pi and fetches the result.
set -eu
umask 022

versie="${1:?Gebruik: $0 <versie> [uitvoermap]}"
uit="${2:-.}"
bron="$(cd "$(dirname "$0")/.." && pwd)"
werk="$(mktemp -d)"
trap 'rm -rf "$werk"' EXIT
root="$werk/root"
share="$root/usr/share/lychee"

# The shell, themes, apps and session settings
mkdir -p "$share"
for map in shell session themes branding apps; do
    cp -R "$bron/$map" "$share/$map"
done
find "$share" \( -name '__pycache__' -o -name '*.pyc' -o -name '.DS_Store' \) -prune -exec rm -rf {} +
rm -f "$share"/session/*.sudoers

# Commands for everyone
install -D -m 755 "$bron/session/lycheeos-session" "$root/usr/bin/lycheeos-session"
install -D -m 755 "$bron/session/lycheeos-wissel" "$root/usr/bin/lycheeos-wissel"

# Helpers that run as root, only through the sudo rules below
for hulp in lycheeos-inlogkeuze lycheeos-toegang lycheeos-tijd lycheeos-aansluiting; do
    install -D -m 755 "$bron/session/$hulp" "$root/usr/libexec/lychee/$hulp"
done
mkdir -p "$root/etc/sudoers.d"
{
    echo "# Lychee Desktop: what members of the sudo group may do without a password."
    for regels in "$bron"/session/*.sudoers; do grep -v '^#' "$regels"; done
} > "$root/etc/sudoers.d/lychee-desktop"
chmod 440 "$root/etc/sudoers.d/lychee-desktop"
if [ "$(id -u)" = 0 ]; then visudo -c -q -f "$root/etc/sudoers.d/lychee-desktop"; else sudo -n visudo -c -q -f "$root/etc/sudoers.d/lychee-desktop"; fi

# Login screen, menu, icons
install -D -m 644 "$bron/session/lycheeos.desktop" "$root/usr/share/wayland-sessions/lycheeos.desktop"
install -D -m 644 "$bron/session/lycheeos-wissel.desktop" "$root/usr/share/applications/lycheeos-wissel.desktop"
install -D -m 644 "$bron/branding/lycheeos.svg" "$root/usr/share/icons/hicolor/scalable/apps/lycheeos.svg"
for app in "$bron"/apps/*/lychee-*.desktop; do
    map="/usr/share/lychee/apps/$(basename "$(dirname "$app")")"
    sed "s|@DIR@|$map|g" "$app" > "$root/usr/share/applications/$(basename "$app")"
done

# Where updates come from, and the key they are signed with
install -D -m 644 "$bron/packaging/lychee.sources" "$root/etc/apt/sources.list.d/lychee.sources"
install -D -m 644 "$bron/packaging/lychee-archive-keyring.asc" "$root/usr/share/keyrings/lychee-archive-keyring.asc"

# In the Raspberry Pi desktop: its own app theme back at login (safety net)
install -D -m 644 "$bron/session/lychee-pi-thema.desktop" "$root/etc/xdg/autostart/lychee-pi-thema.desktop"

install -D -m 644 /dev/null "$root/usr/share/doc/lychee-desktop/copyright"
cat > "$root/usr/share/doc/lychee-desktop/copyright" <<EOF
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: Lychee Desktop
Source: https://github.com/mbgroen/LycheeDesktop

Files: *
Copyright: $(date -u +%Y) Lychee Desktop contributors
License: GPL-3+

License: GPL-3+
 This program is free software: you can redistribute it and/or modify
 it under the terms of the GNU General Public License as published by
 the Free Software Foundation, either version 3 of the License, or
 (at your option) any later version.
 .
 This program is distributed in the hope that it will be useful,
 but WITHOUT ANY WARRANTY; without even the implied warranty of
 MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 GNU General Public License for more details.
 .
 On Debian systems, the full text of the GNU General Public License
 version 3 can be found in /usr/share/common-licenses/GPL-3.
EOF

# Nobody but root may change what is installed
chmod -R go-w "$root"
find "$root" -type d -exec chmod 755 {} +
chmod 440 "$root/etc/sudoers.d/lychee-desktop"

# Package information
mkdir -p "$root/DEBIAN"
grootte=$(du -sk --exclude=DEBIAN "$root" | cut -f1)
sed "s/@VERSION@/$versie/; s/@SIZE@/$grootte/" "$bron/packaging/control.in" > "$root/DEBIAN/control"
(cd "$root" && find etc -type f | sed 's|^|/|') > "$root/DEBIAN/conffiles"

mkdir -p "$uit"
dpkg-deb --root-owner-group -Zxz --build "$root" "$uit/lychee-desktop_${versie}_all.deb" >/dev/null
echo "$uit/lychee-desktop_${versie}_all.deb"

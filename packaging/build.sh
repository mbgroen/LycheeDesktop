#!/bin/sh
# Builds the lychee-desktop Debian package from this repository.
# Runs on Debian or Raspberry Pi OS (it needs dpkg-deb and visudo):
#
#   packaging/build.sh <version> [output folder]
#
# tools/package.sh runs this on the test Pi and fetches the result;
# GitHub Actions runs it for the package repository.
set -eu
umask 022

version="${1:?Usage: $0 <version> [output folder]}"
out="${2:-.}"
src="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
root="$work/root"
share="$root/usr/share/lychee"

# The shell, themes, apps and session settings
mkdir -p "$share"
for dir in shell session themes branding apps; do
    cp -R "$src/$dir" "$share/$dir"
done
find "$share" \( -name '__pycache__' -o -name '*.pyc' -o -name '.DS_Store' \) -prune -exec rm -rf {} +
rm -f "$share"/session/*.sudoers

# Commands for everyone
install -D -m 755 "$src/session/lychee-session" "$root/usr/bin/lychee-session"
install -D -m 755 "$src/session/lychee-switch" "$root/usr/bin/lychee-switch"

# Helpers that run as root, only through the sudo rules below
for helper in lychee-login-choice lychee-access lychee-time lychee-interface; do
    install -D -m 755 "$src/session/$helper" "$root/usr/libexec/lychee/$helper"
done
mkdir -p "$root/etc/sudoers.d"
{
    echo "# Lychee Desktop: what members of the sudo group may do without a password."
    for rules in "$src"/session/*.sudoers; do grep -v '^#' "$rules"; done
} > "$root/etc/sudoers.d/lychee-desktop"
chmod 440 "$root/etc/sudoers.d/lychee-desktop"
if [ "$(id -u)" = 0 ]; then visudo -c -q -f "$root/etc/sudoers.d/lychee-desktop"; else sudo -n visudo -c -q -f "$root/etc/sudoers.d/lychee-desktop"; fi

# Login screen, menu, icons ("lycheeos" is the session's name for the login screen)
install -D -m 644 "$src/session/lycheeos.desktop" "$root/usr/share/wayland-sessions/lycheeos.desktop"
install -D -m 644 "$src/session/lychee-switch.desktop" "$root/usr/share/applications/lychee-switch.desktop"
install -D -m 644 "$src/branding/lycheeos.svg" "$root/usr/share/icons/hicolor/scalable/apps/lycheeos.svg"
for app in "$src"/apps/*/lychee-*.desktop; do
    dir="/usr/share/lychee/apps/$(basename "$(dirname "$app")")"
    sed "s|@DIR@|$dir|g" "$app" > "$root/usr/share/applications/$(basename "$app")"
done

# Where updates come from, and the key they are signed with
install -D -m 644 "$src/packaging/lychee.sources" "$root/etc/apt/sources.list.d/lychee.sources"
install -D -m 644 "$src/packaging/lychee-archive-keyring.asc" "$root/usr/share/keyrings/lychee-archive-keyring.asc"

# In the Raspberry Pi desktop: its own app theme back at login (safety net)
install -D -m 644 "$src/session/lychee-pi-theme.desktop" "$root/etc/xdg/autostart/lychee-pi-theme.desktop"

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

# Package information, and scripts that clean up after older versions
mkdir -p "$root/DEBIAN"
size=$(du -sk --exclude=DEBIAN "$root" | cut -f1)
sed "s/@VERSION@/$version/; s/@SIZE@/$size/" "$src/packaging/control.in" > "$root/DEBIAN/control"
(cd "$root" && find etc -type f | sed 's|^|/|') > "$root/DEBIAN/conffiles"
for script in preinst postinst postrm; do
    install -m 755 "$src/packaging/maintscript" "$root/DEBIAN/$script"
done

mkdir -p "$out"
dpkg-deb --root-owner-group -Zxz --build "$root" "$out/lychee-desktop_${version}_all.deb" >/dev/null
echo "$out/lychee-desktop_${version}_all.deb"

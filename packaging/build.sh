#!/bin/sh
# Builds the Debian packages of Lychee Desktop from this repository: lychee-desktop, lychee-pi
# (what only a Raspberry Pi needs, see pi.files), lychee-apps (the basic apps) and one for
# every app of our own that you can remove (app-<folder in apps>.control.in).
# Runs on Debian or Raspberry Pi OS (it needs dpkg-deb and visudo):
#
#   packaging/build.sh <version> [output folder]
#
# The version comes from packaging/version.sh: the same for the same commit.
#
# It prints the path of lychee-desktop; the others are put next to it with the
# same version.
#
# tools/package.sh runs this on the test Pi and fetches the result;
# GitHub Actions runs it for the package repository.
set -eu
umask 022

version="${1:?Usage: $0 <version> [output folder]}"
# A release candidate, 1.0.0-rc.1~<time>, becomes 1.0.0~~rc1~<time>: for apt that is
# newer than 0.17.0 and older than 1.0.0~<time>, so the full release is an update to it
# (with one ~ the candidate would be the newer one).
version="$(printf '%s\n' "$version" | sed -E 's/-rc\.([0-9]+)/~~rc\1/')"
out="${2:-.}"
src="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
root="$work/root"
pi="$work/pi"
pi_files="$(grep -v '^#' "$src/packaging/pi.files")"
share="$root/usr/share/lychee"

# The shell, themes, apps and session settings
mkdir -p "$share"
for dir in shell session themes branding apps; do
    cp -R "$src/$dir" "$share/$dir"
done
find "$share" \( -name '__pycache__' -o -name '*.pyc' -o -name '.DS_Store' \) -prune -exec rm -rf {} +
rm -f "$share"/session/*.sudoers "$share"/session/*.pam

# The session, started by the login screen
install -D -m 755 "$src/session/lychee-session" "$root/usr/bin/lychee-session"

# Helpers that run as root, only through the sudo rules below (by systemd: lychee-vnc-follow as vnc, lychee-sound-wait as yourself)
for helper in lychee-access lychee-time lychee-interface lychee-system lychee-packages lychee-printers lychee-users lychee-share lychee-firewall lychee-vpn lychee-backup lychee-boot lychee-bootconfig lychee-advanced lychee-copy lychee-setup lychee-wifi-join lychee-usb lychee-firstnet lychee-keys lychee-vnc-follow lychee-sound-wait; do
    install -D -m 755 "$src/session/$helper" "$root/usr/libexec/lychee/$helper"
done
sudo_rules() {   # sudo_rules <file> <package's name> <sudoers of the helpers…>
    file="$1"; name="$2"; shift 2
    mkdir -p "$(dirname "$file")"
    {
        echo "# $name: what members of the sudo group may do without a password."
        for rules in "$@"; do grep -v '^#' "$rules"; done
    } > "$file"
    chmod 440 "$file"
    PATH="$PATH:/usr/sbin" visudo -c -q -f "$file"   # checking a file needs no root
}
shared_rules="" pi_rules=""
for rules in "$src"/session/*.sudoers; do
    if printf '%s\n' "$pi_files" | grep -qx "session/$(basename "$rules" .sudoers)"; then
        pi_rules="$pi_rules $rules"
    else
        shared_rules="$shared_rules $rules"
    fi
done
# shellcheck disable=SC2086   # a list of files
sudo_rules "$root/etc/sudoers.d/lychee-desktop" "Lychee Desktop" $shared_rules
# shellcheck disable=SC2086
sudo_rules "$pi/etc/sudoers.d/lychee-pi" "Lychee Desktop on a Raspberry Pi" $pi_rules

# A network for Setup on a Pi without a cable (turned on in the Lychee image only)
install -D -m 644 "$src/session/lychee-firstnet.service" "$root/usr/lib/systemd/system/lychee-firstnet.service"
rm -f "$share/session/lychee-firstnet.service"

# VNC shows who is at the screen: it runs whenever wayvnc does
install -D -m 644 "$src/session/lychee-vnc-follow.service" "$root/usr/lib/systemd/system/lychee-vnc-follow.service"
mkdir -p "$root/usr/lib/systemd/system/wayvnc.service.wants"
ln -s ../lychee-vnc-follow.service "$root/usr/lib/systemd/system/wayvnc.service.wants/lychee-vnc-follow.service"
rm -f "$share/session/lychee-vnc-follow.service"

# Slow keys (Settings → Accessibility turns it on)
install -D -m 644 "$src/session/lychee-slowkeys.service" "$root/usr/lib/systemd/system/lychee-slowkeys.service"
rm -f "$share/session/lychee-slowkeys.service"

# The firewall (Settings → Firewall turns it on)
for unit in lychee-firewall.service lychee-firewall-changed.service lychee-firewall-update.service lychee-firewall-changed.path; do
    install -D -m 644 "$src/session/$unit" "$root/usr/lib/systemd/system/$unit"
    rm -f "$share/session/$unit"
done

# Mail and others find the keyring at someone's first login too
install -D -m 644 "$src/session/lychee-keyring.conf" "$root/usr/lib/systemd/user/gnome-keyring-daemon.service.d/lychee.conf"
rm -f "$share/session/lychee-keyring.conf"

# Sound with several people on one Pi
install -D -m 644 "$src/session/lychee-sound.conf" "$root/usr/lib/systemd/user/wireplumber.service.d/lychee-sound.conf"
install -D -m 644 "$src/session/lychee-wireplumber.conf" "$root/usr/share/wireplumber/wireplumber.conf.d/60-lychee.conf"
rm -f "$share/session/lychee-sound.conf" "$share/session/lychee-wireplumber.conf"

# Restarting does not wait for programs that hang while they stop
for unit in mpris-proxy xdg-document-portal; do
    install -D -m 644 "$src/session/lychee-stop.conf" "$root/usr/lib/systemd/user/$unit.service.d/lychee-stop.conf"
done
install -D -m 644 "$src/session/lychee-stop-printers.conf" "$root/usr/lib/systemd/system/cups-browsed.service.d/lychee-stop.conf"
rm -f "$share/session/lychee-stop.conf" "$share/session/lychee-stop-printers.conf"

# Automatic updates (Market, Updates turns them on)
for unit in lychee-update.service lychee-update.timer; do
    install -D -m 644 "$src/session/$unit" "$root/usr/lib/systemd/system/$unit"
    rm -f "$share/session/$unit"
done

# Login screen (or Setup on the first start of an image), menu, icons
install -D -m 644 "$src/session/lychee.desktop" "$root/usr/share/wayland-sessions/lychee.desktop"
install -D -m 644 "$src/session/lychee-greeter.desktop" "$root/usr/share/xgreeters/lychee-greeter.desktop"
# How the lock screen checks your password
install -D -m 644 "$src/session/lychee-lock.pam" "$root/etc/pam.d/lychee-lock"
install -D -m 644 "$src/branding/lychee.svg" "$root/usr/share/icons/hicolor/scalable/apps/lychee.svg"
mkdir -p "$root/usr/share/applications"
for app in "$src"/apps/*/lychee-*.desktop; do
    dir="/usr/share/lychee/apps/$(basename "$(dirname "$app")")"
    sed "s|@DIR@|$dir|g" "$app" > "$root/usr/share/applications/$(basename "$app")"
done

# Files (Nemo): how it looks and works in Lychee until you choose otherwise, and what opens folders and package files
install -D -m 644 "$src/session/lychee-files.gschema.override" "$root/usr/share/glib-2.0/schemas/50_lychee-desktop.gschema.override"
# The same for Mail, in a file of its own: without Mail only this one is left out
install -D -m 644 "$src/session/lychee-mail.gschema.override" "$root/usr/share/glib-2.0/schemas/51_lychee-mail.gschema.override"
install -D -m 644 "$src/session/lychee-mimeapps.list" "$root/usr/share/applications/lychee-mimeapps.list"
install -D -m 644 "$src/session/lychee-mime.xml" "$root/usr/share/mime/packages/lychee-desktop.xml"
rm -f "$share/session/lychee-files.gschema.override" "$share/session/lychee-mail.gschema.override" "$share/session/lychee-mimeapps.list" "$share/session/lychee-mime.xml"

# Where updates come from, and the key they are signed with
install -D -m 644 "$src/packaging/lychee.sources" "$root/etc/apt/sources.list.d/lychee.sources"
install -D -m 644 "$src/packaging/lychee-archive-keyring.asc" "$root/usr/share/keyrings/lychee-archive-keyring.asc"
# The icons of the software catalogue, for Market
install -D -m 644 "$src/packaging/apt/60lychee-app-icons" "$root/etc/apt/apt.conf.d/60lychee-app-icons"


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

# What only a Raspberry Pi needs moves to lychee-pi
move() { mkdir -p "$1/$(dirname "$2")"; mv "$root/$2" "$1/$2"; }
split() {   # split <folder of the package> <its files…>
    to="$1"; shift
    for file in "$@"; do
        move "$to" "usr/share/lychee/$file"
        case "$file" in
            session/*) move "$to" "usr/libexec/lychee/$(basename "$file")" ;;
            apps/*) for app in "$src/$file"/lychee-*.desktop; do move "$to" "usr/share/applications/$(basename "$app")"; done ;;
        esac
    done
}
# shellcheck disable=SC2086   # lists of files
split "$pi" $pi_files

# Our own apps that can be removed: a package for each folder in apps/ that has a control file here
# Market shows them, also when they are not there: it has their icons
own_apps="$(cd "$src/packaging" && ls app-*.control.in | sed 's/^app-//; s/\.control\.in$//')"
for app in $own_apps; do
    install -D -m 644 "$src/apps/$app/$app.svg" "$share/apps/market/own/$app.svg"
    split "$work/app-$app" "apps/$app"
done
# Pit Crew in the terminal
install -D -m 755 "$src/apps/assistant/pitcrew" "$work/app-assistant/usr/bin/pitcrew"
rm -f "$work/app-assistant/usr/share/lychee/apps/assistant/pitcrew"
install -D -m 644 "$root/usr/share/doc/lychee-desktop/copyright" "$pi/usr/share/doc/lychee-pi/copyright"

# Nobody but root may change what is installed
for tree in "$root" "$pi" "$work"/app-*; do
    chmod -R go-w "$tree"
    find "$tree" -type d -exec chmod 755 {} +
    [ ! -d "$tree/etc/sudoers.d" ] || chmod 440 "$tree"/etc/sudoers.d/*
done

control() {   # control <folder of the package> <its .control.in>
    mkdir -p -m 755 "$1/DEBIAN"
    # By the sizes of the files, not the blocks of this disk: for apt a package with the same version
    # and another size is another package, which it would install over the one of the image
    size=$(find "$1" -path "$1/DEBIAN" -prune -o -type f -printf '%s\n' -o -printf '1\n' | awk '{ n += int(($1 + 1023) / 1024) } END { print n }')
    sed "s/@VERSION@/$version/g; s/@SIZE@/$size/" "$src/packaging/$2" > "$1/DEBIAN/control"
}
conffiles() { (cd "$1" && find etc -type f | sed 's|^|/|') > "$1/DEBIAN/conffiles"; }
pack() { dpkg-deb --root-owner-group -Zxz --build "$1" "$out/$2_${version}_all.deb" >/dev/null; }
mkdir -p "$out"

# The desktop, with scripts that clean up after older versions
control "$root" control.in
conffiles "$root"
for script in preinst postinst postrm; do
    install -m 755 "$src/packaging/maintscript" "$root/DEBIAN/$script"
done
pack "$root" lychee-desktop

control "$pi" pi.control.in
conffiles "$pi"
pack "$pi" lychee-pi

# The metapackage of the basic apps: only its control file and the copyright
apps="$work/apps"
install -D -m 644 "$root/usr/share/doc/lychee-desktop/copyright" "$apps/usr/share/doc/lychee-apps/copyright"
find "$apps" -type d -exec chmod 755 {} +
control "$apps" apps.control.in
pack "$apps" lychee-apps

for app in $own_apps; do
    tree="$work/app-$app"
    name="$(sed -n 's/^Package: //p' "$src/packaging/app-$app.control.in")"
    install -D -m 644 "$root/usr/share/doc/lychee-desktop/copyright" "$tree/usr/share/doc/$name/copyright"
    find "$tree" -type d -exec chmod 755 {} +
    control "$tree" "app-$app.control.in"
    pack "$tree" "$name"
done
echo "$out/lychee-desktop_${version}_all.deb"

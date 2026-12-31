#!/bin/sh
# Builds the Debian package lychee-goose: goose (https://github.com/aaif-goose/goose), the
# engine of the assistant, as its makers release it, in the version of goose.json.
#
#   packaging/goose.sh version              prints the version of the package
#   packaging/goose.sh build <folder>       fetches goose, checks its SHA-256, builds
#   packaging/goose.sh empty <folder>       the package for 32-bit (armhf), which holds nothing: its makers
#                                           have no goose for it, and apt holds every update of Lychee back
#                                           while something it recommends cannot be found
#
# It has a version of its own, so an update of Lychee does not download goose again. A newer
# goose: change version, url and sha256 in goose.json, set package to 1, and run
# tools/assistant-test.sh first. Every new one adds about 40 MB to the package repository, for good.
set -eu
umask 022

here="$(cd "$(dirname "$0")" && pwd)"
value() { python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))[sys.argv[2]])' "$here/goose.json" "$1"; }
version="$(value version)-$(value package)"
case "${1:-}" in
    version) echo "$version"; exit ;;
    build) out="${2:?Usage: $0 build <folder>}" ;;
    empty)
        out="${2:?Usage: $0 empty <folder>}"; work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
        mkdir -p "$work/DEBIAN" "$out"; chmod 755 "$work"
        cat > "$work/DEBIAN/control" <<EOF
Package: lychee-goose
Version: $version
Architecture: armhf
Maintainer: Lychee Desktop <46729648+mbgroen@users.noreply.github.com>
Section: utils
Priority: optional
Homepage: https://github.com/aaif-goose/goose
Description: goose, the engine of the assistant of Lychee Desktop (not for 32-bit)
 This package holds nothing: goose is only made for 64-bit systems. Without it
 Pit Crew is not in the menu.
EOF
        dpkg-deb --root-owner-group -Znone --build "$work" "$out/lychee-goose_${version}_armhf.deb" >/dev/null
        echo "$out/lychee-goose_${version}_armhf.deb"
        exit ;;
    *) sed -n '2,15s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
curl -fsSL --retry 3 -o "$work/goose.tar.bz2" "$(value url)"
echo "$(value sha256)  $work/goose.tar.bz2" | sha256sum -c --quiet
mkdir "$work/unpacked"
tar -xjf "$work/goose.tar.bz2" -C "$work/unpacked"

root="$work/root"
install -D -m 755 "$work/unpacked/goose" "$root/usr/lib/lychee-goose/goose"
install -D -m 644 /dev/null "$root/usr/share/doc/lychee-goose/copyright"
cat > "$root/usr/share/doc/lychee-goose/copyright" <<EOF
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: goose
Source: https://github.com/aaif-goose/goose
Comment: Not changed: the program of $(value url)

Files: *
Copyright: Block, Inc. and the goose contributors
License: Apache-2.0
 On Debian systems, the full text of the Apache License, Version 2.0 can be
 found in /usr/share/common-licenses/Apache-2.0.
EOF
find "$root" -type d -exec chmod 755 {} +
mkdir "$root/DEBIAN"
cat > "$root/DEBIAN/control" <<EOF
Package: lychee-goose
Version: $version
Architecture: arm64
Maintainer: Lychee Desktop <46729648+mbgroen@users.noreply.github.com>
Section: utils
Priority: optional
Installed-Size: $(du -sk --exclude=DEBIAN "$root" | cut -f1)
Depends: libc6 (>= 2.28), libgcc-s1, libstdc++6, bubblewrap, python3
Homepage: https://github.com/aaif-goose/goose
Description: goose, the engine of the assistant of Lychee Desktop
 An open source agent that works with a language model of your choice. This is
 the program as its makers release it, in the version that Lychee Desktop was
 tested with. The assistant starts it behind a fence; it adds no command of
 its own.
EOF
mkdir -p "$out"
dpkg-deb --root-owner-group -Zxz --threads-max="$(nproc)" --build "$root" "$out/lychee-goose_${version}_arm64.deb" >/dev/null
echo "$out/lychee-goose_${version}_arm64.deb"

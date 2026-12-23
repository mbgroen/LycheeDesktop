#!/bin/sh
# Makes the pictures and fonts of the start menu and the start picture of a PC (boot/), from the
# theme Lychee, the landscape and the logo. Run it after a change of one of those, and commit
# the result: the packages take the files as they are. Uses Docker.
set -eu
cd "$(dirname "$0")/.."
docker run --rm -v "$PWD:/src" debian:trixie sh -ec '
    apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends librsvg2-bin python3 grub-common fonts-inter >/dev/null 2>&1
    python3 -B /src/installer/look.py boot /src/boot
    # Letters of the languages of Europe, and quotes and dashes
    letters="0x20-0x17f,0x370-0x4ff,0x1e00-0x1eff,0x2010-0x2026,0x20ac-0x20ac"
    inter() { find /usr/share/fonts -iname "Inter-$1.otf" -o -iname "Inter-$1.ttf" | head -n1; }
    grub-mkfont -r "$letters" -s 17 -n "Inter Regular" -o /src/boot/grub/InterRegular17.pf2 "$(inter Regular)"
    grub-mkfont -r "$letters" -s 24 -n "Inter SemiBold" -o /src/boot/grub/InterSemiBold24.pf2 "$(inter SemiBold)"
    chown -R '"$(id -u):$(id -g)"' /src/boot'
du -sh boot; ls boot/*

#!/bin/sh
# Builds the Lychee package source (an apt repository) from the packages in
# its pool, and signs it. GitHub Actions runs this; it also works on a Pi.
#
#   packaging/repository.sh <folder>
#
# <folder>/apt/pool/main/l/lychee-desktop/ holds the .deb files. The signing key
# must be in gpg (GNUPGHOME). Afterwards <folder> can be put online as it is:
#   <folder>/install.sh                         one-line installer
#   <folder>/apt/dists/trixie/InRelease         what apt reads first
#   <folder>/apt/lychee-archive-keyring.asc     the public key
set -eu

here="$(cd "$(dirname "$0")" && pwd)"
site="$(cd "${1:?Usage: $0 <folder>}" && pwd)"
apt="$site/apt"
suite=trixie
archs="arm64 armhf amd64"

[ -d "$apt/pool" ] || { echo "No packages in $apt/pool" >&2; exit 1; }
cd "$apt"
rm -rf "dists/$suite"
for arch in $archs; do
    mkdir -p "dists/$suite/main/binary-$arch"
    # The packages are for every architecture, but a PC must not see lychee-pi and a Pi not
    # lychee-pc: then apt can never choose the wrong one for lychee-desktop
    [ "$arch" = amd64 ] && other=lychee-pi || other=lychee-pc
    apt-ftparchive --arch "$arch" packages pool |
        awk -v RS= -v ORS='\n\n' -v other="Package: $other" '{ split($0, line, "\n") } line[1] != other' \
        > "dists/$suite/main/binary-$arch/Packages"
    gzip -9kf "dists/$suite/main/binary-$arch/Packages"
done
apt-ftparchive \
    -o APT::FTPArchive::Release::Origin="Lychee Desktop" \
    -o APT::FTPArchive::Release::Label="Lychee Desktop" \
    -o APT::FTPArchive::Release::Suite="$suite" \
    -o APT::FTPArchive::Release::Codename="$suite" \
    -o APT::FTPArchive::Release::Architectures="$archs" \
    -o APT::FTPArchive::Release::Components=main \
    -o APT::FTPArchive::Release::Description="Lychee Desktop for Raspberry Pi OS and Debian" \
    release "dists/$suite" > "dists/$suite/Release.new"
mv "dists/$suite/Release.new" "dists/$suite/Release"
gpg --batch --yes --clearsign -o "dists/$suite/InRelease" "dists/$suite/Release"
gpg --batch --yes --armor --detach-sign -o "dists/$suite/Release.gpg" "dists/$suite/Release"

# What the installer downloads: the same files the package installs
cp "$here/lychee-archive-keyring.asc" "$here/lychee.sources" "$apt/"
cp "$here/install.sh" "$site/install.sh"
rm -f "$site/installeer.sh"   # older name
touch "$site/.nojekyll"
echo "Package repository ready: $(grep -c '^Package:' "dists/$suite/main/binary-arm64/Packages") package version(s)"

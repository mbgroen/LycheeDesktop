#!/bin/sh
# Builds the Lychee package source (an apt repository) from the packages in
# its pool, and signs it. GitHub Actions runs this; it also works on a Pi.
#
#   packaging/pakketbron.sh <map>
#
# <map>/apt/pool/main/l/lychee-desktop/ holds the .deb files. The signing key
# must be in gpg (GNUPGHOME). Afterwards <map> can be put online as it is:
#   <map>/installeer.sh                      one-line installer
#   <map>/apt/dists/trixie/InRelease         what apt reads first
#   <map>/apt/lychee-archive-keyring.asc     the public key
set -eu

bron="$(cd "$(dirname "$0")" && pwd)"
site="$(cd "${1:?Gebruik: $0 <map>}" && pwd)"
apt="$site/apt"
suite=trixie
archs="arm64 armhf"

[ -d "$apt/pool" ] || { echo "Geen pakketten in $apt/pool" >&2; exit 1; }
cd "$apt"
rm -rf "dists/$suite"
for arch in $archs; do
    mkdir -p "dists/$suite/main/binary-$arch"
    apt-ftparchive --arch "$arch" packages pool > "dists/$suite/main/binary-$arch/Packages"
    gzip -9kf "dists/$suite/main/binary-$arch/Packages"
done
apt-ftparchive \
    -o APT::FTPArchive::Release::Origin="Lychee Desktop" \
    -o APT::FTPArchive::Release::Label="Lychee Desktop" \
    -o APT::FTPArchive::Release::Suite="$suite" \
    -o APT::FTPArchive::Release::Codename="$suite" \
    -o APT::FTPArchive::Release::Architectures="$archs" \
    -o APT::FTPArchive::Release::Components=main \
    -o APT::FTPArchive::Release::Description="Lychee Desktop voor Raspberry Pi OS" \
    release "dists/$suite" > "dists/$suite/Release.nieuw"
mv "dists/$suite/Release.nieuw" "dists/$suite/Release"
gpg --batch --yes --clearsign -o "dists/$suite/InRelease" "dists/$suite/Release"
gpg --batch --yes --armor --detach-sign -o "dists/$suite/Release.gpg" "dists/$suite/Release"

# What the installer downloads: the same files the package installs
cp "$bron/lychee-archive-keyring.asc" "$bron/lychee.sources" "$apt/"
cp "$bron/installeer.sh" "$site/installeer.sh"
touch "$site/.nojekyll"
echo "Pakketbron klaar: $(grep -c '^Package:' "dists/$suite/main/binary-arm64/Packages") pakket(ten)"

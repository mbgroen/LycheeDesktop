#!/bin/sh
# Puts the packages of the latest Phosphor release (github.com/mbgroen/Phosphor, a
# recommended app in Market) in the pool of the package source. Nothing is taken
# unless the release's checksums are signed with Phosphor's release key and the
# downloads match them. GitHub Actions runs this before packaging/repository.sh.
#
#   packaging/phosphor.sh <folder>      the folder of the package source (gh-pages)
#
# Prints "new" on the last line when a version was added, "same" when not.
set -eu

site="${1:?Usage: $0 <folder>}"
pool="$site/apt/pool/main/p/phosphor"
from="${PHOSPHOR_FROM:-https://github.com/mbgroen/Phosphor/releases/latest/download}"
# The public half of Phosphor's release key (kReleaseKey in its src/core/Updater.cpp), Ed25519
key=c0b896f2797e20da73afbd04317a2277f93c5eee81486f0be36cf8e41c4533e6

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
get() { curl -fsSL --retry 3 "$from/$1" -o "$tmp/$1"; }

get SHA256SUMS.txt
get SHA256SUMS.txt.sig
# The twelve bytes before an Ed25519 key that make it a public key file
for byte in $(echo "302a300506032b6570032100$key" | sed 's/../& /g'); do
    printf "\\$(printf %o "0x$byte")"
done > "$tmp/key.der"
openssl pkeyutl -verify -rawin -pubin -keyform DER -inkey "$tmp/key.der" \
    -in "$tmp/SHA256SUMS.txt" -sigfile "$tmp/SHA256SUMS.txt.sig" >/dev/null ||
    { echo "Phosphor: the signature of the checksums is wrong" >&2; exit 1; }

state=same
for arch in arm64 amd64; do
    name="$(awk -v end="_$arch.deb" '$2 ~ "^phosphor_[0-9][0-9.]*" end "$" { print $2 }' "$tmp/SHA256SUMS.txt")"
    [ -n "$name" ] || { echo "Phosphor: the release has no package for $arch" >&2; exit 1; }
    [ -f "$pool/$name" ] && continue
    get "$name"
    (cd "$tmp" && grep "  $name\$" SHA256SUMS.txt | sha256sum -c --quiet) ||
        { echo "Phosphor: $name does not match its checksum" >&2; exit 1; }
    state=new
done

# Only now, with both checked, into the pool; the last 3 versions stay
mkdir -p "$pool"
for file in "$tmp"/*.deb; do
    [ -f "$file" ] && cp "$file" "$pool/"
done
for arch in arm64 amd64; do
    ls -1 "$pool"/phosphor_*_"$arch".deb | sort -V | head -n -3 | xargs -r rm -f
done
echo "$state"

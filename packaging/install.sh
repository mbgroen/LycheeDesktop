#!/bin/sh
# Installs Lychee Desktop on Raspberry Pi OS (trixie), next to the
# Raspberry Pi desktop.
#
#   curl -fsSL https://mbgroen.github.io/LycheeDesktop/install.sh | sudo sh
#   sudo sh install.sh lychee-desktop_<version>_all.deb     (a package you have)
#
# It asks whether the Pi should start in Lychee Desktop from now on. To answer
# beforehand (for scripts and images), add --default or --no-default:
#   curl -fsSL https://mbgroen.github.io/LycheeDesktop/install.sh | sudo sh -s -- --default
#
# Adds two package sources: Lychee's own, for updates through apt, and
# Debian's trixie-backports, for Quickshell. Nothing else comes from backports.
set -eu

web=https://mbgroen.github.io/LycheeDesktop/apt
deb=""
default=ask
for arg in "$@"; do
    case "$arg" in
        --default) default=yes ;;
        --no-default) default=no ;;
        -*) echo "Unknown option: $arg" >&2; exit 1 ;;
        *) deb="$arg" ;;
    esac
done
[ "$(id -u)" = 0 ] || { echo "Run this with sudo." >&2; exit 1; }
if [ -n "$deb" ]; then
    [ -f "$deb" ] || { echo "Package not found: $deb" >&2; exit 1; }
    case "$deb" in /*) ;; *) deb="./$deb" ;; esac
fi

. /etc/os-release
[ "${VERSION_CODENAME:-}" = trixie ] || { echo "Lychee Desktop needs Raspberry Pi OS trixie; this is ${PRETTY_NAME:-unknown}." >&2; exit 1; }

if ! grep -rqs "trixie-backports" /etc/apt/sources.list /etc/apt/sources.list.d/; then
    echo "Adding Debian trixie-backports (for Quickshell)…"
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
    echo "Adding the Lychee Desktop package repository…"
    tmp=$(mktemp -d)
    curl -fsSL "$web/lychee-archive-keyring.asc" -o "$tmp/key.asc"
    curl -fsSL "$web/lychee.sources" -o "$tmp/lychee.sources"
    grep -q "BEGIN PGP PUBLIC KEY BLOCK" "$tmp/key.asc" || { echo "The key of the package repository is not right." >&2; exit 1; }
    install -D -m 644 "$tmp/key.asc" /usr/share/keyrings/lychee-archive-keyring.asc
    install -m 644 "$tmp/lychee.sources" /etc/apt/sources.list.d/lychee.sources
    rm -rf "$tmp"
fi

apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y "${deb:-lychee-desktop}"

# Start in Lychee Desktop from now on? With "curl | sh" the answer comes from
# the terminal, not from the pipe.
if [ "$default" = ask ]; then
    default=no
    if (: </dev/tty) 2>/dev/null; then
        printf "\nStart the Pi in Lychee Desktop from now on? [Y/n] " >/dev/tty
        read -r answer </dev/tty || answer=n
        case "$answer" in [Nn]*) ;; *) default=yes ;; esac
    fi
fi
if [ "$default" = yes ]; then
    /usr/libexec/lychee/lychee-login-choice lychee
fi

echo
if [ "$default" = yes ]; then
    echo "Lychee Desktop is installed and starts the next time you log in."
    echo "Back to the Raspberry Pi desktop: quick panel → Pi desktop."
else
    echo "Lychee Desktop is installed. Choose it on the login screen,"
    echo "or in the menu: Preferences → Switch to Lychee Desktop."
fi
echo "Updates come with: sudo apt update && sudo apt upgrade"

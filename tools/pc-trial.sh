#!/usr/bin/env bash
# Puts Lychee on a test PC with a bare Debian 13 (backlog PC1), with packages from Debian
# only. The PC is the one in tools/pc.env; what needs sudo is left for you to run.
#
#   tools/pc-trial.sh           build a trial package on the PC and show the commands
#   tools/pc-trial.sh reached   follow the network switch and say that the PC is reachable
#
# The trial package is lychee-desktop with the packages of tools/pc-trial/replacements in
# place of those of Raspberry Pi OS, and without our package source (no amd64 there yet).
set -euo pipefail
ON=pc
. "$(dirname "$0")/lib.sh"

if [ "${1:-}" = reached ]; then
    # Logging in over the new connection is the proof; said until both checks are over
    for _ in $(seq 170); do
        now="$(pi 'nmcli -g DEVICE,TYPE,STATE device | grep ":wifi:"; systemctl is-enabled lychee-net-switch 2>&1; systemctl is-active NetworkManager' 2>/dev/null | tr '\n' ' ')" || now=""
        case "$now" in
            *:wifi:connected*" enabled "*) pi 'touch /tmp/lychee-net-ok' || true; echo "$(date +%T) reached over NetworkManager" ;;
            *:wifi:connected*" disabled "*) echo "Done: the Wi-Fi is with NetworkManager for good."; exit 0 ;;
            *:wifi:unmanaged*" disabled "*) echo "It went back to ifupdown." >&2; exit 1 ;;
            *) echo "$(date +%T) ${now:-not reachable}" ;;
        esac
        sleep 7
    done
    echo "No answer in 20 minutes." >&2; exit 1
fi

version="$(cat "$REPO_DIR/packaging/VERSION")~trial$(date -u +%Y%m%d%H%M)"
pi 'rm -rf ~/lychee-trial && mkdir -p ~/lychee-trial/src ~/lychee-trial/out'
# With tar: a bare Debian has no rsync yet
COPYFILE_DISABLE=1 tar -C "$REPO_DIR" --no-xattrs --exclude __pycache__ -czf - shell session themes branding apps packaging | pi 'tar -C lychee-trial/src -xzf -'
COPYFILE_DISABLE=1 tar -C "$TOOLS_DIR/pc-trial" --no-xattrs -czf - . | pi 'tar -C lychee-trial -xzf -'
pi "bash -s" <<EOF
set -euo pipefail
cd ~/lychee-trial
deb=\$(sh src/packaging/build.sh '$version' out)
dpkg-deb -R "\$deb" pkg
instead=\$(grep -v '^#' replacements | grep . | sed 's/\$/,/' | tr '\n' ' ')
sed -i -E "s/^Depends: .*/Depends: \$instead/; /^ (rpd-common|pixtrix-theme|pixtrix-icons|rpd-wallpaper),\$/d
    /^ gir1.2-lightdm-1,\$/{s/,//}; /^ rpd-wallpaper-trixie\$/d" pkg/DEBIAN/control
rm -f pkg/etc/apt/sources.list.d/lychee.sources
sed -i '/lychee.sources/d' pkg/DEBIAN/conffiles
dpkg-deb --root-owner-group -Zxz --build pkg lychee-trial.deb >/dev/null
rm -rf pkg out src
dpkg-deb -f lychee-trial.deb Version
EOF
echo "Now, on the PC (ssh -t … $PI), one after the other:"
echo "  sudo sh lychee-trial/on-pc.sh install \$HOME/lychee-trial/lychee-trial.deb \$USER"
echo "  sudo sh lychee-trial/on-pc.sh vnc \$USER   (when you want VNC)"
echo "  sudo sh lychee-trial/on-pc.sh network      and here at once: tools/pc-trial.sh reached"

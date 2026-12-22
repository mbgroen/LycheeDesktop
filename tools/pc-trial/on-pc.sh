#!/bin/sh
# Runs on the PC, with sudo; put there by tools/pc-trial.sh.
#   sh on-pc.sh install PACKAGE USER    Lychee from a trial package, starting by itself for USER
#   sh on-pc.sh vnc USER                VNC to the screen of USER, with that user's own password
#   sh on-pc.sh network                 Wi-Fi from ifupdown to NetworkManager, with a way back
set -eu
[ "$(id -u)" = 0 ] || { echo "Run this with sudo." >&2; exit 1; }
here="$(cd "$(dirname "$0")" && pwd)"

case "${1:-}" in
install)
    deb="$2"; user="$3"
    id "$user" >/dev/null
    [ -e /proc/device-tree/model ] && { echo "This is not a PC." >&2; exit 1; }
    if ! grep -rqs trixie-backports /etc/apt/sources.list /etc/apt/sources.list.d/; then
        echo "Adding Debian's trixie-backports (for Quickshell)…"
        printf '%s\n' "Types: deb" "URIs: http://deb.debian.org/debian/" "Suites: trixie-backports" \
            "Components: main" "Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp" \
            > /etc/apt/sources.list.d/debian-backports.sources
    fi
    apt-get update -qq
    echo "Installing Lychee and about 750 packages of Debian. This takes a while…"
    DEBIAN_FRONTEND=noninteractive apt-get install -y -o Dpkg::Use-Pty=0 "$deb" wtype mesa-utils gir1.2-atspi-2.0 \
        > /var/log/lychee-trial-install.log 2>&1 ||
        { tail -n 25 /var/log/lychee-trial-install.log; echo "Installing failed." >&2; exit 1; }
    apt-get update -qq      # again: the list of apps for Market comes once appstream is there
    # Nobody sits at this computer: log in by itself
    mkdir -p /etc/lightdm/lightdm.conf.d
    printf '%s\n' "[Seat:*]" "autologin-user=$user" "autologin-session=lychee" "user-session=lychee" \
        "greeter-session=lychee-greeter" > /etc/lightdm/lightdm.conf.d/50-lychee-trial.conf
    systemctl restart lightdm
    echo "Installed. Lychee starts on the laptop's own screen now."
    ;;
vnc)
    user="$2"
    group="$(id -gn "$user")"
    install -d /etc/wayvnc
    cd /etc/wayvnc
    printf '%s\n' use_relative_paths=true address=:: enable_auth=true enable_pam=true private_key_file=tls_key.pem \
        certificate_file=tls_cert.pem rsa_private_key_file=rsa_key.pem > config
    (umask 077
    [ -f rsa_key.pem ] || { ssh-keygen -q -m pem -f rsa_key.pem -t rsa -N "" && rm -f rsa_key.pem.pub; }
    [ -f tls_cert.pem ] || openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:secp384r1 -sha384 -days 3650 \
        -nodes -keyout tls_key.pem -out tls_cert.pem -subj "/CN=$(cat /etc/hostname)" 2>/dev/null)
    chown "root:$group" ./*.pem
    chmod 640 ./*.pem
    install -m 644 "$here/wayvnc.pam" /etc/pam.d/wayvnc
    sed "s/@USER@/$user/" "$here/wayvnc.service" > /etc/systemd/system/wayvnc.service
    systemctl daemon-reload
    systemctl enable -q wayvnc.service
    systemctl restart wayvnc.service
    sleep 3
    systemctl is-active wayvnc.service && echo "VNC is on: log in as $user with the password of this laptop."
    ;;
network)
    command -v nmcli >/dev/null || { echo "Run the install step first." >&2; exit 1; }
    install -m 755 "$here/net-switch" /usr/local/sbin/lychee-net-switch
    install -m 644 "$here/lychee-net-switch.service" /etc/systemd/system/
    systemctl daemon-reload
    /usr/local/sbin/lychee-net-switch prepare
    systemctl enable -q lychee-net-switch.service
    echo "The Wi-Fi switches in 5 seconds; this connection may stop. Claude takes it from here."
    systemd-run -q --on-active=5 systemctl start lychee-net-switch.service
    ;;
*) echo "usage: on-pc.sh install PACKAGE USER | vnc USER | network" >&2; exit 2 ;;
esac

#!/bin/sh
# Runs on the PC, with sudo; put there by tools/pc-vnc.sh.
#   sh on-pc.sh USER      VNC to the screen of USER, with that user's own password
set -eu
[ "$(id -u)" = 0 ] || { echo "Run this with sudo." >&2; exit 1; }
here="$(cd "$(dirname "$0")" && pwd)"
user="$1"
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
systemctl is-active wayvnc.service && echo "VNC is on: log in as $user with the password of this computer."

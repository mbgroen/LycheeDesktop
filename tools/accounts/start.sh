#!/bin/sh
# Root's part of tools/accounts-test.sh in the container: a pretend internet with pretend providers.
set -e
here=/src/tools/accounts
# A network without anything behind it: programs think they are online, and nothing can really leave
ip link add out type dummy; ip addr add 10.99.0.2/24 dev out; ip link set out up; ip route add default via 10.99.0.1
echo "nameserver 127.0.0.1" > /etc/resolv.conf       # nobody there: an unknown name is unknown at once
names="autoconfig.example.test imap.example.test smtp.example.test calendar.example.test cloud.example.test autoconfig.thunderbird.net
  imap.mail.me.com smtp.mail.me.com caldav.icloud.com imap.guess.test smtp.guess.test plain.example.test
  accounts.google.com oauth2.googleapis.com www.googleapis.com"
for n in $names badcert.example.test; do echo "127.0.0.1 $n" >> /etc/hosts; done
mkdir -p /run/pretend && cd /run/pretend
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -keyout ca.key -out ca.crt -days 2 -subj "/CN=Pretend CA" -addext "keyUsage=critical,keyCertSign,cRLSign" 2>/dev/null
openssl req -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -keyout key.pem -out req.pem -subj "/CN=pretend" 2>/dev/null
printf 'subjectAltName=%s\n' "$(for n in $names; do printf 'DNS:%s,' "$n"; done | sed 's/,$//')" > ext
openssl x509 -req -in req.pem -CA ca.crt -CAkey ca.key -CAcreateserial -days 2 -extfile ext -out cert.pem 2>/dev/null
cp ca.crt /usr/local/share/ca-certificates/pretend.crt && update-ca-certificates >/dev/null 2>&1

groupadd -f vmail; id vmail >/dev/null 2>&1 || useradd -g vmail -d /run/pretend/mail vmail
mkdir -p mail; chown vmail mail
cat > dovecot.conf <<C
dovecot_config_version = 2.4.1
dovecot_storage_version = 2.4.1
protocols {
  imap = yes
}
base_dir = /run/pretend/dovecot
log_path = /run/pretend/dovecot.log
auth_mechanisms = plain login
mail_driver = maildir
mail_path = /run/pretend/mail/%{user}
ssl = required
# No waiting after a wrong password: the test gives many
auth_failure_delay = 0
service anvil {
  unix_listener anvil-auth-penalty {
    mode = 00
  }
}
ssl_server_cert_file = /run/pretend/cert.pem
ssl_server_key_file = /run/pretend/key.pem
passdb passwd-file {
  passwd_file_path = /run/pretend/people
}
userdb static {
  fields {
    uid = vmail
    gid = vmail
    home = /run/pretend/mail/%{user}
  }
}
namespace inbox {
  inbox = yes
  mailbox Sent {
    auto = subscribe
    special_use = \\Sent
  }
}
C
# The name that iCloud wants is only the part before the @
printf '%s\n' 'anna@example.test:{PLAIN}pass wörd 1' 'bea:{PLAIN}abcd-efgh' 'anna@guess.test:{PLAIN}guess1' 'nomail@example.test:{PLAIN}x' > people
for box in anna@example.test bea; do
    mkdir -p "mail/$box/new" "mail/$box/cur" "mail/$box/tmp"
    printf 'From: Carl <carl@example.test>\nTo: %s\nSubject: Hello from the pretend server\nDate: Tue, 29 Dec 2026 10:00:00 +0000\nMessage-ID: <1@example.test>\n\nIt works.\n' "$box" > "mail/$box/new/1.a.b"
done
chown -R vmail:vmail mail
dovecot -c /run/pretend/dovecot.conf
python3 -B $here/servers.py > servers.log 2>&1 &
for _ in $(seq 50); do [ -e ready ] && exit 0; sleep 0.2; done
cat servers.log; exit 1

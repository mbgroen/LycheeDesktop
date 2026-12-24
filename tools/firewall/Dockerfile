# The two computers of tools/firewall-test.sh: Debian 13 with systemd, SSH and Samba.
FROM debian:trixie
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    systemd systemd-sysv nftables iptables openssh-server openssl samba sudo python3 iputils-ping \
 && systemctl disable ssh smbd nmbd nftables && systemctl mask samba-ad-dc \
 && useradd -m -s /bin/bash -G sudo tester && useradd -m -s /bin/bash nobodyspecial
CMD ["/lib/systemd/systemd"]

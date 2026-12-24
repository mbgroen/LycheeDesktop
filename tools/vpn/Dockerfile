# The two computers of tools/vpn-test.sh: Debian 13 with systemd, NetworkManager and OpenVPN.
FROM debian:trixie
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    systemd systemd-sysv dbus polkitd sudo nftables iproute2 iputils-ping openssl openssh-server python3 python3-gi \
    network-manager network-manager-openvpn openvpn wireguard-tools dnsmasq-base \
    python3-pyside6.qtquick python3-pyside6.qtqml python3-pyside6.qtgui python3-pyside6.qtquickcontrols2 \
    qml6-module-qtquick-controls qml6-module-qtquick-templates qml6-module-qtquick-window qml6-module-qtquick-shapes \
    qml6-module-qtquick-effects qml6-module-qtquick-layouts \
 && systemctl disable ssh nftables NetworkManager-wait-online && systemctl mask wpa_supplicant ModemManager openvpn \
 && useradd -m -s /bin/bash -G sudo tester && useradd -m -s /bin/bash nobodyspecial
CMD ["/lib/systemd/systemd"]

# The computer of tools/accounts-test.sh: Debian 13 with the real Mail, Calendar and GNOME Online Accounts,
# and pretend providers. The certificates are made during the test.
FROM debian:trixie
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    geary gnome-calendar gnome-online-accounts gnome-keyring dbus dbus-user-session labwc wtype grim xdg-utils ca-certificates openssl iproute2 procps \
    dovecot-imapd radicale python3-aiosmtpd python3-gi gir1.2-edataserver-1.2 gir1.2-ecal-2.0 gir1.2-atspi-2.0 at-spi2-core fonts-inter fonts-dejavu-core \
    qt6-wayland qt6-svg-plugins python3-pyside6.qtquick python3-pyside6.qtqml python3-pyside6.qtgui python3-pyside6.qtquickcontrols2 \
    qml6-module-qtquick-controls qml6-module-qtquick-templates qml6-module-qtquick-window qml6-module-qtquick-shapes \
    qml6-module-qtquick-effects qml6-module-qtquick-layouts
# On every Lychee: they come with other parts
RUN apt-get install -y --no-install-recommends libglib2.0-bin desktop-file-utils wlr-randr evolution-data-server && useradd -m -s /bin/bash tester
# The theme of Raspberry Pi OS, which the app theme of Lychee is built on (only its files; without it: Adwaita)
ADD --checksum=sha256:9f31eb49729adf946608db46a825f8a542522bb39715db45700d4d66c2ed80d5 http://archive.raspberrypi.com/debian/pool/main/p/pixtrix-theme/pixtrix-theme_0.7_arm64.deb /tmp/theme.deb
RUN dpkg-deb -x /tmp/theme.deb / && rm /tmp/theme.deb
# The icons in the pictures of Mail
RUN apt-get install -y --no-install-recommends librsvg2-common adwaita-icon-theme
CMD ["sleep", "infinity"]

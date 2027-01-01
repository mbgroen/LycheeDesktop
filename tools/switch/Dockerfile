# The system of tools/switch-test.sh: Debian 13 with the login system, labwc and VNC of Raspberry Pi OS and
# a kernel, to start in a virtual machine (a container has no seats and no virtual terminals to switch).
FROM debian:trixie
# The key that signs the packages of Raspberry Pi, read from the test Pi
COPY raspberrypi.pgp /etc/apt/keyrings/raspberrypi.pgp
RUN echo 'deb [signed-by=/etc/apt/keyrings/raspberrypi.pgp] http://archive.raspberrypi.com/debian trixie main' > /etc/apt/sources.list.d/raspi.list \
 && echo 'deb http://deb.debian.org/debian trixie-backports main' > /etc/apt/sources.list.d/backports.list \
 && apt-get update -qq
RUN echo 'do_symlinks = no' > /etc/kernel-img.conf && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
    systemd-sysv linux-image-arm64 initramfs-tools openssh-server dpkg-dev sudo locales polkitd dbus-user-session libpam-systemd accountsservice python3 \
    alsa-utils sound-theme-freedesktop procps
COPY debs /debs
RUN DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends /debs/lychee-desktop_*.deb /debs/lychee-pi_*.deb wayvnc wtype \
 && rm -rf /debs
# What a Pi has through Recommends, what makes the keys of the VNC server, and a viewer to try it with
RUN DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends openssl tigervnc-viewer xvfb imagemagick \
    qt6-wayland qt6-svg-plugins qml6-module-qtquick-shapes qml6-module-qtquick-effects pixtrix-icons rfkill python-is-python3
# Found by its name (name.local), for the part "name"
RUN DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends avahi-daemon avahi-utils libnss-mdns
# Two people, VNC on, and root over SSH for the test (the machine listens only on this Mac)
RUN useradd -m -s /bin/bash -G sudo,audio,video,render,input,plugdev -c "Anna Test" anna \
 && useradd -m -s /bin/bash -G audio,video,render,input,plugdev -c "Bob Test" bob \
 && printf 'anna:anna-test\nbob:bob-test\n' | chpasswd \
 && echo '/dev/vda / ext4 defaults 0 1' > /etc/fstab && echo switch > /etc/hostname \
 && printf '[Match]\nName=en*\n[Network]\nDHCP=yes\n' > /etc/systemd/network/net.network \
 && printf "XKBMODEL=pc105\nXKBLAYOUT=us\n" > /etc/default/keyboard \
 && systemctl enable systemd-networkd ssh wayvnc && rm -f /etc/wayvnc/*.pem && systemctl set-default graphical.target && systemctl mask NetworkManager systemd-networkd-wait-online \
 && mkdir -p /root/.ssh /etc/wayvnc
# This machine has no graphics chip for the pictures of the VNC server
RUN sed -i '/--gpu/d; s/WAYVNC_CMA=.*/NO_CMA=1/' /usr/sbin/wayvnc-run.sh
COPY key.pub /root/.ssh/authorized_keys
RUN chmod 700 /root/.ssh && chmod 600 /root/.ssh/authorized_keys && ls /etc/wayvnc /etc/lightdm

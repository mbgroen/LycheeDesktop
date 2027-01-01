# For tools/airplay-titles-test.sh: PipeWire as in Raspberry Pi OS (Debian 13), and shairport-sync,
# a program that acts as an AirPlay 1 receiver.
FROM debian:trixie
RUN apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
        avahi-daemon avahi-utils dbus dbus-x11 iproute2 libpipewire-0.3-modules pipewire pipewire-bin pipewire-pulse procps \
        pulseaudio-utils gir1.2-gstreamer-1.0 gstreamer1.0-plugins-base gstreamer1.0-plugins-good gstreamer1.0-pulseaudio \
        python3-pyside6.qtcore python3-pyside6.qtdbus python3-pyside6.qtgui python3-pyside6.qtqml python3-pyside6.qtquick python3 python3-gi python3-numpy \
        shairport-sync wireplumber >/dev/null && rm -rf /var/lib/apt/lists/*

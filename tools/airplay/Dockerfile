# For tools/airplay-titles-test.sh: PipeWire as in Raspberry Pi OS (Debian 13), and shairport-sync,
# a program that acts as an AirPlay 1 receiver.
FROM debian:trixie
RUN apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
        avahi-daemon avahi-utils dbus dbus-x11 iproute2 libpipewire-0.3-modules pipewire pipewire-bin procps python3 python3-numpy \
        shairport-sync wireplumber >/dev/null && rm -rf /var/lib/apt/lists/*

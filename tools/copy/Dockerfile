# For tools/copy-test.sh: a PC with Debian as it is on a disk (/source), and what lychee-copy needs.
FROM debian:trixie AS system
RUN echo 'path-include=*' > /etc/dpkg/dpkg.cfg.d/all && apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends linux-image-amd64 initramfs-tools zstd systemd-sysv udev grub-efi-amd64 \
    grub-efi-amd64-signed shim-signed openssh-server e2fsprogs dosfstools os-prober dbus >/dev/null
FROM debian:trixie
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends python3 rsync udev e2fsprogs dosfstools fdisk \
    openssh-client util-linux >/dev/null
COPY --from=system / /source

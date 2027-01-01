# The computer of ON=docker (tools/docker.sh): Debian 13 with what the off-screen tests need.
FROM debian:trixie
RUN echo 'deb http://deb.debian.org/debian trixie-backports main' > /etc/apt/sources.list.d/backports.list \
 && apt-get update && apt-get install -y --no-install-recommends -t trixie-backports quickshell \
 && apt-get install -y --no-install-recommends openssh-server rsync sudo procps labwc xwayland kanshi wlr-randr swayidle \
    wlopm grim wtype libglib2.0-bin libnotify-bin dbus dbus-user-session systemd upower gvfs xdg-user-dirs xdg-utils \
    shared-mime-info qml6-module-qtquick-shapes qt6-svg-plugins qt6-wayland fonts-inter fonts-dejavu-core pulseaudio-utils \
    gir1.2-gstreamer-1.0 gstreamer1.0-plugins-base gstreamer1.0-plugins-good python3 python3-gi python3-yaml python3-mutagen python3-pyside6.qtquick python3-pyside6.qtqml python3-pyside6.qtgui \
    python3-pyside6.qtwidgets python3-pyside6.qtquickcontrols2 qml6-module-qtquick-controls qml6-module-qtquick-templates \
    qml6-module-qtquick-layouts qml6-module-qtquick-window qml6-module-qtquick-effects papirus-icon-theme hicolor-icon-theme \
    udisks2 network-manager locales nemo nemo-fileroller cinnamon-l10n gvfs-backends librsvg2-common file lxterminal xdg-desktop-portal xdg-desktop-portal-gtk gir1.2-atspi-2.0 at-spi2-core dconf-gsettings-backend \
 && sed -i 's/# \(en_GB\|nl_NL\|cs_CZ\|da_DK\|de_DE\|es_ES\|fi_FI\|fr_FR\|it_IT\|nb_NO\|pl_PL\|pt_BR\|pt_PT\|sv_SE\|el_GR\|hu_HU\|ru_RU\|sk_SK\|tr_TR\|uk_UA\).UTF-8 UTF-8/\1.UTF-8 UTF-8/' /etc/locale.gen && locale-gen \
 && useradd -m -s /bin/bash michiel && mkdir -p /run/sshd
# Camera Studio, in a layer of its own: the long one above stays as it was
RUN apt-get update && apt-get install -y --no-install-recommends python3-pyside6.qtmultimedia qml6-module-qtmultimedia gstreamer1.0-plugins-ugly gstreamer1.0-libav
# Photos, also with HEIC
RUN apt-get update && apt-get install -y --no-install-recommends python3-pil qt6-image-formats-plugins kimageformat6-plugins
# Copy and paste: other programs to copy from and paste in, one of them on Xwayland, and a VNC server
RUN apt-get update && apt-get install -y --no-install-recommends wl-clipboard mousepad xclip wayvnc python3-textual gir1.2-gtk-3.0 python3-pil
# The software catalogue with its icons, and pictures from the internet: for the pictures of Market (docs-shots.sh)
RUN echo 'Acquire::IndexTargets::deb::DEP-11-icons::DefaultEnabled "true";' > /etc/apt/apt.conf.d/60icons \
 && apt-get update && apt-get install -y --no-install-recommends appstream ca-certificates && apt-get update
CMD ["/usr/sbin/sshd", "-D"]

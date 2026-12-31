# What Photos needs, for a test on a Pi that does not have it yet: unpacked in $there/qt, not installed.
if ! python3 -c 'import PIL' 2>/dev/null || ! ls /usr/lib/*/qt6/plugins/imageformats/kimg_heif.so >/dev/null 2>&1; then
    mkdir -p $there/deb $there/qt
    (cd $there/deb
     apt-get download $(apt-get install -s --no-install-recommends python3-pil qt6-image-formats-plugins kimageformat6-plugins 2>/dev/null | sed -n 's/^Inst \([^ ]*\).*/\1/p') >/dev/null 2>&1
     for d in *.deb; do dpkg -x $d ../qt; done)
    lib=$(ls -d $there/qt/usr/lib/*-linux-gnu*)
    export PYTHONPATH=$there/qt/usr/lib/python3/dist-packages${PYTHONPATH:+:$PYTHONPATH} LD_LIBRARY_PATH=$lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
    export QT_PLUGIN_PATH=$lib/qt6/plugins:$(ls -d /usr/lib/*-linux-gnu*/qt6/plugins) LIBHEIF_PLUGIN_PATH=$(ls -d /usr/lib/*-linux-gnu*/libheif/plugins)
fi

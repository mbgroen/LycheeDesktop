# Qt's camera parts for a test on a Pi that does not have them yet: unpacked in $there/qt, not installed.
if ! python3 -c 'import PySide6.QtMultimedia' 2>/dev/null; then
    mkdir -p $there/deb
    (cd $there/deb && apt-get download python3-pyside6.qtmultimedia qml6-module-qtmultimedia >/dev/null 2>&1
     for d in *.deb; do dpkg -x $d ../qt; done)
    ln -s /usr/lib/python3/dist-packages/PySide6/* $there/qt/usr/lib/python3/dist-packages/PySide6/ 2>/dev/null
    export PYTHONPATH=$there/qt/usr/lib/python3/dist-packages QML_IMPORT_PATH=$(ls -d $there/qt/usr/lib/*/qt6/qml)
    export LD_LIBRARY_PATH=$(ls -d $there/qt/usr/lib/*-linux-gnu*)
fi

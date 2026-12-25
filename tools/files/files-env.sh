# Files (Nemo) with the defaults of the Lychee in $LYCHEE_DIR, for tests and pictures: as when
# the package of this code is installed. Where Nemo is not there yet, it is unpacked in $there
# (UNPACKED=1; no password). Sourced by tools/files-test.sh and tools/docs-shots.sh.
mkdir -p $there/data/applications $there/schemas
data=${XDG_DATA_DIRS:-/usr/local/share:/usr/share}
[ ! -d /usr/share/raspi-ui-overrides ] || data=/usr/share/raspi-ui-overrides:$data
schemas=/usr/share/glib-2.0/schemas
cp $schemas/*.xml $schemas/*.override $there/schemas/ 2>/dev/null
if ! command -v nemo >/dev/null; then
    echo "      (Nemo is not installed here: unpacked for this test)"
    mkdir $there/debs $there/nemo; cd $there/debs
    apt-get download $(apt-get install -s --no-install-recommends nemo nemo-fileroller cinnamon-l10n | sed -n 's/^Inst \([^ ]*\).*/\1/p') >/dev/null 2>&1
    for deb in *.deb; do dpkg-deb -x $deb $there/nemo; done
    cp $there/nemo$schemas/*.xml $there/schemas/
    export UNPACKED=1 PATH=$there/nemo/usr/bin:$PATH LD_LIBRARY_PATH=$(echo $there/nemo/usr/lib/*-linux-gnu*)
    data=$data:$there/nemo/usr/share
fi
if ! ls /usr/lib/*/girepository-1.0/Atspi-2.0.typelib >/dev/null 2>&1; then   # for this test only
    mkdir -p $there/atspi; cd $there/atspi; apt-get download gir1.2-atspi-2.0 gir1.2-freedesktop >/dev/null 2>&1; for deb in *.deb; do dpkg-deb -x $deb .; done
    export GI_TYPELIB_PATH=$(echo $there/atspi/usr/lib/*/girepository-1.0)
fi
cp $LYCHEE_DIR/session/lychee-files.gschema.override $there/schemas/zz_lychee.gschema.override
glib-compile-schemas --strict $there/schemas || return 1
cp $LYCHEE_DIR/session/lychee-mimeapps.list $there/data/applications/
export GSETTINGS_SCHEMA_DIR=$there/schemas XDG_DATA_DIRS=$data:$there/data

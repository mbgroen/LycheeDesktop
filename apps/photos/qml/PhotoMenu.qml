import QtQuick
import "../../common/qml"

// What you can do with a photo or video, by right-click, long press or the Menu key: show(…). The same card as the
// menu of a text field (MenuSheet). Of one of several chosen photos it is about all chosen ones.
Item {
    id: root

    signal openPhoto(int index)
    signal album(int index, point at)
    property Item sheet: null
    property Item before: null

    // i: the photo that was clicked. at, x, y: where. viewing: it is the one shown large.
    function show(i, at, x, y, viewing, keys) {
        close();
        const about = photos.at(i);
        if (!about.path) return;
        const several = !viewing && about.chosen && photos.chosen > 1;
        const path = several ? "" : about.path;
        const place = at.mapToItem(null, x, y);
        // The list can change while the menu is open: the photo is looked up again by its file
        const then = what => () => { const n = path === "" ? -1 : photos.indexOf(path); if (path === "" || n >= 0) what(n); };
        const ours = photos.page !== "outside" && (several || about.ours);
        const heart = photos.allFavourite(several ? -1 : i);
        const list = [
            !viewing && !several && { name: "open", label: qsTr("Open"), run: then(n => root.openPhoto(n)) },
            ours && { name: "favourite", label: heart ? qsTr("Not a favourite any more") : qsTr("Favourite"), run: then(n => photos.favourite(n)) },
            ours && { name: "album", label: qsTr("Add to an album"), run: then(n => root.album(n, place)) },
            win.album !== null && { name: "takeOut", label: qsTr("Take out of the album"), run: then(n => photos.takeOut(n)) },
            !several && about.editable && { name: "edit", label: qsTr("Edit"), run: then(() => win.edit(path)) },
            !several && { name: "files", label: qsTr("Show in Files"), run: then(n => photos.showInFiles(n)) },
            !viewing && !several && !about.chosen && { name: "choose", label: qsTr("Choose"), run: then(n => photos.choose(n)) },
            !viewing && photos.chosen > 0 && about.chosen && { name: "none", label: qsTr("Choose none"), run: () => photos.chooseNone() },
            { name: "delete", label: qsTr("Delete"), warn: true, line: true, run: then(n => win.askTrash(n)) }
        ].filter(a => a).map(a => Object.assign(a, { can: true }));
        before = Window.activeFocusItem;
        let top = win.contentItem;
        while (top.parent) top = top.parent;
        sheet = look.createObject(top, { actions: list, at: place });
        sheet.forceActiveFocus();
        if (keys) sheet.go(1);
        sheet.activeFocusChanged.connect(() => { if (sheet && !sheet.activeFocus) close(false); });
    }
    function close(back) {
        const old = sheet;
        if (!old) return;
        sheet = null;
        old.visible = false;
        old.destroy();
        if (back !== false && before) before.forceActiveFocus();
    }

    Component {
        id: look
        MenuSheet {
            objectName: "photoMenu"
            onDismissed: root.close()
            onChosen: action => { root.close(); action.run(); }
        }
    }
}

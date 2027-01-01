import QtQuick

// Cut, copy, paste and select all in a text field, the same for the mouse and the keys: put `EditMenu {}` in every
// TextField, TextInput, TextArea and TextEdit (tools/copy-paste-test.sh checks that none is forgotten; Qt has no such
// menu before 6.9). Its twin for the shell is shell/EditMenu.qml.
// The menu lies in the window itself: one in a window of its own takes the keyboard away from ours, and without the
// keyboard a program on Wayland may not read what was copied. So the field also keeps its focus and selection.
Item {
    id: root

    property Item field: parent
    property Item area: field             // where a right-click counts: the box around the field, when it has one
    // A password never leaves its field, also when the eye shows it
    property bool secret: oneLine && field.echoMode !== TextInput.Normal
    // What else may be pasted here, such as a picture: tried first, and true when it was
    property var other: null              // () => bool
    property bool canOther: false
    property bool menuKey: true           // the Menu key and Shift+F10 open it
    readonly property bool oneLine: field.echoMode !== undefined
    readonly property bool open: sheet !== null
    property Item sheet: null

    readonly property var actions: [
        { name: "cut", label: qsTr("Cut"), can: !field.readOnly && !secret && field.selectedText !== "", run: () => field.cut() },
        { name: "copy", label: qsTr("Copy"), can: !secret && field.selectedText !== "", run: () => field.copy() },
        { name: "paste", label: qsTr("Paste"), can: !field.readOnly && (field.canPaste || canOther), run: () => paste() },
        { name: "all", label: qsTr("Select all"), can: field.length > 0, run: () => field.selectAll() }
    ].filter(a => !field.readOnly || a.name === "copy" || a.name === "all")

    // A copied line often ends with an invisible line break. In a field of one line that stays behind unseen, and
    // then a password or an address is wrong
    function paste() {
        if (other && other()) return;
        const from = field.selectionStart;
        field.paste();
        if (!oneLine) return;
        const pasted = field.text.slice(from, field.cursorPosition);
        const clean = pasted.replace(/^[\r\n\t]+|[\r\n\t]+$/g, "").replace(/[\r\n\t]+/g, " ");
        if (clean === pasted) return;
        field.remove(from, field.cursorPosition);
        field.insert(from, clean);
    }

    function show(x, y) {
        close();
        field.forceActiveFocus();
        let top = field;
        while (top.parent) top = top.parent;
        const at = field.mapToItem(top, x, y);
        sheet = look.createObject(top, { at: at });
    }
    function close() { if (sheet) { sheet.destroy(); sheet = null; } }
    function run(action) { close(); if (action.can) action.run(); }

    function clicked(x, y) {
        if (field.selectedText === "" && !field.readOnly) field.cursorPosition = oneLine ? field.positionAt(x, y, TextInput.CursorBetweenCharacters) : field.positionAt(x, y);
        show(x, y);
    }

    function key(e) {
        if (open) {
            if (e.key === Qt.Key_Up) sheet.go(-1);
            else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) sheet.go(1);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) sheet.pick();
            else if (e.key === Qt.Key_Escape) close();
            else if ([Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_Meta].includes(e.key)) return;
            else { close(); key(e); return; }
            e.accepted = true;
        } else if (menuKey && (e.key === Qt.Key_Menu || (e.key === Qt.Key_F10 && (e.modifiers & Qt.ShiftModifier)))) {
            const c = field.cursorRectangle;
            show(c.x, c.y + c.height + 4);
            sheet.go(1);
            e.accepted = true;
        } else if (e.matches(StandardKey.Paste)) {
            if (!field.readOnly) paste();
            e.accepted = true;
        } else if (secret && (e.matches(StandardKey.Copy) || e.matches(StandardKey.Cut))) {
            e.accepted = true;
        }
    }
    Keys.onPressed: e => key(e)
    // The field's own keys come after ours
    Component.onCompleted: field.Keys.forwardTo = [root]
    Component.onDestruction: close()

    Connections {
        target: root.field
        function onActiveFocusChanged() { if (!root.field.activeFocus) root.close(); }
        function onVisibleChanged() { root.close(); }
    }

    MouseArea {
        parent: root.area
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: m => { const p = mapToItem(root.field, m.x, m.y); root.clicked(p.x, p.y); }
    }

    Component {
        id: look
        MenuSheet {
            objectName: "editMenu"
            prefix: "edit-"
            actions: root.actions
            onDismissed: root.close()
            onChosen: action => root.run(action)
        }
    }
}

import QtQuick
import "../../common/qml"

// A question over the window: ask({ title, text, button, name, warn, done(text) }). With `name` there
// is a field to type in, with that text in it.
Item {
    id: root
    property var question: null
    visible: question !== null
    z: 50

    function ask(q) {
        before = Window.activeFocusItem;
        question = q;
        field.text = q.name ?? "";
        if (q.name !== undefined) { field.forceActiveFocus(); field.selectAll(); } else yes.forceActiveFocus();
    }
    property Item before: null
    function close() { question = null; if (before) before.forceActiveFocus(); }
    function go() {
        const q = question, text = field.text.trim();
        if (!q || q.name !== undefined && text === "") return;
        close();
        q.done(text);
    }
    Keys.onEscapePressed: close()

    Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.35; bottomLeftRadius: win.corner; bottomRightRadius: win.corner }
    MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: e => e.accepted = true }

    FocusScope {
        anchors.centerIn: parent
        width: Math.min(440, root.width - 60)
        height: col.height + 46
        focus: root.visible
        Rectangle { anchors.fill: parent; radius: theme.radiusPanel; color: theme.card; border.color: theme.line }
        Column {
            id: col
            x: 24; y: 23
            width: parent.width - 48
            spacing: 14
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: root.question?.title ?? ""
                font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
                Accessible.role: Accessible.Heading; Accessible.name: text
            }
            Text {
                visible: text !== ""
                width: parent.width; wrapMode: Text.WordWrap
                text: root.question?.text ?? ""
                font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
                Accessible.role: Accessible.StaticText; Accessible.name: text
            }
            LoginField {
                id: field
                objectName: "askField"
                visible: root.question?.name !== undefined
                width: parent.width
                placeholderText: qsTr("Name of the album")
                maximumLength: 80
                onAccepted: root.go()
            }
            Row {
                anchors.right: parent.right
                spacing: 8
                Btn { label: qsTr("Cancel"); onClicked: root.close() }
                Btn { id: yes; objectName: "askYes"; primary: true; label: root.question?.button ?? ""; onClicked: root.go() }
            }
        }
    }
}

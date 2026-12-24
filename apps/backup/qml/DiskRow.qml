import QtQuick
import "../../common/qml"

// A disk to choose: its maker and model, its size and what is on it now.
Rectangle {
    id: root
    property var disk: ({})
    property bool chosen: false
    property string problem: ""          // why it cannot be chosen
    property bool busy: false
    signal picked()

    function pick() { if (!busy && problem === "") picked(); }

    objectName: "disk-" + (disk.value ?? "")
    implicitHeight: texts.implicitHeight + 24
    radius: 14
    color: chosen ? theme.soft : area.containsMouse && problem === "" ? theme.field : theme.subtle
    border.color: chosen ? theme.accent : theme.line
    border.width: chosen ? 1.5 : 1
    opacity: busy || problem !== "" ? 0.6 : 1
    Behavior on color { ColorAnimation { duration: 120 } }
    activeFocusOnTab: true
    Accessible.role: Accessible.RadioButton
    Accessible.name: [disk.title, note.text, holds.text].join(". ")
    Accessible.checkable: true
    Accessible.checked: chosen
    Accessible.onPressAction: pick()
    Keys.onSpacePressed: pick()
    Keys.onReturnPressed: pick()
    FocusRing {}

    IconTile {
        id: tile
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        size: 34
        tint: "#C9822B"
        path: root.disk.kind === "sd" ? "M7 3h8l4 4v13a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1zM10 6v3M13 6v3"
                                      : "M5 5h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1zM4 14h16M16 16.5h.01"
    }
    Column {
        id: texts
        anchors { left: tile.right; leftMargin: 14; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 2
        Text {
            width: parent.width; elide: Text.ElideRight
            text: root.disk.title
            font.family: "Inter"; font.pixelSize: Math.round(14 * theme.textScale); font.weight: Font.DemiBold
            color: root.chosen ? theme.dark : theme.ink
        }
        Text {
            id: note
            width: parent.width; wrapMode: Text.WordWrap
            text: root.disk.note
            font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
        }
        Text {
            id: holds
            width: parent.width; wrapMode: Text.WordWrap
            text: root.problem || (root.disk.holds ? qsTr("On it now: %1.").arg(root.disk.holds) : qsTr("Nothing is on it now."))
            font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); color: theme.muted
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.pick() }
}

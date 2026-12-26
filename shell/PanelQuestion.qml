import QtQuick

// "Are you sure?" in the quick panel, before something that cuts a connection.
Rectangle {
    id: root

    property string text
    property string yes: I18n.tr("Turn off")
    signal accepted()
    signal refused()

    implicitHeight: col.implicitHeight + 24
    radius: Theme.radiusCard
    color: Theme.accentSoft
    onVisibleChanged: if (visible && Accessibility.screenReader) Speech.say(text)

    Column {
        id: col
        x: 14; y: 12
        width: parent.width - 28
        spacing: 10
        Text {
            width: parent.width; wrapMode: Text.WordWrap
            text: root.text
            color: Theme.ink
            font { family: Theme.font; pixelSize: Theme.textBody }
        }
        Row {
            anchors.right: parent.right
            spacing: 8
            Btn { small: true; quiet: true; label: I18n.tr("Cancel"); onClicked: root.refused() }
            Btn { small: true; primary: true; label: root.yes; onClicked: root.accepted() }
        }
    }
}

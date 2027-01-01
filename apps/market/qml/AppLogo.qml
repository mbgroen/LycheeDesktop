import QtQuick

// The icon of an app: its picture from the catalogue, or else a rounded tile
// with the first letter of its name.
Item {
    id: root

    property string source: ""
    property string name: ""
    property real size: 48

    implicitWidth: size
    implicitHeight: size

    Image {
        id: picture
        anchors.fill: parent
        visible: root.source !== "" && status === Image.Ready
        source: root.source.startsWith("/") ? "file://" + root.source : root.source      // or an address, from Flathub
        sourceSize.width: root.size * 2
        sourceSize.height: root.size * 2
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
    }

    Rectangle {
        id: letter
        anchors.fill: parent
        visible: !picture.visible
        radius: root.size * 0.26
        // A colour of its own for every name, always the same one
        readonly property var tints: ["#D9506A", "#4F7BD9", "#2F8FB8", "#C9822B", "#2F7D5B", "#6A6FD8", "#8A5BB5"]
        readonly property color tint: tints[Array.from(root.name).reduce((n, c) => n + c.codePointAt(0), 0) % tints.length]
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.tint(letter.tint, Qt.rgba(1, 1, 1, 0.18)) }
            GradientStop { position: 1; color: Qt.tint(letter.tint, Qt.rgba(0, 0, 0, 0.08)) }
        }
        Text {
            anchors.centerIn: parent
            text: root.name.charAt(0).toUpperCase()
            font.family: "Inter"; font.pixelSize: root.size * 0.46; font.weight: Font.Bold
            color: "white"
        }
    }
}

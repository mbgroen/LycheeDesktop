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
        source: root.source ? "file://" + root.source : ""
        sourceSize.width: root.size * 2
        sourceSize.height: root.size * 2
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
    }

    Rectangle {
        anchors.fill: parent
        visible: !picture.visible
        radius: root.size * 0.26
        color: theme.soft
        Text {
            anchors.centerIn: parent
            text: root.name.charAt(0).toUpperCase()
            font.family: "Inter"; font.pixelSize: root.size * 0.46; font.weight: Font.Bold
            color: theme.dark
        }
    }
}

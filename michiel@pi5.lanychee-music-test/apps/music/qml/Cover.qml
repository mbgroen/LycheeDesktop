import QtQuick
import "../../common/qml"

// A square picture: an album cover or a station logo, or an icon when there is none
// (or when it cannot be loaded).
Rectangle {
    id: root

    property string source: ""
    property string icon: win.icons.library
    property real size: 48
    property color around: theme.card     // what it lies on, for the round corners

    width: size
    height: size
    radius: Math.round(size * 0.2)
    color: theme.soft
    clip: true

    Icon {
        anchors.centerIn: parent
        visible: img.status !== Image.Ready
        path: root.icon
        size: Math.round(root.size * 0.45)
        color: theme.dark
    }
    Image {
        id: img
        anchors.fill: parent
        source: root.source
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        smooth: true
        visible: status === Image.Ready
    }
    Corners { visible: img.visible; radius: root.radius; color: root.around }
}

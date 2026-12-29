import QtQuick

// A white icon on a small coloured tile, like the app icons in the Dock.
Rectangle {
    id: root
    property string path: ""
    property color tint: theme.accent
    property real size: 26
    width: size
    height: size
    radius: size * 0.3
    gradient: Gradient {
        GradientStop { position: 0; color: Qt.tint(root.tint, Qt.rgba(1, 1, 1, 0.18)) }
        GradientStop { position: 1; color: Qt.tint(root.tint, Qt.rgba(0, 0, 0, 0.08)) }
    }
    Icon { anchors.centerIn: parent; path: root.path; size: root.size * 0.62; stroke: 2; color: "white" }
}

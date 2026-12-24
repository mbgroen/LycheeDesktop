import QtQuick

// How far something is, from 0 to 1.
Rectangle {
    id: root
    property real value: 0
    height: 6; radius: 3; color: theme.field
    Accessible.role: Accessible.ProgressBar
    Accessible.name: Math.round(value * 100) + " %"
    Rectangle { width: parent.width * Math.max(0, Math.min(1, root.value)); height: parent.height; radius: 3; color: theme.accent }
}

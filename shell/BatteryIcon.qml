import QtQuick

// A battery that is as full as the real one, with a bolt while it charges.
Item {
    id: root

    property color color: Theme.ink
    property real size: 18
    implicitWidth: size + (Battery.charging ? size * 0.55 : 0)
    implicitHeight: size
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        size: root.size
        path: Icons.battery
        color: root.color
        Rectangle {
            x: 4.3 * root.size / 24
            y: 9.8 * root.size / 24
            width: Math.max(1, 12.4 * Battery.percent / 100 * root.size / 24)
            height: 4.4 * root.size / 24
            radius: 1
            color: root.color
        }
    }
    Icon {
        visible: Battery.charging
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        size: root.size * 0.7
        path: Icons.bolt
        color: root.color
    }
}

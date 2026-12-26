import QtQuick
import Quickshell
import Quickshell.Widgets

// One notification: app icon, title, text, buttons and a close cross.
Rectangle {
    id: root

    required property var notification
    property bool popup: false

    implicitHeight: content.implicitHeight + 24
    radius: Theme.radiusCard
    color: popup ? Theme.panel : Theme.card
    border.color: popup ? Theme.glassBorder : Theme.line

    Shadow { target: root; z: -1; visible: root.popup && !Theme.contrast; spread: 12 }

    readonly property string iconSource: {
        const n = notification;
        if (!n) return "";
        if (n.image) return n.image;
        if (n.appIcon.startsWith("/")) return "file://" + n.appIcon;      // a path alone is looked for in the shell itself
        if (n.appIcon) return n.appIcon.startsWith("file:") ? n.appIcon : Quickshell.iconPath(n.appIcon, true);
        return "";
    }

    Accessible.role: Accessible.Notification
    Accessible.name: notification ? [notification.appName, notification.summary, notification.body.replace(/<[^>]*>/g, "")].filter(t => t).join(", ") : ""
    Component.onCompleted: if (popup && Accessibility.screenReader) Speech.say(Accessible.name)

    MouseArea {   // clicking the card runs its default action, if it has one
        anchors.fill: parent
        cursorShape: root.notification && root.notification.actions.some(a => a.identifier === "default") ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            const a = root.notification.actions.find(x => x.identifier === "default");
            if (a) a.invoke();
        }
    }

    Row {
        id: content
        x: 12; y: 12
        width: parent.width - 24
        spacing: 12

        Item {
            width: 36; height: 36
            IconImage { anchors.fill: parent; visible: root.iconSource !== ""; source: root.iconSource; implicitSize: 36 }
            Rectangle {
                anchors.fill: parent; visible: root.iconSource === ""
                radius: Theme.radiusControl; color: Theme.accentSoft
                Icon { anchors.centerIn: parent; path: Icons.bell; color: Theme.accentDark; size: 18 }
            }
        }

        Column {
            width: parent.width - 36 - 12 - 24
            spacing: 2
            Text {
                width: parent.width; elide: Text.ElideRight
                text: root.notification ? (root.notification.appName || I18n.tr("Notification")) + "  ·  " + Notifs.timeAgo(Notifs.times[root.notification.id]) : ""
                color: Theme.inkMuted
                font { family: Theme.font; pixelSize: Theme.textSmall; weight: Font.Medium }
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                text: root.notification ? root.notification.summary : ""
                color: Theme.ink
                font { family: Theme.font; pixelSize: Theme.textBody; weight: Font.DemiBold }
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 4; elide: Text.ElideRight
                visible: text !== ""
                text: root.notification ? root.notification.body : ""
                textFormat: Text.StyledText
                color: Theme.ink
                font { family: Theme.font; pixelSize: Theme.textBody }
            }
            Flow {
                width: parent.width
                spacing: 6
                topPadding: 4
                visible: buttons.count > 0
                Repeater {
                    id: buttons
                    model: root.notification ? root.notification.actions.filter(a => a.identifier !== "default") : []
                    Rectangle {
                        required property var modelData
                        width: label.implicitWidth + 20; height: 28; radius: Theme.radiusSmall
                        color: btn.containsMouse ? Theme.accentSoft : Theme.subtle
                        Text { id: label; anchors.centerIn: parent; text: modelData.text; color: Theme.accentDark; font { family: Theme.font; pixelSize: Theme.textHint; weight: Font.DemiBold } }
                        MouseArea { id: btn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData.invoke() }
                    }
                }
            }
        }

        Rectangle {
            width: 24; height: 24; radius: Theme.radiusControl
            Accessible.role: Accessible.Button
            Accessible.name: I18n.tr("Close")
            Accessible.onPressAction: closeMouse.clicked(null)
            color: closeMouse.containsMouse ? Theme.hover : "transparent"
            Icon { anchors.centerIn: parent; path: Icons.close; size: 14; color: Theme.inkMuted }
            MouseArea {
                id: closeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.popup ? Notifs.hidePopup(root.notification) : root.notification.dismiss()
            }
        }
    }
}

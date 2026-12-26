import QtQuick
import "../../common/qml"
import "../../../shell" as Shell

// The app of the week, on the landscape above the recommended apps.
Item {
    id: root

    readonly property var app: { market.version; return market.ready ? market.week() : ({}) }
    readonly property bool there: app.package !== undefined
    readonly property bool wide: width >= 560

    // From the size of the letters, not from the words: the round corners do not follow a later change
    height: there ? Math.round(205 * Math.max(1, theme.textScale)) : 0
    visible: there

    Item {
        anchors { fill: parent; margins: 5 }

        Shell.Landscape {
            anchors.fill: parent
            colors: theme.scene
            night: theme.isDark
            detailed: false
            Corners { radius: theme.radiusCard }
        }
        Image {     // only when there is room, and a network to get it from
            id: shot
            visible: root.wide && status === Image.Ready
            anchors { left: panel.right; leftMargin: 12; right: parent.right; rightMargin: 12; top: parent.top; bottom: parent.bottom; topMargin: 12; bottomMargin: 12 }
            source: root.wide ? (root.app.screenshot || "") : ""
            fillMode: Image.PreserveAspectFit
            horizontalAlignment: Image.AlignRight
            asynchronous: true
        }
        Rectangle {
            id: panel
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 12 }
            width: root.wide ? Math.round((parent.width - 36) * 0.6) : parent.width - 24
            radius: theme.radiusControl
            color: theme.panel
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: qsTr("App of the week") + ": " + (root.app.name || "")
            Accessible.description: root.app.summary || ""
            Accessible.onPressAction: win.open = root.app.package
            Keys.onSpacePressed: win.open = root.app.package
            Keys.onReturnPressed: win.open = root.app.package
            FocusRing { anchors.margins: 0 }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.open = root.app.package }

            AppLogo {
                id: logo
                x: 14; anchors.verticalCenter: parent.verticalCenter
                size: 64
                source: root.app.icon || ""
                name: root.app.name || ""
            }
            Column {
                id: words
                anchors { left: logo.right; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                spacing: 4
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: qsTr("App of the week")
                    font.family: "Inter"; font.pixelSize: theme.textSmall; font.weight: Font.Bold; color: theme.dark
                }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                    text: root.app.name || ""
                    font.family: "Inter"; font.pixelSize: theme.textTitle; font.weight: Font.Bold; color: win.ink
                }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                    text: root.app.summary || ""
                    font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
                }
                Item { width: 1; height: 4 }
                InstallButton { primary: true; pkg: root.app.package || ""; name: root.app.name || "" }
            }
        }
    }
}

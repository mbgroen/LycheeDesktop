import QtQuick
import "../../common/qml"

// What plays: cover and title on the left, the buttons and the time in the
// middle, the speaker and the volume on the right.
Rectangle {
    id: bar

    readonly property var now: player.now
    readonly property bool idle: player.index < 0
    readonly property bool isRadio: now.kind === "radio"

    readonly property bool low: win.height < 520      // a small screen: more room for the list
    height: low ? 72 : Math.max(88, theme.textBody + theme.textHint + 52)
    radius: theme.radiusPanel
    color: theme.card

    Backdrop { anchors.fill: parent; from: 430; radius: bar.radius; around: theme.window; veil: 0.55 }
    Rectangle { anchors.fill: parent; radius: bar.radius; color: "transparent"; border.color: win.line }

    component Round: Rectangle {
        id: btn
        property string icon
        property string name
        property bool big: false
        property bool lit: false
        property bool enabledHere: true
        signal clicked()
        activeFocusOnTab: enabledHere
        Accessible.role: Accessible.Button
        Accessible.name: name
        Accessible.onPressAction: if (enabledHere) clicked()
        Keys.onSpacePressed: if (enabledHere) clicked()
        Keys.onReturnPressed: if (enabledHere) clicked()
        FocusRing {}
        width: big ? (bar.low ? 40 : 46) : 36
        height: width
        radius: width / 2
        opacity: enabledHere ? 1 : 0.35
        color: big ? (btnArea.containsMouse ? theme.deep : theme.accent)
                   : (btnArea.containsMouse && enabledHere ? theme.subtle : "transparent")
        Icon {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: btn.icon === win.icons.play ? 1.5 : 0
            path: btn.icon
            size: btn.big ? 20 : 18
            color: btn.big ? "white" : (btn.lit ? theme.accent : win.ink)
        }
        MouseArea { id: btnArea; anchors.fill: parent; hoverEnabled: true; enabled: btn.enabledHere; cursorShape: Qt.PointingHandCursor; onClicked: btn.clicked() }
    }

    // ---- what plays ----------------------------------------------------------------------
    Cover {
        id: art
        x: 16; anchors.verticalCenter: parent.verticalCenter
        size: bar.low ? 44 : 56
        source: bar.now.art || ""
        icon: bar.isRadio ? win.icons.radio : win.icons.library
        color: bar.idle ? theme.card : bar.isRadio ? theme.field : theme.soft
    }
    Column {
        anchors { left: art.right; leftMargin: 14; right: controls.left; rightMargin: 20; verticalCenter: parent.verticalCenter }
        spacing: 3
        Text {
            width: parent.width; elide: Text.ElideRight
            text: bar.idle ? qsTr("Nothing is playing") : bar.now.title
            font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold
            color: bar.idle ? win.muted : win.ink
        }
        Text {
            width: parent.width; elide: Text.ElideRight
            visible: text !== ""
            text: bar.idle ? "" : (player.state === "loading" ? qsTr("Connecting…") : (bar.now.artist || ""))
            font.family: "Inter"; font.pixelSize: theme.textHint; color: win.muted
        }
    }

    // ---- buttons and time --------------------------------------------------------------------
    Column {
        id: controls
        anchors.centerIn: parent
        // As wide as fits between the title and the speaker on the right
        width: Math.max(220, Math.min(440, bar.width - 2 * right.width - 60))
        spacing: bar.low ? 0 : 6

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            Round { icon: win.icons.repeat; name: qsTr("Repeat"); lit: player.repeat; visible: !bar.isRadio; enabledHere: !bar.idle; onClicked: player.toggleRepeat(); anchors.verticalCenter: parent.verticalCenter }
            Round { icon: win.icons.prev; name: qsTr("Previous"); visible: !bar.isRadio; enabledHere: !bar.idle; onClicked: player.previous(); anchors.verticalCenter: parent.verticalCenter }
            Round {
                big: true
                name: player.state === "playing" || player.state === "loading" ? qsTr("Pause") : qsTr("Play")
                enabledHere: !bar.idle
                icon: player.state === "playing" || player.state === "loading"
                      ? (bar.isRadio ? win.icons.stop : win.icons.pause) : win.icons.play
                onClicked: player.toggle()
            }
            Round { icon: win.icons.next; name: qsTr("Next"); visible: !bar.isRadio; enabledHere: player.hasNext; onClicked: player.next(); anchors.verticalCenter: parent.verticalCenter }
            Item { visible: !bar.isRadio; width: 36; height: 36 }   // keeps the play button in the middle
        }
        Item {
            width: parent.width
            height: 16
            visible: !bar.idle
            Text {
                id: from
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                width: 44
                text: bar.isRadio ? "" : win.time(player.elapsed)
                font.family: "Inter"; font.pixelSize: theme.textSmall; color: win.muted
            }
            Slider {
                id: progress
                visible: !bar.isRadio
                anchors { left: from.right; right: to.left; verticalCenter: parent.verticalCenter }
                height: 16
                value: player.duration > 0 ? player.elapsed / player.duration : 0
                onMoved: v => player.seek(v * player.duration)
                enabled: player.seekable
            }
            Rectangle {   // radio: no time, but "Live"
                visible: bar.isRadio && player.state === "playing"
                anchors.centerIn: parent
                width: liveText.implicitWidth + 16; height: 18; radius: theme.radiusSmall
                color: theme.soft
                Text { id: liveText; anchors.centerIn: parent; text: qsTr("Live"); font.family: "Inter"; font.pixelSize: theme.textTiny; font.weight: Font.Bold; font.letterSpacing: 0.5; color: theme.dark }
            }
            Text {
                id: to
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 44
                horizontalAlignment: Text.AlignRight
                text: bar.isRadio || player.duration <= 0 ? "" : win.time(player.duration)
                font.family: "Inter"; font.pixelSize: theme.textSmall; color: win.muted
            }
        }
    }

    // ---- where it plays, and how loud -------------------------------------------------------
    Row {
        id: right
        anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
        spacing: 14

        Rectangle {
            id: outputBtn
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(outRow.implicitWidth + 24, 200)
            height: 36
            radius: theme.radiusPanel
            color: outArea.containsMouse || speakerMenu.open ? theme.soft : theme.field
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: speakers.name || qsTr("Choose a speaker")
            Accessible.onPressAction: speakerMenu.open = !speakerMenu.open
            Keys.onSpacePressed: speakerMenu.open = !speakerMenu.open
            Keys.onReturnPressed: speakerMenu.open = !speakerMenu.open
            FocusRing {}
            Row {
                id: outRow
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                spacing: 8
                Icon { path: win.icons.speaker; size: 16; color: theme.dark; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 150)
                    elide: Text.ElideRight
                    text: speakers.name || qsTr("Choose a speaker")
                    font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.Medium; color: win.ink
                }
            }
            MouseArea { id: outArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: speakerMenu.open = !speakerMenu.open }
        }
        // The volume of the speaker itself (an AirPlay speaker's own volume moves along)
        Icon {
            path: speakers.muted || speakers.volume === 0 ? "M5 9h3l5-4v14l-5-4H5zM17 9l5 6M22 9l-5 6" : win.icons.speaker
            size: 16; color: win.muted; anchors.verticalCenter: parent.verticalCenter
        }
        Slider {
            width: 96
            anchors.verticalCenter: parent.verticalCenter
            enabled: speakers.current >= 0 && speakers.volumeKnown
            opacity: enabled ? 1 : 0.4
            value: speakers.muted ? 0 : speakers.volume
            onMoved: v => speakers.setVolume(v)
        }
    }
}

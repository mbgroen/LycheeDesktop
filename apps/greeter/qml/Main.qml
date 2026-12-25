import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import "../../common/qml"
import "../../../shell" as Shell

// The login screen: the landscape of the last theme, the time, and a card to
// log in. Bottom left the language, bottom right restart and turn off.
Window {
    id: win
    visible: true
    visibility: demo ? Window.Windowed : Window.FullScreen
    width: 1280; height: 800
    title: qsTr("Log in")
    color: colors.sky3

    readonly property var scene: colors       // the name "colors" is the landscape's own inside it
    readonly property color ink: colors.ink
    readonly property color muted: colors.muted
    readonly property color card: colors.card
    readonly property var loc: Qt.locale(greeter.language.split(".")[0])
    property date now: new Date()
    // 12 or 24 hours: the last choice on the desktop, else as the language writes it
    readonly property bool hour12: clockChoice === "12" || (clockChoice !== "24"
        && /a/i.test(loc.timeFormat(Locale.ShortFormat).replace(/'[^']*'/g, "")))
    Timer { interval: 1000; running: true; repeat: true; onTriggered: win.now = new Date() }

    // With more people the card holds a list of them
    readonly property bool many: greeter.users.length > 1
    readonly property int chosenIndex: greeter.users.findIndex(u => u.name === greeter.user)
    readonly property real below: keys.visible ? keys.height + 100 : 88     // the keys and the bottom row
    // As many rows as fit between the top and the bottom row, five at most
    readonly property int rows: Math.max(1, Math.min(5, greeter.users.length, Math.floor((height - below - 164) / 50)))
    function step(by) {
        const to = chosenIndex + by;
        if (to >= 0 && to < greeter.users.length) greeter.chooseUser(greeter.users[to].name);
    }

    // ---- the landscape (as the desktop draws it) ---------------------------
    Shell.Landscape { anchors.fill: parent; colors: win.scene; night: win.scene.night === true }

    // ---- the time -----------------------------------------------------------
    Column {
        visible: (!keys.visible && !win.many) || y + height < card.y    // no room on a low screen
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.height * 0.1
        spacing: 2
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(win.now, win.hour12 ? "h:mm AP" : "HH:mm")
            font.family: "Inter"; font.pixelSize: 76 /* own: the clock */; font.weight: Font.Bold; color: win.ink
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: { const d = win.now.toLocaleDateString(win.loc, "dddd d MMMM"); return d.charAt(0).toUpperCase() + d.slice(1); }
            font.family: "Inter"; font.pixelSize: colors.textTitle; font.weight: Font.Medium; color: win.ink
        }
    }

    // ---- logging in ---------------------------------------------------------
    Rectangle {
        id: card
        anchors.centerIn: parent
        anchors.verticalCenterOffset: keys.visible || win.many ? Math.min(40, win.height / 2 - win.below - height / 2) : 40   // above the keys and the bottom row
        width: 380
        height: cardCol.implicitHeight + 56
        radius: colors.radiusPanel
        color: Qt.rgba(win.card.r, win.card.g, win.card.b, 0.92)

        Column {
            id: cardCol
            anchors.centerIn: parent
            width: parent.width - 56
            spacing: 14

            Rectangle {   // the first letter of the name
                visible: !win.many
                anchors.horizontalCenter: parent.horizontalCenter
                width: 76; height: 76; radius: 38
                color: colors.soft
                Text {
                    anchors.centerIn: parent
                    text: greeter.user.charAt(0).toUpperCase()
                    font.family: "Inter"; font.pixelSize: colors.textDisplay; font.weight: Font.Bold; color: colors.dark
                }
            }
            Text {
                visible: !win.many
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: greeter.users.length === 1 ? greeter.users[0].label : ""
                font.family: "Inter"; font.pixelSize: colors.textLarge; font.weight: Font.DemiBold; color: win.ink
            }
            // Everyone on the computer: click, or the arrow keys (also from the password)
            ListView {
                id: people
                visible: win.many
                width: parent.width
                // Half a row more shows that there is more below
                height: win.rows * 50 - 4 + (count > win.rows ? 24 : 0)
                spacing: 4
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: win.many ? greeter.users : []
                currentIndex: win.chosenIndex
                highlightMoveDuration: 0
                highlightFollowsCurrentItem: false
                keyNavigationEnabled: false
                Accessible.role: Accessible.List
                Accessible.name: qsTr("Who logs in")
                onHeightChanged: Qt.callLater(show)
                onCurrentIndexChanged: Qt.callLater(show)
                Component.onCompleted: Qt.callLater(show)
                function show() { if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain); }
                ScrollBar.vertical: ScrollBar {
                    id: bar
                    policy: people.contentHeight > people.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                    contentItem: Rectangle { implicitWidth: 4; radius: 2; color: win.muted; opacity: bar.pressed ? 0.8 : 0.4 }
                }
                delegate: Rectangle {
                    id: person
                    required property var modelData
                    required property int index
                    readonly property bool chosen: modelData.name === greeter.user
                    width: people.width - (people.count > win.rows ? 10 : 0); height: 46; radius: colors.radiusControl
                    color: chosen ? colors.soft : (over.containsMouse ? colors.field : "transparent")
                    border.width: 2
                    border.color: activeFocus ? colors.accent : "transparent"
                    // Tab comes to the chosen person; the arrows then move on
                    activeFocusOnTab: chosen
                    onChosenChanged: if (!chosen && activeFocus) Qt.callLater(() => { const to = people.itemAtIndex(win.chosenIndex); if (to) to.forceActiveFocus(Qt.TabFocusReason); })
                    Accessible.role: Accessible.ListItem
                    Accessible.name: modelData.label
                    Accessible.selectable: true
                    Accessible.selected: chosen
                    Accessible.focusable: true
                    Accessible.onPressAction: pick()
                    function pick() { greeter.chooseUser(modelData.name); password.forceActiveFocus(); }
                    Keys.onUpPressed: win.step(-1)
                    Keys.onDownPressed: win.step(1)
                    Keys.onReturnPressed: pick()
                    Keys.onEnterPressed: pick()
                    Keys.onSpacePressed: pick()
                    Rectangle {
                        x: 8; anchors.verticalCenter: parent.verticalCenter
                        width: 32; height: 32; radius: colors.radiusCard
                        color: person.chosen ? win.card : colors.soft
                        Text {
                            anchors.centerIn: parent
                            text: person.modelData.label.charAt(0).toUpperCase()
                            font.family: "Inter"; font.pixelSize: colors.textBody; font.weight: Font.Bold; color: colors.dark
                        }
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: 50; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        text: person.modelData.label
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.family: "Inter"; font.pixelSize: colors.textLarge; font.weight: person.chosen ? Font.DemiBold : Font.Medium; color: win.ink
                    }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: person.pick() }
                }
            }
            Row {
                width: parent.width
                spacing: 8
                TextField {
                    id: password
                    width: parent.width - 52
                    height: 44
                    focus: true
                    echoMode: TextInput.Password
                    enabled: !greeter.busy
                    activeFocusOnTab: true
                    Keys.onUpPressed: win.step(-1)
                    Keys.onDownPressed: win.step(1)
                    // What was typed belongs to the person chosen before
                    readonly property string who: greeter.user
                    onWhoChanged: { text = ""; problem.text = ""; }
                    placeholderText: qsTr("Password")
                    // With more people the screen reader hears whose password it is
                    Accessible.name: placeholderText
                    color: win.ink
                    placeholderTextColor: win.muted
                    font.family: "Inter"; font.pixelSize: colors.textLarge
                    leftPadding: 16
                    background: Rectangle { radius: colors.radiusControl; color: colors.field; border.width: 2; border.color: password.activeFocus ? colors.accent : "transparent" }
                    onAccepted: go()
                    onTextChanged: problem.text = ""
                    function go() { if (text !== "") greeter.logIn(text); }
                    Component.onCompleted: forceActiveFocus()
                }
                Rectangle {
                    width: 44; height: 44; radius: colors.radiusPanel
                    color: goArea.containsMouse ? colors.deep : colors.accent
                    opacity: greeter.busy ? 0.6 : 1
                    Icon { anchors.centerIn: parent; path: "M5 12h14M13 6l6 6-6 6"; color: "white"; size: 20; stroke: 2.2 }
                    MouseArea { id: goArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: password.go() }
                }
            }
            Text {
                id: problem
                width: parent.width
                visible: text !== ""
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                font.family: "Inter"; font.pixelSize: colors.textBody; color: colors.dark
            }
            Text {
                visible: greeter.busy
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("One moment…")
                font.family: "Inter"; font.pixelSize: colors.textBody; color: win.muted
            }
        }
        Connections {
            target: greeter
            function onFailed(t) { problem.text = t; password.text = ""; password.forceActiveFocus(); shake.restart(); }
        }
        SequentialAnimation {
            id: shake
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: -10; duration: 50 }   // own: a shake of the head
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 10; duration: 80 }   // own
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 0; duration: 50 }   // own: a shake of the head
        }
    }

    // ---- the bottom row: language, name of the Pi, power ---------------------
    component Pill: Rectangle {
        id: pill
        property string label: ""
        property string icon: ""
        property bool warn: false
        property string name: label
        Accessible.role: Accessible.Button
        Accessible.name: name
        Accessible.onPressAction: clicked()
        signal clicked()
        height: 40; radius: colors.radiusPanel
        width: pillRow.implicitWidth + 28
        color: warn ? colors.accent : (pillArea.containsMouse ? win.card : Qt.rgba(win.card.r, win.card.g, win.card.b, 0.8))
        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 8
            Icon { visible: pill.icon !== ""; path: pill.icon; size: 17; color: pill.warn ? "white" : win.ink; anchors.verticalCenter: parent.verticalCenter }
            Text { visible: pill.label !== ""; text: pill.label; anchors.verticalCenter: parent.verticalCenter
                   font.family: "Inter"; font.pixelSize: colors.textBody; font.weight: Font.DemiBold; color: pill.warn ? "white" : win.ink }
        }
        MouseArea { id: pillArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    Pill {
        id: langPill
        anchors { left: parent.left; bottom: parent.bottom; margins: 24 }
        icon: "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3.5 9h17M3.5 15h17M12 3c2.5 2.5 3.5 5.5 3.5 9s-1 6.5-3.5 9c-2.5-2.5-3.5-5.5-3.5-9s1-6.5 3.5-9z"
        label: (greeter.languages.find(l => l.value === greeter.language) || { label: greeter.language }).label
        visible: greeter.languages.length > 0
        onClicked: langMenu.visible = !langMenu.visible
    }
    // Keys on the screen, for who has no keyboard at hand
    Pill {
        anchors { left: langPill.visible ? langPill.right : parent.left; bottom: parent.bottom; bottomMargin: 24; leftMargin: langPill.visible ? 10 : 24 }
        icon: "M4 6h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM7 10h.01M11 10h.01M15 10h.01M8 14h8"
        name: qsTr("On-screen keyboard")
        warn: keys.visible
        onClicked: { keys.visible = !keys.visible; password.forceActiveFocus(); }
    }
    Shell.ScreenKeys {
        id: keys
        visible: Qt.application.arguments.includes("--keys")   // for the test pictures
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 80 }
        color: colors.field
        ink: win.ink
        keyColor: win.card
        accent: colors.accent
        names: ({ shift: qsTr("Shift"), back: qsTr("Erase"), space: qsTr("Space"), enter: qsTr("Log in") })
        onTyped: t => { if (!greeter.busy) password.insert(password.cursorPosition, t); }
        onErased: if (!greeter.busy) password.remove(password.cursorPosition - 1, password.cursorPosition)
        onEntered: password.go()
    }
    Rectangle {
        id: langMenu
        visible: false
        anchors { left: langPill.left; bottom: langPill.top; bottomMargin: 8 }
        width: 260
        height: langCol.implicitHeight + 12
        radius: colors.radiusCard
        color: win.card
        Column {
            id: langCol
            anchors.centerIn: parent
            width: parent.width - 12
            Repeater {
                model: greeter.languages
                delegate: Rectangle {
                    required property var modelData
                    width: langCol.width; height: 36; radius: colors.radiusControl
                    color: modelData.value === greeter.language ? colors.soft : (la.containsMouse ? colors.field : "transparent")
                    Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: modelData.label
                           font.family: "Inter"; font.pixelSize: colors.textBody; color: win.ink }
                    MouseArea { id: la; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { greeter.chooseLanguage(modelData.value); langMenu.visible = false; password.forceActiveFocus(); } }
                }
            }
        }
    }
    Rectangle {   // the name of this Pi on the network
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 24 }
        height: 40; radius: colors.radiusPanel
        width: hostRow.implicitWidth + 32
        color: Qt.rgba(1, 1, 1, 0.16)
        border.color: Qt.rgba(1, 1, 1, 0.28)
        Row {
            id: hostRow
            anchors.centerIn: parent
            spacing: 9
            Rectangle {   // a small Pi board
                width: 22; height: 22; radius: 7
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.rgba(1, 1, 1, 0.9)
                Icon { anchors.centerIn: parent; size: 14; stroke: 2; color: colors.deep
                       path: "M8 4h8a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4V8a4 4 0 0 1 4-4zM9 9h6v6H9z" }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: greeter.hostname
                font.family: "Inter"; font.pixelSize: colors.textBody; font.weight: Font.DemiBold; color: "white"
            }
        }
    }
    Row {
        anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
        spacing: 10
        property string asking: ""
        id: power
        Timer { id: forget; interval: 4000; onTriggered: power.asking = "" }
        Pill {
            icon: "M4 12a8 8 0 1 0 2.3-5.7M4 4v4h4"
            name: label || qsTr("Restart")
            label: power.asking === "restart" ? qsTr("Restart?") : ""
            warn: power.asking === "restart"
            onClicked: { if (power.asking === "restart") greeter.power("restart"); else { power.asking = "restart"; forget.restart(); } }
        }
        Pill {
            icon: "M12 3v8M7.5 6.5a7 7 0 1 0 9 0"
            name: label || qsTr("Turn off")
            label: power.asking === "shutdown" ? qsTr("Turn off?") : ""
            warn: power.asking === "shutdown"
            onClicked: { if (power.asking === "shutdown") greeter.power("shutdown"); else { power.asking = "shutdown"; forget.restart(); } }
        }
    }
}

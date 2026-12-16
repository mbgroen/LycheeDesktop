import QtQuick

// Page 2 of Pi Lab: switch I²C, SPI, serial and 1-Wire on or off (left),
// and see what is connected to the Pi (right).
// Texts use qsTr() so they can be translated later.
Item {
    id: root

    property string page: "aansluitingen"
    signal pagePicked(string value)

    readonly property color ink: "#1C2033"
    readonly property color muted: "#5B6072"
    readonly property color line: "#E4E6EC"
    readonly property string refreshIcon: "M20 11a8 8 0 1 0-2.3 5.7M20 4v7h-7"
    readonly property string powerIcon: "M12 3v8M7.5 6.5a7 7 0 1 0 9 0"

    function live(key) {
        const i = aansluitingen.items.find(x => x.key === key);
        return i ? i.live : false;
    }

    // ---- left: on and off ---------------------------------------------------
    Rectangle {
        id: left
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 470
        radius: 18
        color: "white"
        border.color: root.line

        Tabs {
            id: tabs
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: 10
            value: root.page
            onPicked: v => root.pagePicked(v)
        }

        Column {
            anchors.top: tabs.bottom
            anchors.topMargin: 14
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 8

            Repeater {
                model: aansluitingen.items
                delegate: Rectangle {
                    id: item
                    required property var modelData
                    width: parent.width
                    height: 74
                    radius: 14
                    color: modelData.on ? thema.soft : "#F6F7FA"
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Column {
                        anchors.left: parent.left
                        anchors.right: toggle.left
                        anchors.leftMargin: 14
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3
                        Row {
                            spacing: 8
                            Text {
                                text: item.modelData.name
                                font.family: "Inter"; font.pixelSize: 15; font.weight: Font.Bold
                                color: item.modelData.on ? thema.dark : root.ink
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: item.modelData.pins
                                font.family: "Inter"; font.pixelSize: 11; color: root.muted
                            }
                            Rectangle {
                                visible: item.modelData.restart
                                anchors.verticalCenter: parent.verticalCenter
                                width: badge.implicitWidth + 12
                                height: 18
                                radius: 9
                                color: "white"
                                border.color: thema.accent
                                Text {
                                    id: badge
                                    anchors.centerIn: parent
                                    text: qsTr("na herstart")
                                    font.family: "Inter"; font.pixelSize: 10; font.weight: Font.DemiBold
                                    color: thema.accent
                                }
                            }
                        }
                        Text {
                            width: parent.width
                            wrapMode: Text.WordWrap
                            text: item.modelData.about
                            font.family: "Inter"; font.pixelSize: 12; color: root.muted
                        }
                    }

                    Switch {
                        id: toggle
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        on: item.modelData.on
                        opacity: aansluitingen.busy === item.modelData.key ? 0.5 : 1
                        onClicked: aansluitingen.setOn(item.modelData.key, !item.modelData.on)
                    }
                }
            }
        }

        // Restart, or where these settings also live
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 14
            height: 54
            radius: 14
            color: aansluitingen.needsRestart ? root.ink : "transparent"

            property bool sure: false
            Timer { id: unsure; interval: 4000; onTriggered: parent.sure = false }

            Text {
                anchors.left: parent.left
                anchors.right: restartBtn.visible ? restartBtn.left : parent.right
                anchors.leftMargin: aansluitingen.needsRestart ? 16 : 4
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                wrapMode: Text.WordWrap
                font.family: "Inter"; font.pixelSize: 12
                color: aansluitingen.needsRestart ? "white" : root.muted
                text: aansluitingen.needsRestart
                    ? qsTr("Herstart de Pi om de wijziging te laten werken.")
                    : qsTr("Dit zijn dezelfde instellingen als in het Control Centre van Raspberry Pi.")
            }
            Btn {
                id: restartBtn
                visible: aansluitingen.needsRestart
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                primary: true
                icon: root.powerIcon
                label: parent.sure ? qsTr("Klik nog een keer") : qsTr("Nu herstarten")
                onClicked: {
                    if (parent.sure) aansluitingen.restart();
                    else { parent.sure = true; unsure.restart(); }
                }
            }
        }
    }

    // ---- right: what is connected ------------------------------------------
    Rectangle {
        anchors.left: left.right
        anchors.leftMargin: 14
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        radius: 18
        color: "white"
        border.color: root.line

        Text {
            id: title
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.leftMargin: 18
            anchors.topMargin: 16
            text: qsTr("Aangesloten")
            font.family: "Inter"; font.pixelSize: 17; font.weight: Font.Bold; color: root.ink
        }
        Btn {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            height: 30
            icon: root.refreshIcon
            label: qsTr("Opnieuw zoeken")
            onClicked: aansluitingen.refresh()
        }

        Flickable {
            anchors.top: title.bottom
            anchors.topMargin: 12
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            anchors.bottomMargin: 12
            clip: true
            contentHeight: found.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: found
                width: parent.width
                spacing: 14

                Section {
                    title: qsTr("I²C-apparaten")
                    hint: !root.live("i2c") ? qsTr("Zet I²C aan om te zoeken.")
                        : aansluitingen.i2c.length === 0 ? qsTr("Niets gevonden op pin 3 en 5.") : ""
                    rows: aansluitingen.i2c.map(d => ({ main: d.what, side: d.addr }))
                }
                Section {
                    title: qsTr("1-Wire-sensoren")
                    hint: !root.live("1wire") ? qsTr("Zet 1-Wire aan om sensoren te zien.")
                        : aansluitingen.wire.length === 0 ? qsTr("Geen sensoren gevonden op pin 7.") : ""
                    rows: aansluitingen.wire.map(d => ({ main: d.what, side: d.value }))
                }
                Section {
                    title: qsTr("Camera")
                    hint: aansluitingen.camera === "" ? qsTr("Geen camera gevonden.") : ""
                    rows: aansluitingen.camera === "" ? [] : [{ main: aansluitingen.camera, side: "" }]
                }
                Section {
                    title: qsTr("HAT (opsteekbord)")
                    hint: aansluitingen.hat === "" ? qsTr("Geen HAT gevonden.") : ""
                    rows: aansluitingen.hat === "" ? [] : [{ main: aansluitingen.hat, side: "" }]
                }
                Section {
                    visible: aansluitingen.isPi5
                    title: qsTr("PCIe")
                    hint: aansluitingen.pcie.length === 0 ? qsTr("Niets aangesloten.") : ""
                    rows: aansluitingen.pcie.map(d => ({ main: d, side: "" }))
                }
                Section {
                    title: qsTr("Deze Pi")
                    rows: [{ main: gpio.model, side: "" }]
                }
            }
        }
    }

    // One heading with what was found below it, or a hint when nothing was.
    component Section: Column {
        property string title: ""
        property string hint: ""
        property var rows: []
        width: parent ? parent.width : 0
        spacing: 6

        Text { text: parent.title; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; color: root.muted }
        Text {
            visible: parent.hint !== ""
            text: parent.hint
            font.family: "Inter"; font.pixelSize: 13; color: "#8A8FA3"
        }
        Repeater {
            model: parent.hint === "" ? parent.rows : []
            delegate: Rectangle {
                required property var modelData
                width: parent.width
                height: 34
                radius: 10
                color: "#F6F7FA"
                Text {
                    anchors.left: parent.left
                    anchors.right: side.left
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: modelData.main
                    font.family: "Inter"; font.pixelSize: 13; color: root.ink
                }
                Text {
                    id: side
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.side
                    font.family: "DejaVu Sans Mono"; font.pixelSize: 12; font.weight: Font.DemiBold
                    color: thema.dark
                }
            }
        }
    }
}

import QtQuick
import "../../common/qml"

// Page 2 of Pi Lab: switch I²C, SPI, serial and 1-Wire on or off (left),
// and see what is connected to the Pi (right).
// Texts use qsTr(); the translations are in ../i18n.
Item {
    id: root

    property string page: "interfaces"
    signal pagePicked(string value)

    readonly property color ink: theme.ink
    readonly property color muted: theme.muted
    readonly property color line: theme.line
    readonly property string refreshIcon: "M20 11a8 8 0 1 0-2.3 5.7M20 4v7h-7"

    function live(key) {
        const i = interfaces.items.find(x => x.key === key);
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
        color: theme.card
        border.color: root.line

        Tabs {
            id: tabs
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: 10
            value: root.page
            onPicked: v => root.pagePicked(v)
        }

        InterfaceSwitches {
            anchors.top: tabs.bottom
            anchors.topMargin: 14
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 14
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
        color: theme.card
        border.color: root.line

        Text {
            id: title
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.leftMargin: 18
            anchors.topMargin: 16
            text: qsTr("Connected")
            font.family: "Inter"; font.pixelSize: Math.round(17 * theme.textScale); font.weight: Font.Bold; color: root.ink
        }
        Btn {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            height: 30
            icon: root.refreshIcon
            label: qsTr("Search again")
            onClicked: interfaces.refresh()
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
                    title: qsTr("I²C devices")
                    hint: !root.live("i2c") ? qsTr("Turn I²C on to search.")
                        : interfaces.i2c.length === 0 ? qsTr("Nothing found on pins 3 and 5.") : ""
                    rows: interfaces.i2c.map(d => ({ main: d.what, side: d.addr }))
                }
                Section {
                    title: qsTr("1-Wire sensors")
                    hint: !root.live("1wire") ? qsTr("Turn 1-Wire on to see sensors.")
                        : interfaces.wire.length === 0 ? qsTr("No sensors found on pin 7.") : ""
                    rows: interfaces.wire.map(d => ({ main: d.what, side: d.value }))
                }
                Section {
                    title: qsTr("Camera")
                    hint: interfaces.camera === "" ? qsTr("No camera found.") : ""
                    rows: interfaces.camera === "" ? [] : [{ main: interfaces.camera, side: "" }]
                }
                Section {
                    title: qsTr("HAT (add-on board)")
                    hint: interfaces.hat === "" ? qsTr("No HAT found.") : ""
                    rows: interfaces.hat === "" ? [] : [{ main: interfaces.hat, side: "" }]
                }
                Section {
                    visible: interfaces.isPi5
                    title: qsTr("PCIe")
                    hint: interfaces.pcie.length === 0 ? qsTr("Nothing connected.") : ""
                    rows: interfaces.pcie.map(d => ({ main: d, side: "" }))
                }
                Section {
                    title: qsTr("This Pi")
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

        Text { text: parent.title; font.family: "Inter"; font.pixelSize: Math.round(12 * theme.textScale); font.weight: Font.DemiBold; color: root.muted }
        Text {
            visible: parent.hint !== ""
            text: parent.hint
            font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.faint
        }
        Repeater {
            model: parent.hint === "" ? parent.rows : []
            delegate: Rectangle {
                required property var modelData
                width: parent.width
                height: 34
                radius: 10
                color: theme.subtle
                Text {
                    anchors.left: parent.left
                    anchors.right: side.left
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: modelData.main
                    font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: root.ink
                }
                Text {
                    id: side
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.side
                    font.family: "DejaVu Sans Mono"; font.pixelSize: Math.round(12 * theme.textScale); font.weight: Font.DemiBold
                    color: theme.dark
                }
            }
        }
    }
}

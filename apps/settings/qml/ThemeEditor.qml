import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"
import "../../../shell" as Shell

// Changing the colours of a theme: a picture of the result, a dot for every colour, and
// sliders for the colour that is chosen. The work is in themeeditor.py (`editor`).
Rectangle {
    id: root
    readonly property var c: editor.flatColours
    property bool night: theme.isDark
    readonly property string chosenLabel: {
        for (const group of groups) for (const p of group.parts) if (p.key === editor.key) return p.label;
        return "";
    }
    function scene(prefix) {
        return [{ key: prefix + "sky1", label: qsTr("Sky, top") }, { key: prefix + "sky2", label: qsTr("Sky, middle") }, { key: prefix + "sky3", label: qsTr("Sky, horizon") },
                { key: prefix + "sun", label: prefix ? qsTr("Moon") : qsTr("Sun") },
                { key: prefix + "hill1", label: qsTr("Hills, far away") }, { key: prefix + "hill2", label: qsTr("Hills, middle") }, { key: prefix + "hill3", label: qsTr("Hills, close by") }];
    }
    readonly property var groups: [
        { title: qsTr("Theme"), parts: [{ key: "accent", label: qsTr("Theme colour") }, { key: "dark", label: qsTr("Dark shade") }, { key: "soft", label: qsTr("Light shade") }] },
        { title: qsTr("Landscape by day"), parts: scene("") },
        { title: qsTr("Landscape at night"), parts: scene("night.") }]

    width: parent ? parent.width : 600
    implicitHeight: body.implicitHeight + 32
    radius: theme.radiusCard
    color: theme.window
    border.color: theme.line

    component Label: Text { font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted }
    component Field: TextField {
        EditMenu {}
        height: theme.heightControl; color: theme.ink
        font.family: "Inter"; font.pixelSize: theme.textBody
        background: Rectangle { radius: theme.radiusControl; color: theme.card; border.color: parent.activeFocus ? theme.accent : theme.line }
    }
    component Line: Row {
        property string label
        property alias value: slider.value
        property alias trackGradient: slider.trackGradient
        property string what
        spacing: 10
        Label { width: Math.round(80 * theme.textScale); anchors.verticalCenter: parent.verticalCenter; text: parent.label }
        Slider { id: slider; name: root.chosenLabel + ", " + parent.label; width: 210; anchors.verticalCenter: parent.verticalCenter; onMoved: v => editor.slide(parent.what, v) }
    }

    Column {
        id: body
        x: 16; y: 16
        width: parent.width - 32
        spacing: 14

        // What it looks like
        Item {
            id: preview
            // Large letters or a small window: the samples go under the picture
            readonly property bool narrow: width - 326 < choices.implicitWidth
            width: parent.width; height: narrow ? 180 + choices.implicitHeight : 170
            Shell.Landscape {
                width: 302; height: 170      // the shape of a screen: all of the sky and the hills
                colors: root.night ? editor.colours.night : editor.colours
                night: root.night
                Corners { radius: theme.radiusControl; color: root.color }
            }
            Column {
                id: choices
                x: preview.narrow ? 0 : 326
                y: preview.narrow ? 180 : Math.round((preview.height - height) / 2)
                spacing: 12
                Seg {
                    width: Math.max(210, implicitWidth); name: qsTr("Preview")
                    options: [{ value: "day", label: qsTr("Day") }, { value: "night", label: qsTr("Night") }]
                    value: root.night ? "night" : "day"
                    onPicked: v => root.night = v === "night"
                }
                Rectangle {
                    width: sampleA.width + 28; height: 32; radius: theme.radiusCard; color: root.c.accent
                    Text { id: sampleA; anchors.centerIn: parent; text: qsTr("Button"); color: "white"; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold }
                }
                Rectangle {
                    width: sampleB.width + 28; height: 32; radius: theme.radiusCard; color: root.c.soft
                    Text { id: sampleB; anchors.centerIn: parent; text: qsTr("Chosen"); color: root.c.dark; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold }
                }
            }
        }

        Flow {          // next to each other where there is room
            width: parent.width
            spacing: 24
            Column {        // a dot for every colour
                id: dots
                spacing: 10
                Repeater {
                    model: root.groups
                    delegate: Column {
                        id: group
                        required property var modelData
                        spacing: 5
                        Label { text: group.modelData.title }
                        Row {
                            spacing: 6
                            Repeater {
                                model: group.modelData.parts
                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property string partKey: modelData.key
                                    readonly property bool chosen: editor.key === partKey
                                    function pick() { editor.pick(partKey); if (!["accent", "dark", "soft"].includes(partKey)) root.night = partKey.startsWith("night."); }
                                    width: 28; height: 28; radius: theme.radiusCard
                                    color: root.c[partKey]
                                    border.width: chosen ? 3 : 1
                                    border.color: chosen ? theme.ink : theme.track
                                    activeFocusOnTab: true
                                    Accessible.role: Accessible.RadioButton
                                    Accessible.name: modelData.label
                                    Accessible.checkable: true
                                    Accessible.checked: chosen
                                    Accessible.onPressAction: pick()
                                    Keys.onSpacePressed: pick()
                                    Keys.onReturnPressed: pick()
                                    FocusRing {}
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: parent.pick() }
                                }
                            }
                        }
                    }
                }
            }
            Column {        // the chosen colour
                spacing: 4
                Row {
                    spacing: 10
                    Text {
                        width: Math.round(170 * theme.textScale); elide: Text.ElideRight
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.chosenLabel
                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                    }
                    Field {
                        id: hex
                        objectName: "hex"
                        width: 100; maximumLength: 7
                        text: editor.colour
                        Accessible.name: qsTr("Colour code")
                        onEditingFinished: { if (text !== editor.colour) editor.type(text); text = Qt.binding(() => editor.colour); }
                    }
                }
                Line {
                    label: qsTr("Colour"); what: "hue"; value: editor.hue
                    trackGradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "#FF0000" } GradientStop { position: 1 / 6; color: "#FFFF00" } GradientStop { position: 2 / 6; color: "#00FF00" }
                        GradientStop { position: 3 / 6; color: "#00FFFF" } GradientStop { position: 4 / 6; color: "#0000FF" } GradientStop { position: 5 / 6; color: "#FF00FF" }
                        GradientStop { position: 1; color: "#FF0000" }
                    }
                }
                Line {
                    label: qsTr("Strength"); what: "strength"; value: editor.strength
                    trackGradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Qt.hsla(editor.hue, 0, editor.light, 1) }
                        GradientStop { position: 1; color: Qt.hsla(editor.hue, 1, editor.light, 1) }
                    }
                }
                Line {
                    label: qsTr("Lightness"); what: "light"; value: editor.light
                    trackGradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "black" }
                        GradientStop { position: 0.5; color: Qt.hsla(editor.hue, editor.strength, 0.5, 1) }
                        GradientStop { position: 1; color: "white" }
                    }
                }
            }
        }
        Text {
            width: parent.width; wrapMode: Text.WordWrap
            text: editor.warning || qsTr("Start with the theme colour: the other colours move along, until you change them yourself.")
            font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: editor.warning ? Font.DemiBold : Font.Normal
            color: editor.warning ? theme.dark : theme.muted
        }
        Flow {
            width: parent.width
            spacing: 8
            Field {
                id: ownName
                objectName: "themeName"
                width: 170; maximumLength: 30
                text: look.suggestedName
                Accessible.name: qsTr("Name of the theme")
                onAccepted: editor.save(text)
            }
            Btn { primary: true; label: qsTr("Save as my theme"); onClicked: editor.save(ownName.text) }
            Btn { label: qsTr("Start again"); onClicked: editor.start() }
            Btn { label: qsTr("Cancel"); onClicked: editor.close() }
        }
    }
}

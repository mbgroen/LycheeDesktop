import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"
import "../../common/qml/A11y.js" as A11y

// A drop-down list with a search field, for long lists like time zones.
Item {
    id: root

    property var options: []        // [{ value, label }]
    property string value: ""
    property string placeholder: ""   // shown while nothing is chosen
    property bool busy: false
    signal picked(string value)

    implicitWidth: 280
    implicitHeight: 36
    opacity: busy ? 0.5 : 1

    readonly property string label: {
        const o = options.find(x => x.value === value);
        return o ? o.label : (value || placeholder);
    }

    property string name: ""     // for the screen reader; else the title of the setting
    readonly property real radius: 11
    function open() {
        if (busy) return;
        search.text = "";
        popup.open();
        list.currentIndex = Math.max(0, options.findIndex(o => o.value === value));
        if (search.visible) search.forceActiveFocus(); else list.forceActiveFocus();
    }
    activeFocusOnTab: true
    Accessible.role: Accessible.ComboBox
    Accessible.name: A11y.nameFor(root, root.name) + ": " + label
    Accessible.onPressAction: open()
    Keys.onSpacePressed: open()
    Keys.onReturnPressed: open()
    Keys.onDownPressed: open()
    FocusRing {}

    Rectangle {
        anchors.fill: parent
        radius: 11
        color: area.containsMouse ? theme.soft : theme.field
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            anchors.left: parent.left
            anchors.right: arrow.left
            anchors.leftMargin: 14
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            elide: Text.ElideRight
            font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale); color: theme.dark
        }
        Text {
            id: arrow
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: "⌄"
            font.pixelSize: Math.round(16 * theme.textScale); color: theme.dark
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.open()
        }
    }

    Popup {
        id: popup
        y: root.height + 4
        width: Math.max(root.width, 300)
        height: 320
        padding: 8
        focus: true
        onClosed: root.forceActiveFocus()
        background: Rectangle { radius: 14; color: theme.card; border.color: theme.line }

        TextField {
            id: search
            visible: root.options.length > 12
            width: parent.width
            height: visible ? 34 : 0
            placeholderText: qsTr("Search")
            font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale)
            background: Rectangle { radius: 9; color: theme.subtle }
            Accessible.name: placeholderText
            Keys.onDownPressed: list.forceActiveFocus()
            onAccepted: list.pick()
        }
        ListView {
            id: list
            anchors.top: search.bottom
            anchors.topMargin: search.visible ? 6 : 0
            anchors.bottom: parent.bottom
            width: parent.width
            clip: true
            model: {
                const q = search.text.toLowerCase();
                return q === "" ? root.options
                    : root.options.filter(o => o.label.toLowerCase().includes(q) || o.value.toLowerCase().includes(q));
            }
            ScrollBar.vertical: ScrollBar {}
            function pick() {
                const o = model[currentIndex];
                popup.close();
                if (o && o.value !== root.value) root.picked(o.value);
            }
            Keys.onReturnPressed: pick()
            Keys.onSpacePressed: pick()
            delegate: Rectangle {
                required property var modelData
                readonly property bool reached: list.activeFocus && ListView.isCurrentItem
                Accessible.role: Accessible.ListItem
                Accessible.name: modelData.label
                Accessible.focusable: true
                Accessible.focused: reached
                Accessible.selected: modelData.value === root.value
                border.width: reached ? 2 : 0
                border.color: theme.dark
                width: list.width
                height: 32
                radius: 8
                color: modelData.value === root.value ? theme.soft : (rowArea.containsMouse ? theme.subtle : "transparent")
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 10
                    width: parent.width - 20
                    elide: Text.ElideRight
                    text: modelData.label
                    font.family: "Inter"; font.pixelSize: Math.round(13 * theme.textScale)
                    color: modelData.value === root.value ? theme.dark : theme.ink
                }
                MouseArea {
                    id: rowArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { popup.close(); if (modelData.value !== root.value) root.picked(modelData.value); }
                }
            }
        }
    }
}

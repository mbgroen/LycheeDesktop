import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// A size between two others, in bytes: with a slider, or typed in GB.
Row {
    id: picker

    property real from: 0
    property real to: 1
    property real size: 0
    property bool active: true
    readonly property real gb: 1024 * 1024 * 1024
    spacing: 12

    function set(bytes) { size = Math.max(from, Math.min(to, Math.round(bytes / 1048576) * 1048576)); }
    function show() { number.text = Number(size / gb).toLocaleString(Qt.locale(), "f", 1).split(Qt.locale().groupSeparator).join(""); }
    function read() {
        let typed = NaN;
        try { typed = Number.fromLocaleString(Qt.locale(), number.text); } catch (e) { }
        // Typed as it was shown: keep the exact size, so "all of it" stays all of it
        const shown = Number(size / gb).toLocaleString(Qt.locale(), "f", 1).split(Qt.locale().groupSeparator).join("");
        if (!isNaN(typed) && number.text !== shown) set(typed * gb);
        show();
    }
    onSizeChanged: if (!number.activeFocus) show()

    Slider {
        objectName: "sizeSlider"
        width: Math.max(120, Math.min(280, picker.width - number.width - unit.width - 24))
        anchors.verticalCenter: parent.verticalCenter
        enabled: picker.active
        name: qsTr("Size")
        value: picker.to > picker.from ? (picker.size - picker.from) / (picker.to - picker.from) : 1
        onMoved: (v) => { picker.set(picker.from + v * (picker.to - picker.from)); picker.show(); }
    }
    Basic.TextField {
        id: number
        objectName: "size"
        EditMenu {}
        width: Math.round(90 * Math.max(1, theme.textScale))
        height: Math.round(36 * Math.max(1, theme.textScale))
        enabled: picker.active
        horizontalAlignment: TextInput.AlignRight
        inputMethodHints: Qt.ImhFormattedNumbersOnly
        Accessible.name: qsTr("Size in GB")
        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
        background: Rectangle { radius: theme.radiusControl; color: theme.field; border.width: number.activeFocus ? 2 : 0; border.color: theme.accent }
        onEditingFinished: picker.read()
    }
    Text {
        id: unit
        anchors.verticalCenter: parent.verticalCenter
        text: drives.sizeText(picker.gb).split(/\s/).pop()       // ГБ, Go, Gt…
        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
    }
}

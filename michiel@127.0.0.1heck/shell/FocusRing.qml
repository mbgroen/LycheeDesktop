import QtQuick

// The line around a control you reached with the Tab key; the screen reader says its name.
Rectangle {
    property Item control: parent
    anchors.fill: control
    anchors.margins: -3
    radius: (control && control.radius !== undefined ? control.radius : control ? control.height / 2 : 0) + 3
    visible: control && control.activeFocus
    function sayIt() {
        if (!visible || !Accessibility.screenReader) return;
        const c = control, state = c.on === undefined ? "" : c.on ? I18n.tr("on") : I18n.tr("off");
        Speech.say([c.Accessible.name, state, c.Accessible.description].filter(t => t).join(", "));
    }
    onVisibleChanged: sayIt()
    Connections { target: control; ignoreUnknownSignals: true; function onOnChanged() { sayIt(); } function onValueChanged() { sayIt(); } }
    color: "transparent"
    border.width: 2
    border.color: Theme.accentDark
}

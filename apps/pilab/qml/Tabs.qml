import QtQuick
import "../../common/qml"

// The pages of Pi Lab, above the cards.
Seg {
    width: Math.max(290, implicitWidth)
    name: "Pi Lab"
    options: [{ value: "pins", label: qsTr("Pins") }, { value: "interfaces", label: qsTr("Interfaces") }, { value: "projects", label: qsTr("Projects") }]
}

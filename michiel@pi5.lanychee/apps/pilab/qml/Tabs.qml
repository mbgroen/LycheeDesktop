import QtQuick
import "../../common/qml"

// The pages of Pi Lab. Shown in the top-left corner of each page.
Seg {
    width: 330
    implicitHeight: 30
    options: [{ value: "pins", label: qsTr("Pins") }, { value: "interfaces", label: qsTr("Interfaces") }, { value: "projects", label: qsTr("Projects") }]
}

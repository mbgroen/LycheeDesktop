import QtQuick

// The pages of Pi Lab. Shown in the top-left corner of each page.
Seg {
    width: 330
    implicitHeight: 30
    options: [{ value: "pins", label: qsTr("Pinnen") }, { value: "interfaces", label: qsTr("Aansluitingen") }, { value: "projects", label: qsTr("Projecten") }]
}

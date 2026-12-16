import QtQuick

// The pages of Pi Lab. Shown in the top-left corner of each page.
Seg {
    width: 330
    implicitHeight: 30
    options: [{ value: "pinnen", label: qsTr("Pinnen") }, { value: "aansluitingen", label: qsTr("Aansluitingen") }, { value: "projecten", label: qsTr("Projecten") }]
}

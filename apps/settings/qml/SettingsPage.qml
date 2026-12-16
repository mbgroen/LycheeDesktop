import QtQuick

// A page that scrolls when its settings do not fit.
Flickable {
    default property alias content: column.data
    contentHeight: column.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Column {
        id: column
        width: parent.width
        spacing: 0
    }
}

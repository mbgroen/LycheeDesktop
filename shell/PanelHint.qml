import QtQuick

// A quiet line of explanation, or the name of a group, in the quick panel.
Text {
    property bool group: false
    width: parent.width
    leftPadding: 8; rightPadding: 8
    topPadding: group ? 10 : 2; bottomPadding: 6
    wrapMode: Text.WordWrap
    color: Theme.inkMuted
    font { family: Theme.font; pixelSize: Theme.textHint; weight: group ? Font.DemiBold : Font.Normal }
}

import QtQuick

// The page Sound of the quick panel: where sound goes, and AirPlay speakers on the network.
Column {
    id: root
    spacing: 2

    Repeater {
        model: Audio.outputs
        PanelRow {
            required property var modelData
            width: root.width
            current: Audio.sink === modelData
            icon: current ? Icons.check : Icons.volume
            iconColor: current ? Theme.accentDark : Theme.inkMuted
            title: Audio.nameOf(modelData)
            onClicked: Audio.choose(modelData)
        }
    }
    PanelHint { visible: Audio.outputs.length === 0; text: I18n.tr("No speakers") }

    Item { width: 1; height: 8 }
    PanelSwitch {
        width: parent.width
        title: I18n.tr("AirPlay speakers")
        detail: Audio.airplay ? I18n.tr("AirPlay speakers on your network show up in this list.") : I18n.tr("Play on speakers such as a receiver or AirPort Express.")
        on: Audio.airplay
        onClicked: Audio.setAirplay(!Audio.airplay)
    }
}

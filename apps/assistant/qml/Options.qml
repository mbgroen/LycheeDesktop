import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// What counts for the conversation that is open: the model, the internet, thinking and the extensions.
Flickable {
    id: root
    contentHeight: all.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Basic.ScrollBar.vertical: ScrollLine { flick: root }
    onVisibleChanged: if (visible) contentY = 0
    readonly property bool idle: crew.busy === ""
    signal setup()

    component Heading: Text { width: parent.width; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.Bold; color: theme.ink; Accessible.role: Accessible.Heading; Accessible.name: text }
    component Words: Text { width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.PlainText; font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted; Accessible.role: Accessible.StaticText; Accessible.name: text }

    // What has the keyboard stays in sight
    readonly property Item reached: Window.activeFocusItem
    onReachedChanged: {
        for (let p = reached; p; p = p.parent) if (p === all) {
            const y = reached.mapToItem(all, 0, 0).y;
            contentY = Math.max(0, Math.min(Math.max(contentY, y + reached.height + 12 - height), y - 12));
            return;
        }
    }

    Column {
        id: all
        width: Math.min(root.width - 4, 620)
        x: 2
        spacing: 12
        opacity: root.idle ? 1 : 0.6

        Words { text: qsTr("These choices count for this conversation only. A new conversation begins with the standard ones.") }

        Heading { topPadding: 6; text: qsTr("Model") }
        Choice {
            objectName: "modelHere"
            name: qsTr("Model")
            width: Math.min(parent.width, 420)
            busy: !root.idle
            options: crew.models
            value: crew.modelHere
            onPicked: (v) => crew.chatModel(v)
        }
        Words { objectName: "blind"; visible: crew.blindHere; text: qsTr("This model cannot look at pictures.") }

        Heading { topPadding: 6; text: qsTr("Internet") }
        Seg {
            objectName: "internet"
            name: qsTr("Internet")
            width: Math.min(implicitWidth, parent.width)
            options: [{ value: "off", label: qsTr("Off") }, { value: "extensions", label: qsTr("Only extensions") }, { value: "on", label: qsTr("On") }]
            value: crew.internet
            onPicked: (v) => { if (root.idle) crew.chatInternet(v) }
        }
        Words {
            objectName: "internetWords"
            text: crew.internet === "off" ? qsTr("Nothing in this conversation can use the internet, extensions neither. An extension with a web address does not take part. Only your questions still go to the provider of the model.")
                : crew.internet === "on" ? qsTr("Commands of Pit Crew can use the internet and your home network, and extensions where you allowed it.")
                : qsTr("Pit Crew itself has no internet. An extension has it only where you allowed it.")
        }
        WarnBox {
            visible: crew.internet === "on"
            width: parent.width
            title: qsTr("A command can now send things away")
            text: qsTr("What Pit Crew can read, a command could send to the internet. So look closely at what it asks before you allow it.")
        }

        Heading { topPadding: 6; visible: crew.canThink; text: qsTr("Thinking") }
        Seg {
            objectName: "effort"
            visible: crew.canThink
            name: qsTr("Thinking")
            width: Math.min(implicitWidth, parent.width)
            options: [{ value: "low", label: qsTr("Short") }, { value: "", label: qsTr("Standard") }, { value: "high", label: qsTr("Long") }]
            value: crew.effort
            onPicked: (v) => { if (root.idle) crew.chatEffort(v) }
        }
        Words { visible: crew.canThink; text: qsTr("Thinking longer helps with difficult questions, but it takes more time and can cost more. Not every model can choose.") }

        Heading { topPadding: 6; visible: crew.addonsHere.length > 0; text: qsTr("Extensions") }
        Column {
            visible: crew.addonsHere.length > 0
            width: parent.width
            Repeater {
                model: crew.addonsHere.length
                Setting {
                    id: row
                    required property int index
                    readonly property var addon: crew.addonsHere[index] || ({ id: "", name: "", about: "", on: false, internet: false })
                    title: addon.name
                    hint: crew.internet === "off" && addon.internet ? qsTr("It needs the internet, which is off here.") : addon.about
                    Switch { objectName: "addonHere"; on: row.addon.on; onClicked: if (root.idle) crew.chatAddon(row.addon.id, !on) }
                }
            }
        }

        Heading { topPadding: 6; text: qsTr("Folder") }
        Words { text: qsTr("Pit Crew works in %1, in every conversation. Files that you add to a question it can only read.").arg(crew.folder) }
        Btn { label: qsTr("Key, model and folder"); onClicked: root.setup() }
        Item { width: 1; height: 4 }
    }
}

import QtQuick
import "../../common/qml"

// Which app opens web pages, mail, music and so on, and any single file type; and
// what happens when a drive is plugged in (the app Drives has a button that opens that part).
SettingsPage {
    id: page
    readonly property var type: defaults.type

    // Asked for by name (settings.py --defaults --plugged)
    Timer {
        interval: 50; running: win.part === "plugged"
        onTriggered: { page.contentY = Math.max(0, page.contentHeight - page.height); pluggedChoice.forceActiveFocus(); win.part = ""; }
    }

    Repeater {
        model: [
            { key: "web", title: qsTr("Web browser"), hint: qsTr("Web pages and links in other apps.") },
            { key: "mail", title: qsTr("Mail"), hint: qsTr("Mail addresses you click on.") },
            { key: "music", title: qsTr("Music"), hint: qsTr("Sound files, such as MP3 and FLAC.") },
            { key: "video", title: qsTr("Video"), hint: qsTr("Films and clips, such as MP4 and MKV.") },
            { key: "pictures", title: qsTr("Pictures"), hint: qsTr("Photos and images, such as JPEG and PNG.") },
            { key: "pdf", title: "PDF", hint: "" },
            { key: "text", title: qsTr("Text"), hint: qsTr("Plain text files. Program code can have its own app, see below.") }
        ]
        Setting {
            id: row
            required property var modelData
            readonly property var kind: defaults.kinds[modelData.key]
            title: modelData.title
            hint: kind.options.length === 0 ? qsTr("No installed app opens this. Market has apps for it.") : modelData.hint
            Choice {
                visible: row.kind.options.length > 0
                width: 260
                options: row.kind.options
                value: row.kind.value
                placeholder: qsTr("Choose an app")
                onPicked: (v) => defaults.setKind(row.modelData.key, v)
            }
        }
    }

    Text {
        topPadding: 22; bottomPadding: 4
        text: qsTr("One file type")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Setting {
        title: qsTr("File type")
        hint: qsTr("For a type that should open in another app than the rest.")
        Choice {
            width: 300
            options: defaults.types
            value: page.type.type
            placeholder: qsTr("Choose a file type")
            onPicked: (v) => defaults.chooseType(v)
        }
    }
    Setting {
        visible: page.type.type !== ""
        title: qsTr("Opens with")
        hint: qsTr("The apps made for this type come first.")
        Column {
            spacing: 8
            Choice {
                width: 300
                options: page.type.options
                value: page.type.value
                placeholder: qsTr("Choose an app")
                onPicked: (v) => defaults.setType(v)
            }
            Btn {
                anchors.right: parent.right
                visible: page.type.own
                label: qsTr("Back to the standard app")
                onClicked: defaults.resetType()
            }
        }
    }

    Text {
        topPadding: 22; bottomPadding: 4
        text: qsTr("When you plug in a drive")
        font.family: "Inter"; font.pixelSize: Math.round(16 * theme.textScale); font.weight: Font.Bold; color: theme.ink
    }
    Setting {
        title: qsTr("USB drive, stick or memory card")
        hint: defaults.plugged === "open" ? qsTr("Its folder opens in Files.")
            : defaults.plugged === "tell" ? qsTr("A notification with buttons to open and eject it.")
            : qsTr("You open it yourself, in Files or in the app Drives.")
        Choice {
            id: pluggedChoice
            objectName: "plugged"
            width: 260
            options: [{ value: "tell", label: qsTr("Show a notification") },
                      { value: "open", label: qsTr("Open it in Files") },
                      { value: "nothing", label: qsTr("Do nothing") }]
            value: defaults.plugged
            onPicked: (v) => defaults.setPlugged(v)
        }
    }
}

import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../common/qml"

// The provider with its key, the model and the folder.
Flickable {
    id: root
    contentHeight: all.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Basic.ScrollBar.vertical: ScrollLine { flick: root }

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
        opacity: crew.busy === "" ? 1 : 0.6

        Words { text: qsTr("Pit Crew works with a model on the internet. For that you need a key: a long code that you make on the website of the provider.") }
        Heading { topPadding: 6; text: qsTr("Provider") }
        Seg {
            objectName: "provider"
            name: qsTr("Provider")
            width: Math.min(implicitWidth, parent.width)
            options: [{ value: "openrouter", label: "OpenRouter" }, { value: "anthropic", label: "Anthropic" }, { value: "openai", label: "OpenAI" }]
            value: crew.provider
            onPicked: (v) => { key.clear(); crew.chooseProvider(v) }
        }
        Words {
            text: crew.provider === "openrouter" ? qsTr("Free, with an account but without a subscription. You get about 50 questions a day, and every step that Pit Crew takes counts as one. Only free models are used, so it never costs money.")
                : qsTr("You pay %1 for what you use, also when you have a subscription there. Set a limit for the costs on their website.").arg(crew.providerName)
        }

        Heading { topPadding: 6; text: qsTr("Key") }
        Words { visible: crew.hasKey; text: qsTr("Your key of %1 is in the keyring of this Pi. Pit Crew itself cannot read it.").arg(crew.providerName) }
        LoginField {
            id: key
            objectName: "key"
            visible: !crew.hasKey
            width: parent.width
            secret: true
            font.pixelSize: theme.textBody
            placeholderText: qsTr("Paste your key of %1 here").arg(crew.providerName)
            onAccepted: save.clicked()
        }
        Flow {
            width: parent.width
            spacing: 10
            Btn {
                id: save
                objectName: "save"
                visible: !crew.hasKey
                primary: true
                opacity: key.text.trim() !== "" && crew.busy === "" ? 1 : 0.5
                label: crew.busy === "checking" ? qsTr("Checking…") : qsTr("Check and save")
                onClicked: if (key.text.trim() !== "") crew.saveKey(key.text)
            }
            Btn { visible: !crew.hasKey; label: qsTr("Make a key…"); onClicked: crew.keyPage() }
            Btn { objectName: "removeKey"; visible: crew.hasKey; label: qsTr("Remove the key"); onClicked: crew.removeKey() }
        }
        Connections { target: crew; function onDone() { key.clear() } }

        Heading { topPadding: 6; visible: crew.hasKey; text: qsTr("Model") }
        Choice {
            objectName: "model"
            visible: crew.hasKey
            name: qsTr("Model")
            width: Math.min(parent.width, 420)
            busy: crew.busy !== ""
            options: crew.models
            value: crew.chosenModel
            onPicked: (v) => crew.chooseModel(v)
        }
        Words { visible: crew.hasKey; text: qsTr("A smaller model is faster and uses less; a larger one is better at difficult tasks.") }

        Heading { topPadding: 6; text: qsTr("Folder") }
        Words { text: qsTr("Pit Crew can only see and change the files in this folder, and has no internet itself. Keep a copy of files you cannot miss.") }
        Flow {
            width: parent.width
            spacing: 10
            Text {
                width: Math.min(implicitWidth, parent.width); height: theme.heightControl; verticalAlignment: Text.AlignVCenter; elide: Text.ElideMiddle; textFormat: Text.PlainText
                text: crew.folder; font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                Accessible.role: Accessible.StaticText; Accessible.name: text
            }
            Btn { objectName: "folder"; label: qsTr("Choose…"); onClicked: crew.chooseFolder() }
            Btn { visible: crew.hasKey; label: qsTr("Open folder"); onClicked: crew.openFolder() }
        }

        WarnBox {
            width: parent.width
            title: qsTr("What Pit Crew reads goes to the provider")
            text: qsTr("Your questions and the files it reads are sent to %1. Do not use it for passwords or for things of others that are private. An answer can be wrong, so check what matters.").arg(crew.providerName)
        }
        Item { width: 1; height: 4 }
    }
}

import QtQuick
import QtQuick.Controls.Basic
import "../../common/qml"

// How you log in yourself, the people who can log in and the groups they are in. An
// administrator unlocks the page with their own password, like on a Mac;
// everyone else sees who is here.
SettingsPage {
    id: page

    property bool adding: false
    property string open: ""          // the person whose card is open
    property string mode: ""          // what is open on it: edit, password or remove
    property bool nameTouched: false  // the user name was typed, not made from the full name

    Component.onCompleted: { users.refresh(); users.tryOpen(); }
    Component.onDestruction: users.lock()

    function openCard(name, what) {
        if (page.open === name && page.mode === what) { page.open = ""; page.mode = ""; return; }
        page.open = name; page.mode = what;
    }
    function closeAdd() {
        adding = false; nameTouched = false;
        addFull.text = ""; addName.text = ""; addPw.text = ""; addAgain.text = ""; addAdmin.on = false;
    }
    Connections {
        target: users
        function onDone(t) {
            if (users.busy === "" && page.adding) page.closeAdd();
            if (page.mode === "password" || page.mode === "remove") { page.open = ""; page.mode = ""; }
        }
    }

    LoginBlock {}
    PartHeading { text: qsTr("Everyone on this Pi") }

    // ---- who may change it -----------------------------------------------------
    Text {
        visible: !users.admin
        width: parent.width
        bottomPadding: 14
        wrapMode: Text.WordWrap
        text: qsTr("Only an administrator can add people, set passwords or change groups.")
        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.muted
    }
    Setting {
        visible: users.admin && !users.unlocked
        title: qsTr("Unlock to make changes")
        hint: qsTr("Type your own password. The page locks again when you leave it, or after five minutes.")
        Row {
            spacing: 8
            Field {
                id: unlockPw
                echoMode: TextInput.Password
                placeholderText: qsTr("Your password")
                onAccepted: users.unlock(text)
            }
            Btn {
                primary: true
                label: users.busy === "unlock" ? qsTr("One moment…") : qsTr("Unlock")
                onClicked: users.unlock(unlockPw.text)
            }
        }
        Connections { target: users; function onUnlockDone(ok) { unlockPw.text = ""; if (!ok) unlockPw.forceActiveFocus(); } }
    }
    Setting {
        visible: users.admin && users.unlocked
        title: qsTr("Unlocked")
        hint: qsTr("You can add people and change passwords and groups.")
        Btn { label: qsTr("Lock"); onClicked: users.lock() }
    }

    // ---- people -------------------------------------------------------------------
    Heading {
        text: qsTr("People")
        Btn {
            visible: users.unlocked && !page.adding
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            label: qsTr("Add a person…")
            onClicked: { page.adding = true; addFull.forceActiveFocus(); }
        }
    }

    Rectangle {   // a new person
        visible: page.adding && users.unlocked
        width: parent.width
        height: addColumn.implicitHeight + 28
        radius: theme.radiusCard
        color: theme.subtle
        border.color: theme.accent
        Column {
            id: addColumn
            x: 16; y: 14
            width: parent.width - 32
            spacing: 8
            Text {
                text: qsTr("A new person")
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
            }
            Flow {
                width: parent.width
                spacing: 8
                Field {
                    id: addFull
                    placeholderText: qsTr("Full name, for example Anna de Vries")
                    onTextChanged: if (!page.nameTouched) addName.text = users.nameFor(text)
                    onAccepted: addName.forceActiveFocus()
                }
                Field {
                    id: addName
                    placeholderText: qsTr("User name, for example anna")
                    onTextEdited: page.nameTouched = text !== ""
                    onAccepted: addPw.forceActiveFocus()
                }
            }
            Flow {
                width: parent.width
                spacing: 8
                Field { id: addPw; echoMode: TextInput.Password; placeholderText: qsTr("Password"); onAccepted: addAgain.forceActiveFocus() }
                Field { id: addAgain; echoMode: TextInput.Password; placeholderText: qsTr("Password again") }
            }
            Row {
                spacing: 10
                Switch { id: addAdmin; anchors.verticalCenter: parent.verticalCenter; onClicked: on = !on }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: addAdmin.on ? qsTr("Administrator: can change the whole Pi, and this page")
                                      : qsTr("Standard user: can use the Pi, not change its settings")
                    font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
                }
            }
            Row {
                spacing: 8
                Btn { label: qsTr("Cancel"); onClicked: page.closeAdd() }
                Btn {
                    primary: true
                    label: users.busy === "add" ? qsTr("One moment…") : qsTr("Add")
                    onClicked: users.add(addFull.text, addName.text, addAdmin.on, addPw.text, addAgain.text)
                }
            }
        }
    }
    Item { visible: page.adding; width: 1; height: 10 }

    Column {
        width: parent.width
        spacing: 10

        Repeater {
            model: users.people
            delegate: Rectangle {
                id: card
                required property var modelData
                readonly property var u: modelData
                readonly property bool isOpen: page.open === u.name && users.unlocked
                onIsOpenChanged: { pwA.text = ""; pwB.text = ""; }   // a password never stays in a field
                width: parent.width
                height: cardColumn.implicitHeight + 28
                radius: theme.radiusCard
                color: theme.subtle
                border.color: theme.line

                Column {
                    id: cardColumn
                    x: 16; y: 14
                    width: parent.width - 32
                    spacing: 12

                    Item {
                        width: parent.width
                        height: Math.max(info.implicitHeight, buttons.height)
                        Row {
                            id: info
                            spacing: 12
                            anchors.left: parent.left
                            anchors.right: buttons.left
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            Rectangle {   // the first letter, as on the login screen
                                width: 40; height: 40; radius: theme.radiusPanel
                                color: theme.soft
                                anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    anchors.centerIn: parent
                                    text: card.u.label.charAt(0).toUpperCase()
                                    font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.dark
                                }
                            }
                            Column {
                                width: parent.width - 52
                                spacing: 2
                                anchors.verticalCenter: parent.verticalCenter
                                Row {
                                    spacing: 8
                                    Text {
                                        text: card.u.label
                                        font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                                    }
                                    Badge { visible: card.u.me; text: qsTr("You") }
                                }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: card.u.name + " · " + (card.u.admin ? qsTr("Administrator") : qsTr("Standard user"))
                                    font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
                                }
                            }
                        }
                        Row {
                            id: buttons
                            visible: users.unlocked
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8
                            Btn {
                                label: qsTr("Edit…")
                                primary: card.isOpen && page.mode === "edit"
                                onClicked: { page.openCard(card.u.name, "edit"); fullField.text = card.u.label; }
                            }
                            Btn {
                                label: qsTr("Password…")
                                primary: card.isOpen && page.mode === "password"
                                onClicked: { page.openCard(card.u.name, "password"); pwA.text = ""; pwB.text = ""; if (page.open) pwA.forceActiveFocus(); }
                            }
                            Btn {
                                visible: !card.u.me
                                label: qsTr("Remove…")
                                primary: card.isOpen && page.mode === "remove"
                                onClicked: page.openCard(card.u.name, "remove")
                            }
                        }
                    }

                    // the name shown at login, and the groups
                    Column {
                        visible: card.isOpen && page.mode === "edit"
                        x: 52
                        width: parent.width - 52
                        spacing: 10
                        Row {
                            spacing: 8
                            Field { id: fullField; placeholderText: qsTr("Full name"); onAccepted: users.setFullName(card.u.name, text) }
                            Btn { label: qsTr("Rename"); onClicked: users.setFullName(card.u.name, fullField.text) }
                        }
                        Text {
                            text: qsTr("Groups: what %1 may do").arg(card.u.label)
                            font.family: "Inter"; font.pixelSize: theme.textHint; font.weight: Font.DemiBold; color: theme.ink
                        }
                        Repeater {
                            model: users.groups
                            delegate: Item {
                                required property var modelData
                                readonly property bool member: card.u.groups.indexOf(modelData.name) >= 0
                                width: parent.width
                                height: Math.max(groupSwitch.height, groupTexts.implicitHeight)
                                Switch {
                                    id: groupSwitch
                                    on: parent.member
                                    opacity: users.busy === "member" ? 0.5 : 1
                                    anchors.verticalCenter: parent.verticalCenter
                                    onClicked: users.setMember(card.u.name, modelData.name, !parent.member)
                                }
                                Column {
                                    id: groupTexts
                                    anchors.left: groupSwitch.right; anchors.leftMargin: 12
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text {
                                        text: modelData.name
                                        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
                                    }
                                    Text {
                                        visible: modelData.about !== ""
                                        width: parent.width; wrapMode: Text.WordWrap
                                        text: modelData.about
                                        font.family: "Inter"; font.pixelSize: theme.textSmall; color: theme.muted
                                    }
                                }
                            }
                        }
                    }

                    // a new password, without knowing the old one
                    Column {
                        visible: card.isOpen && page.mode === "password"
                        x: 52
                        spacing: 8
                        Text {
                            text: card.u.me ? qsTr("A new password for you. You need it to log in, for VNC and for sudo.")
                                            : qsTr("A new password for %1. Tell them, so they can log in.").arg(card.u.label)
                            font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
                        }
                        Flow {
                            width: parent.width
                            spacing: 8
                            Field { id: pwA; echoMode: TextInput.Password; placeholderText: qsTr("New password"); onAccepted: pwB.forceActiveFocus() }
                            Field { id: pwB; echoMode: TextInput.Password; placeholderText: qsTr("New password again"); onAccepted: users.setPassword(card.u.name, pwA.text, pwB.text) }
                            Btn {
                                primary: true
                                label: users.busy === "password" ? qsTr("One moment…") : qsTr("Set")
                                onClicked: users.setPassword(card.u.name, pwA.text, pwB.text)
                            }
                        }
                    }

                    // removing someone: their files stay, or go too
                    Column {
                        visible: card.isOpen && page.mode === "remove"
                        x: 52
                        width: parent.width - 52
                        spacing: 8
                        Text {
                            width: parent.width; wrapMode: Text.WordWrap
                            text: qsTr("Remove %1? They can no longer log in. Their files are in /home/%2.").arg(card.u.label).arg(card.u.name)
                            font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.ink
                        }
                        Flow {
                            width: parent.width
                            spacing: 8
                            Btn { label: qsTr("Cancel"); onClicked: { page.open = ""; page.mode = ""; } }
                            Btn { label: qsTr("Remove, keep the files"); onClicked: users.remove(card.u.name, false) }
                            Btn { primary: true; label: users.busy === "remove" ? qsTr("One moment…") : qsTr("Remove with the files"); onClicked: users.remove(card.u.name, true) }
                        }
                    }
                }
            }
        }
    }

    // ---- groups -----------------------------------------------------------------
    Heading { text: qsTr("Groups") }
    Setting {
        visible: users.unlocked
        title: qsTr("New group")
        hint: qsTr("For example to share a folder with some people. Put them in it with Edit.")
        Row {
            spacing: 8
            Field { id: newGroup; placeholderText: qsTr("Group name"); onAccepted: { users.addGroup(text); text = ""; } }
            Btn { label: qsTr("Make"); onClicked: { users.addGroup(newGroup.text); newGroup.text = ""; } }
        }
    }
    Repeater {
        model: users.groups
        delegate: Setting {
            required property var modelData
            title: modelData.name + (modelData.about ? "  ·  " + modelData.about : "")
            hint: modelData.members.length ? modelData.members.join(", ") : qsTr("Nobody")
            Btn {
                visible: modelData.own && users.unlocked
                label: qsTr("Remove")
                onClicked: users.removeGroup(modelData.name)
            }
        }
    }

    component Heading: Item {
        property alias text: headingText.text
        default property alias extra: holder.data
        width: parent.width
        height: Math.max(headingText.implicitHeight, 34) + 22
        Text {
            id: headingText
            anchors.bottom: parent.bottom; anchors.bottomMargin: 10
            font.family: "Inter"; font.pixelSize: theme.textLarge; font.weight: Font.Bold; color: theme.ink
        }
        Item { id: holder; anchors.fill: parent; anchors.bottomMargin: 6 }
    }
    component Badge: Rectangle {
        property alias text: badgeText.text
        width: badgeText.implicitWidth + 14; height: 20; radius: theme.radiusControl
        color: theme.soft
        anchors.verticalCenter: parent.verticalCenter
        Text {
            id: badgeText
            anchors.centerIn: parent
            font.family: "Inter"; font.pixelSize: theme.textSmall; font.weight: Font.DemiBold; color: theme.dark
        }
    }
    component Field: TextField {
        EditMenu {}
        width: 240; height: theme.heightControl
        font.family: "Inter"; font.pixelSize: theme.textBody
        background: Rectangle { radius: theme.radiusControl; color: theme.field; border.color: parent.activeFocus ? theme.accent : "transparent" }
    }
}

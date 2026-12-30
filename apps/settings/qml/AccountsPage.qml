import QtQuick
import "../../common/qml"

// Online accounts for Mail and Calendar (accounts.py): what is there, and adding one.
SettingsPage {
    id: page

    property string kind: ""            // the form that is open: icloud, nextcloud, mail or calendar
    property bool servers: false        // … with the fields for the mail servers
    function start(which) {
        if (accounts.busy !== "") return;
        if (which === "google") { kind = ""; accounts.google(); return; }
        clear();
        kind = which;
        (server.visible ? server : address).field.forceActiveFocus();
    }
    function clear() {
        for (const f of [server, address, person, user, password, imap, smtp, mailUser]) f.text = "";
        imapSecurity.value = smtpSecurity.value = "ssl";
        servers = false;
    }
    function add() {
        const v = { password: password.text };
        if (kind === "mail" || kind === "icloud") { v.address = address.text; v.person = person.text; }
        else { v.server = server.text; v.user = user.text; }
        if (kind === "mail" && servers) {
            v.imap = imap.text; v.imapSecurity = imapSecurity.value; v.smtp = smtp.text; v.smtpSecurity = smtpSecurity.value; v.user = mailUser.text;
        }
        accounts.add(kind, v);
    }
    Component.onCompleted: accounts.refresh()
    Connections {
        target: accounts
        function onAdded() { page.clear(); page.kind = ""; }
        function onAskServers() { page.servers = true; imap.field.forceActiveFocus(); }
    }

    component Note: Text {
        width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.PlainText
        font.family: "Inter"; font.pixelSize: theme.textHint; color: theme.muted
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }

    Note {
        bottomPadding: 8
        text: qsTr("Sign in once, and Mail and Calendar use the account. Your passwords are in the keyring of this Pi.")
    }
    Setting {
        visible: !accounts.there
        title: qsTr("Online accounts are not installed yet")
        hint: qsTr("They need one small package of Debian.")
        Btn {
            objectName: "accountsInstall"
            primary: true
            enabled: accounts.busy === ""
            label: accounts.busy === "install" ? qsTr("One moment…") : qsTr("Install")
            onClicked: accounts.install()
        }
    }

    // ---- the accounts that are there --------------------------------------------------------
    Repeater {
        model: accounts.accounts
        Item {
            id: entry
            required property var modelData
            property bool sure: false
            property bool again: false          // the field for a new password is open
            width: parent.width; height: entryCol.implicitHeight + 20
            Timer { id: unsure; interval: 4000; onTriggered: entry.sure = false }
            function signIn() { accounts.signIn(modelData.key, newPassword.text); newPassword.text = ""; again = false; }
            Column {
                id: entryCol
                y: 10
                width: parent.width
                spacing: 8
                Item {
                    id: head
                    // Large letters or a small window: the buttons go under the name
                    readonly property bool stacked: width - headButtons.width - 16 < 200 * theme.textScale
                    width: parent.width
                    height: stacked ? headTexts.implicitHeight + 8 + headButtons.height : Math.max(headTexts.implicitHeight, 32)
                    Column {
                        id: headTexts
                        width: head.stacked ? head.width : head.width - headButtons.width - 16
                        y: head.stacked ? 0 : Math.round((head.height - height) / 2)
                        spacing: 3
                        Text {
                            width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText
                            text: entry.modelData.name
                            font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                            Accessible.role: Accessible.StaticText
                            Accessible.name: text
                        }
                        Note {
                            color: entry.modelData.attention ? theme.danger : theme.muted
                            text: entry.modelData.attention ? qsTr("This account does not accept the password any more. Sign in again.")
                                : entry.modelData.service || (entry.modelData.hasMail ? qsTr("Mail account") : qsTr("Calendar account"))
                        }
                    }
                    Row {
                        id: headButtons
                        x: head.stacked ? 0 : head.width - width
                        y: head.stacked ? headTexts.implicitHeight + 8 : Math.round((head.height - height) / 2)
                        spacing: 6
                        opacity: accounts.busy !== "" ? 0.5 : 1
                        SmallBtn {
                            objectName: "accountAgain"
                            visible: entry.modelData.password || entry.modelData.kind === "google"
                            label: entry.modelData.kind === "google" ? qsTr("Sign in again") : qsTr("New password…")
                            onClicked: {
                                if (accounts.busy !== "") return;
                                if (entry.modelData.kind === "google") accounts.signIn(entry.modelData.key, "");
                                else { entry.again = !entry.again; if (entry.again) newPassword.forceActiveFocus(); }
                            }
                        }
                        SmallBtn {
                            objectName: "accountRemove"
                            warn: entry.sure
                            label: entry.sure ? qsTr("Sure?") : qsTr("Remove")
                            onClicked: {
                                if (accounts.busy !== "") return;
                                if (!entry.sure) { entry.sure = true; unsure.restart(); }
                                else { entry.sure = false; accounts.remove(entry.modelData.key); }
                            }
                        }
                    }
                }
                Flow {
                    visible: entry.again
                    width: parent.width
                    spacing: 8
                    PageField {
                        id: newPassword
                        objectName: "accountNewPassword"
                        width: Math.min(260, parent.width)
                        placeholderText: qsTr("New password")
                        echoMode: TextInput.Password
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                        Accessible.name: placeholderText
                        onAccepted: entry.signIn()
                    }
                    Btn { objectName: "accountSignIn"; primary: true; label: qsTr("Sign in"); onClicked: entry.signIn() }
                }
                component Use: Item {
                    property string app: ""
                    property string label: ""
                    width: entryCol.width; height: Math.max(32, useText.implicitHeight)
                    Text {
                        id: useText
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 70; wrapMode: Text.WordWrap
                        text: parent.label
                        font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
                    }
                    Switch {
                        objectName: parent.app + "Switch"
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        on: entry.modelData[parent.app]
                        enabled: accounts.busy === ""
                        Accessible.name: parent.label + ", " + entry.modelData.name
                        onClicked: accounts.use(entry.modelData.key, parent.app, !on)
                    }
                }
                // With only one of the two there is nothing to choose
                Use { visible: entry.modelData.hasMail && entry.modelData.hasCalendar; app: "mail"; label: qsTr("Use it in Mail") }
                Use { visible: entry.modelData.hasMail && entry.modelData.hasCalendar; app: "calendar"; label: qsTr("Use it in Calendar") }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: theme.line }
        }
    }

    // ---- adding one ---------------------------------------------------------------------------
    Column {
        visible: accounts.there && page.kind === ""
        width: parent.width
        topPadding: 16
        spacing: 10
        Text {
            text: qsTr("Add an account")
            font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }
        Flow {
            width: parent.width
            spacing: 8
            opacity: accounts.busy !== "" ? 0.5 : 1
            Repeater {
                model: [{ kind: "google", label: "Google" }, { kind: "icloud", label: "iCloud" }, { kind: "nextcloud", label: "Nextcloud" },
                        { kind: "mail", label: qsTr("Other mail") }, { kind: "calendar", label: qsTr("Other calendar") }]
                Btn {
                    required property var modelData
                    objectName: "add-" + modelData.kind
                    label: modelData.label
                    onClicked: page.start(modelData.kind)
                }
            }
        }
        Note {
            text: accounts.busy === "google" ? qsTr("Sign in to Google in the window that opened. It continues in your browser.")
                : qsTr("Microsoft (Outlook, Hotmail) is not in the list: Mail cannot read it reliably yet.")
        }
    }
    Item { visible: page.kind !== ""; width: 1; height: 14 }
    Rectangle {
        visible: accounts.there && page.kind !== ""
        width: parent.width; height: formCol.implicitHeight + 28
        radius: theme.radiusCard
        color: theme.subtle

        component Line: Item {
            property string label: ""
            property string hint: ""
            property alias text: lineField.text
            property alias placeholder: lineField.placeholderText
            property bool secret: false
            readonly property alias field: lineField
            // Large letters or a small window: the field goes under its name
            readonly property bool stacked: width - 346 < 150 * theme.textScale
            width: formCol.width
            height: stacked ? lineLabel.implicitHeight + 6 + lineField.height : Math.max(lineField.height, lineLabel.implicitHeight)
            Text {
                id: lineLabel
                y: parent.stacked ? 0 : Math.round((parent.height - height) / 2)
                width: parent.stacked ? parent.width : parent.width - lineField.width - 16
                wrapMode: Text.WordWrap
                text: parent.label
                font.family: "Inter"; font.pixelSize: theme.textBody; color: theme.ink
            }
            PageField {
                id: lineField
                x: parent.stacked ? 0 : parent.width - width
                y: parent.stacked ? lineLabel.implicitHeight + 6 : 0
                width: Math.min(330, parent.width)
                echoMode: parent.secret ? TextInput.Password : TextInput.Normal
                inputMethodHints: parent.secret ? Qt.ImhSensitiveData | Qt.ImhNoPredictiveText : Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                Accessible.name: parent.label
                onAccepted: page.add()
            }
        }
        component Security: Seg {
            anchors.right: parent.right
            width: Math.min(Math.max(330, implicitWidth), parent.width)
            value: "ssl"
            options: [{ value: "ssl", label: "SSL/TLS" }, { value: "starttls", label: "STARTTLS" }]
            onPicked: v => value = v
        }

        Column {
            id: formCol
            x: 14; y: 14
            width: parent.width - 28
            spacing: 10
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: ({ icloud: "iCloud", nextcloud: "Nextcloud", mail: qsTr("Mail account"), calendar: qsTr("Calendar account") })[page.kind] ?? ""
                font.family: "Inter"; font.pixelSize: theme.textBody; font.weight: Font.DemiBold; color: theme.ink
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            Note {
                text: ({ icloud: qsTr("iCloud wants an app-specific password, not the password of your Apple Account. Make one at account.apple.com, under Sign-In and Security."),
                         nextcloud: qsTr("Make an app password in your Nextcloud, under Settings → Security. With two-step login your own password does not work here."),
                         mail: qsTr("The servers are found by themselves for most providers. Some want an app password: their website tells you."),
                         calendar: qsTr("For a calendar with CalDAV. Your provider or the maker of the server has its address.") })[page.kind] ?? ""
            }
            Line { id: server; objectName: "accountServer"; visible: page.kind === "nextcloud" || page.kind === "calendar"; label: qsTr("Address of the server"); placeholder: page.kind === "nextcloud" ? "cloud.example.com" : "calendar.example.com" }
            Line { id: address; objectName: "accountAddress"; visible: page.kind === "icloud" || page.kind === "mail"; label: qsTr("Email address"); placeholder: page.kind === "icloud" ? "name@icloud.com" : "name@example.com" }
            Line { id: person; objectName: "accountPerson"; visible: address.visible; label: qsTr("Your name, for the mail you send") }
            Line { id: user; objectName: "accountUser"; visible: server.visible; label: qsTr("User name") }
            Line { id: password; objectName: "accountPassword"; secret: true; label: page.kind === "icloud" ? qsTr("App-specific password") : qsTr("Password") }
            Column {
                visible: page.kind === "mail" && page.servers
                width: parent.width
                spacing: 10
                Line { id: imap; objectName: "accountImap"; label: qsTr("Server for incoming mail (IMAP)"); placeholder: "imap.example.com" }
                Security { id: imapSecurity; name: qsTr("Security of incoming mail") }
                Line { id: smtp; objectName: "accountSmtp"; label: qsTr("Server for outgoing mail (SMTP)"); placeholder: "smtp.example.com" }
                Security { id: smtpSecurity; name: qsTr("Security of outgoing mail") }
                Line { id: mailUser; objectName: "accountMailUser"; label: qsTr("User name, if it is not your address") }
            }
            Row {
                spacing: 8
                opacity: accounts.busy !== "" ? 0.5 : 1
                Btn { label: qsTr("Cancel"); onClicked: if (accounts.busy === "") { page.clear(); page.kind = ""; } }
                Btn { visible: page.kind === "mail" && !page.servers; objectName: "accountByHand"; label: qsTr("Servers by hand…"); onClicked: { page.servers = true; imap.field.forceActiveFocus(); } }
                Btn {
                    objectName: "accountAdd"
                    primary: true
                    label: accounts.busy === "add" ? qsTr("One moment…") : qsTr("Add")
                    onClicked: page.add()
                }
            }
        }
    }
    Item { width: 1; height: 20 }
}

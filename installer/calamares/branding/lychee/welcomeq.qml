import QtQuick
import QtQuick.Controls.Basic
import io.calamares.core
import io.calamares.ui

// The first page: the picture, and the languages of Lychee to choose from. Calamares's own
// page lists every language it knows, also those Lychee does not have. `config` is that of
// the welcome module of Calamares.
Rectangle {
    id: root
    color: palette.base
    radius: 18
    SystemPalette { id: palette }

    // Calamares's English names of the languages of Lychee, as they start
    readonly property var lychee: [/^English$/, /^English \(United States/, /^Dutch/, /^Czech/, /^Danish/, /^German/, /^Spanish$/,
        /^Finnish/, /^French/, /^Italian/, /^Norwegian/, /^Polish/, /^Portuguese/, /^Swedish/]

    // per language: title, explanation, label of the list; English when there is none
    readonly property var all: ({
        "en": ["Welcome to Lychee", "Choose your language. At the first start, Lychee already has it filled in.", "Language"],
        "nl": ["Welkom bij Lychee", "Kies je taal. Bij de eerste start staat die in Lychee al ingevuld.", "Taal"],
        "cs": ["Vítejte v Lychee", "Zvolte jazyk. Při prvním spuštění už bude v Lychee vyplněný.", "Jazyk"],
        "da": ["Velkommen til Lychee", "Vælg dit sprog. Ved den første start er det allerede udfyldt i Lychee.", "Sprog"],
        "de": ["Willkommen bei Lychee", "Wählen Sie Ihre Sprache. Beim ersten Start ist sie in Lychee schon eingetragen.", "Sprache"],
        "es": ["Te damos la bienvenida a Lychee", "Elige tu idioma. En el primer arranque, Lychee ya lo tiene puesto.", "Idioma"],
        "fi": ["Tervetuloa Lycheehen", "Valitse kieli. Ensimmäisellä käynnistyksellä se on Lycheessä valmiina.", "Kieli"],
        "fr": ["Bienvenue dans Lychee", "Choisissez votre langue. Au premier démarrage, Lychee la propose déjà.", "Langue"],
        "it": ["Benvenuto in Lychee", "Scegli la lingua. Al primo avvio Lychee la trova già impostata.", "Lingua"],
        "nb": ["Velkommen til Lychee", "Velg språk. Ved første oppstart er det allerede fylt ut i Lychee.", "Språk"],
        "pl": ["Witamy w Lychee", "Wybierz język. Przy pierwszym uruchomieniu będzie już wpisany w Lychee.", "Język"],
        "pt": ["Boas-vindas ao Lychee", "Escolha o idioma. No primeiro arranque, o Lychee já o tem preenchido.", "Idioma"],
        "pt_BR": ["Boas-vindas ao Lychee", "Escolha o idioma. Na primeira inicialização, o Lychee já vem com ele preenchido.", "Idioma"],
        "sv": ["Välkommen till Lychee", "Välj språk. Vid första starten är det redan ifyllt i Lychee.", "Språk"]
    })
    property string code: Qt.locale().name
    readonly property var texts: all[code] ?? all[code.split("_")[0]] ?? all.en
    Connections { target: config; function onLocaleIndexChanged() { root.code = Qt.locale().name; } }

    ListModel { id: languages }
    Instantiator {
        model: config.languagesModel
        delegate: QtObject {
            required property int index
            required property string label
            required property string englishLabel
            Component.onCompleted: if (root.lychee.some(name => name.test(englishLabel))) {
                languages.append({ row: index, label: label });
                list.choose();
            }
        }
    }

    Column {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 24 }
        spacing: 12
        Image {
            width: parent.width
            height: Math.min(width * 0.42, root.height - 250)
            source: "welcome.png"
            fillMode: Image.PreserveAspectFit
        }
        Text {
            width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            text: root.texts[0]
            color: palette.windowText; font { pixelSize: 22; weight: Font.DemiBold }
        }
        Text {
            width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            text: root.texts[1]
            color: palette.windowText
        }
        // What this computer is short of (Calamares's own sentences)
        Repeater {
            model: config.requirementsModel
            delegate: Text {
                required property bool satisfied
                required property bool mandatory
                required property string negatedText
                visible: !satisfied
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: negatedText
                color: mandatory ? "#B3261E" : palette.windowText
                font.weight: mandatory ? Font.DemiBold : Font.Normal
            }
        }
    }

    Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 24 }
        spacing: 12
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.texts[2]
            color: palette.windowText
        }
        ComboBox {
            id: list
            width: 280; height: 40
            model: languages
            textRole: "label"
            Accessible.name: root.texts[2]
            function choose() {
                for (let i = 0; i < languages.count; i++)
                    if (languages.get(i).row === config.localeIndex)
                        currentIndex = i;
            }
            onActivated: i => config.localeIndex = languages.get(i).row
            contentItem: Text {
                leftPadding: 14; verticalAlignment: Text.AlignVCenter
                text: list.displayText; color: palette.windowText
            }
            background: Rectangle {
                radius: 12; color: palette.base
                border { width: list.visualFocus ? 2 : 1; color: list.hovered || list.visualFocus ? "@ACCENT@" : palette.mid }
            }
            indicator: Image {
                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                source: "down.svg"; sourceSize { width: 14; height: 14 }
            }
            delegate: ItemDelegate {
                required property int index
                required property string label
                width: ListView.view.width
                highlighted: list.highlightedIndex === index
                contentItem: Text { text: label; color: highlighted ? "@DARK@" : palette.windowText }
                background: Rectangle { radius: 8; color: highlighted ? "@SOFT@" : "transparent" }
            }
            popup: Popup {
                y: -height - 4
                width: list.width
                height: Math.min(contentItem.implicitHeight + 12, 320)
                padding: 6
                contentItem: ListView {
                    clip: true
                    implicitHeight: contentHeight
                    model: list.delegateModel
                    currentIndex: list.highlightedIndex
                    ScrollBar.vertical: ScrollBar {}
                }
                background: Rectangle { radius: 12; color: palette.base; border.color: palette.mid }
            }
        }
    }
}

import QtQuick
import io.calamares.ui
import io.calamares.core

// The steps on the left, the way Settings draws its list: it lies on the window, and the
// step you are at is a soft pill. The names are ours in the languages of Lychee ("Disk"
// instead of "Partitions"); other languages have those of Calamares, made smaller when long.
Rectangle {
    id: root
    width: 200
    height: 480
    color: palette.window
    SystemPalette { id: palette }
    readonly property bool narrow: width < 150      // Calamares makes it 100 wide on a small screen

    readonly property var ours: ({
        en: ["Welcome", "Disk", "Overview", "Install", "Ready"],
        nl: ["Welkom", "Schijf", "Overzicht", "Installeren", "Klaar"],
        cs: ["Vítejte", "Disk", "Přehled", "Instalace", "Hotovo"],
        da: ["Velkommen", "Drev", "Oversigt", "Installer", "Færdig"],
        de: ["Willkommen", "Festplatte", "Übersicht", "Installieren", "Fertig"],
        es: ["Bienvenida", "Disco", "Resumen", "Instalar", "Listo"],
        fi: ["Tervetuloa", "Levy", "Yhteenveto", "Asennus", "Valmis"],
        fr: ["Bienvenue", "Disque", "Aperçu", "Installer", "Terminé"],
        it: ["Benvenuto", "Disco", "Riepilogo", "Installa", "Fine"],
        nb: ["Velkommen", "Disk", "Oversikt", "Installer", "Ferdig"],
        pl: ["Witamy", "Dysk", "Przegląd", "Instalacja", "Gotowe"],
        pt: ["Boas-vindas", "Disco", "Resumo", "Instalar", "Pronto"],
        sv: ["Välkommen", "Disk", "Översikt", "Installera", "Klart"]
    })
    // The language chosen on the first page
    property string language: Qt.locale().name.substring(0, 2)
    Connections { target: ViewManager; function onCurrentStepChanged() { root.language = Qt.locale().name.substring(0, 2); } }
    // Nothing tells that another language is chosen on the first page: look while it shows
    Timer {
        interval: 300; repeat: true; running: ViewManager.currentStepIndex === 0
        onTriggered: root.language = Qt.locale().name.substring(0, 2)
    }

    Image {
        id: logo
        anchors { top: parent.top; topMargin: 22; horizontalCenter: parent.horizontalCenter }
        width: root.narrow ? 52 : 76; height: width
        sourceSize: Qt.size(152, 152)
        source: "file:/" + Branding.imagePath(Branding.ProductLogo)
        smooth: true; mipmap: true
    }

    Column {
        anchors { top: logo.bottom; topMargin: 22; left: parent.left; right: parent.right; leftMargin: root.narrow ? 6 : 14; rightMargin: root.narrow ? 2 : 14 }
        spacing: 4
        Repeater {
            model: ViewManager
            Rectangle {
                id: step
                required property int index
                required property string display
                readonly property bool here: index === ViewManager.currentStepIndex
                readonly property bool done: index < ViewManager.currentStepIndex
                width: parent.width; height: 38; radius: 12
                color: here ? "@ACCENT@" : "transparent"

                Rectangle {     // the number, or a check mark when it is done
                    id: number
                    anchors { left: parent.left; leftMargin: 9; verticalCenter: parent.verticalCenter }
                    visible: !root.narrow
                    width: 22; height: 22; radius: 11
                    color: step.here ? "#FFFFFF" : step.done ? "@ACCENT@" : "transparent"
                    border { width: step.here || step.done ? 0 : 1.5; color: "@HILL1@" }
                    Text {
                        anchors.centerIn: parent
                        text: step.done ? "✓" : step.index + 1
                        color: step.done ? "#FFFFFF" : "@ACCENT@"
                        font { family: "Inter"; pixelSize: 12; weight: Font.DemiBold }
                    }
                }
                Text {
                    anchors { left: root.narrow ? parent.left : number.right; leftMargin: root.narrow ? 6 : 10; right: parent.right; rightMargin: root.narrow ? 6 : 8
                              top: parent.top; bottom: parent.bottom }
                    horizontalAlignment: root.narrow ? Text.AlignHCenter : Text.AlignLeft
                    verticalAlignment: Text.AlignVCenter
                    text: root.ours[root.language]?.[step.index] ?? step.display
                    color: step.here ? "#FFFFFF" : palette.windowText
                    fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10; elide: Text.ElideRight
                    font { family: "Inter"; pixelSize: root.narrow ? 13 : 15; weight: step.here ? Font.DemiBold : Font.Medium }
                }
            }
        }
    }
    Text {
        anchors { bottom: parent.bottom; bottomMargin: 16; horizontalCenter: parent.horizontalCenter }
        text: root.narrow ? "@VERSION@" : "Lychee Desktop @VERSION@"
        color: palette.windowText; opacity: 0.6
        font { family: "Inter"; pixelSize: 11 }
    }
}

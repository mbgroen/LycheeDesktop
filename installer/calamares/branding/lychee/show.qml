import QtQuick
import "file:///usr/share/lychee/shell" as Lychee

// What you see while Lychee is copied to the disk: the landscape of the theme and, one
// after another, what comes next. Calamares calls onActivate and onLeave.
Item {
    id: root
    function onActivate() { code = Qt.locale().name; page = 0; change.running = true; }
    function onLeave() { change.running = false; }

    // per language; English when there is none
    readonly property var all: ({
        "en": [
            ["Lychee is coming to your computer", "This takes a few minutes. It needs no internet."],
            ["Then you restart", "Did you start from a USB stick or DVD? Take it out when the screen goes black."],
            ["Setup helps you on your way", "You choose your language, keyboard, Wi-Fi and theme, and make your own account."]
        ],
        "nl": [
            ["Lychee komt op je computer", "Dit duurt een paar minuten. Je hebt er geen internet voor nodig."],
            ["Daarna start je opnieuw op", "Startte je van een USB-stick of dvd? Haal die eruit als het scherm zwart wordt."],
            ["Setup helpt je op weg", "Je kiest je taal, toetsenbord, wifi en thema, en maakt je eigen account."]
        ],
        "cs": [
            ["Lychee se instaluje do počítače", "Trvá to několik minut. Internet není potřeba."],
            ["Pak počítač restartujete", "Spouštěli jste z flash disku nebo DVD? Až obrazovka zčerná, vyjměte ho."],
            ["Nastavení vám pomůže začít", "Zvolíte jazyk, klávesnici, Wi-Fi a motiv a vytvoříte si účet."]
        ],
        "da": [
            ["Lychee bliver installeret på din computer", "Det tager nogle minutter. Der skal ikke bruges internet."],
            ["Derefter genstarter du", "Startede du fra en USB-nøgle eller dvd? Tag den ud, når skærmen bliver sort."],
            ["Opsætningen hjælper dig i gang", "Du vælger sprog, tastatur, wi-fi og tema og opretter din egen konto."]
        ],
        "de": [
            ["Lychee kommt auf Ihren Computer", "Das dauert ein paar Minuten. Internet ist nicht nötig."],
            ["Danach starten Sie neu", "Haben Sie von einem USB-Stick oder einer DVD gestartet? Entfernen Sie sie, wenn der Bildschirm schwarz wird."],
            ["Die Einrichtung hilft Ihnen weiter", "Sie wählen Sprache, Tastatur, WLAN und Thema und legen Ihr eigenes Konto an."]
        ],
        "es": [
            ["Lychee está llegando a tu equipo", "Tarda unos minutos. No necesita internet."],
            ["Después reinicias", "¿Arrancaste desde una memoria USB o un DVD? Sácalo cuando la pantalla se ponga negra."],
            ["La configuración te ayuda a empezar", "Eliges idioma, teclado, wifi y tema, y creas tu propia cuenta."]
        ],
        "fi": [
            ["Lychee asennetaan tietokoneellesi", "Tämä kestää muutaman minuutin. Internetiä ei tarvita."],
            ["Sitten käynnistät uudelleen", "Käynnistitkö USB-tikulta tai DVD:ltä? Ota se pois, kun näyttö muuttuu mustaksi."],
            ["Käyttöönotto auttaa alkuun", "Valitset kielen, näppäimistön, Wi-Fin ja teeman ja luot oman tilin."]
        ],
        "fr": [
            ["Lychee arrive sur votre ordinateur", "Cela prend quelques minutes. Pas besoin d'internet."],
            ["Ensuite, vous redémarrez", "Vous avez démarré depuis une clé USB ou un DVD ? Retirez-le quand l'écran devient noir."],
            ["La configuration vous guide", "Vous choisissez la langue, le clavier, le Wi-Fi et le thème, et créez votre compte."]
        ],
        "it": [
            ["Lychee sta arrivando sul computer", "Ci vogliono alcuni minuti. Non serve internet."],
            ["Poi riavvii", "Hai avviato da una chiavetta USB o da un DVD? Rimuovilo quando lo schermo diventa nero."],
            ["La configurazione ti guida", "Scegli lingua, tastiera, Wi-Fi e tema e crei il tuo account."]
        ],
        "nb": [
            ["Lychee kommer på datamaskinen din", "Dette tar noen minutter. Du trenger ikke internett."],
            ["Deretter starter du på nytt", "Startet du fra en USB-pinne eller DVD? Ta den ut når skjermen blir svart."],
            ["Oppsettet hjelper deg i gang", "Du velger språk, tastatur, Wi-Fi og tema og lager din egen konto."]
        ],
        "pl": [
            ["Lychee trafia na Twój komputer", "To potrwa kilka minut. Internet nie jest potrzebny."],
            ["Potem uruchomisz ponownie", "Uruchamiasz z pendrive’a lub DVD? Wyjmij go, gdy ekran zrobi się czarny."],
            ["Konfiguracja pomoże na start", "Wybierzesz język, klawiaturę, Wi-Fi i motyw oraz utworzysz swoje konto."]
        ],
        "pt": [
            ["O Lychee está a chegar ao seu computador", "Demora alguns minutos. Não precisa de internet."],
            ["Depois reinicia", "Arrancou de uma pen USB ou DVD? Retire-o quando o ecrã ficar preto."],
            ["A configuração ajuda-o a começar", "Escolhe o idioma, o teclado, o Wi-Fi e o tema, e cria a sua conta."]
        ],
        "pt_BR": [
            ["O Lychee está chegando ao seu computador", "Leva alguns minutos. Não precisa de internet."],
            ["Depois você reinicia", "Você iniciou por um pen drive ou DVD? Retire-o quando a tela ficar preta."],
            ["A configuração ajuda você a começar", "Você escolhe idioma, teclado, Wi-Fi e tema, e cria sua conta."]
        ],
        "sv": [
            ["Lychee kommer till din dator", "Det tar några minuter. Du behöver inget internet."],
            ["Sedan startar du om", "Startade du från ett USB-minne eller en dvd? Ta ut det när skärmen blir svart."],
            ["Inställningen hjälper dig igång", "Du väljer språk, tangentbord, wifi och tema och skapar ditt eget konto."]
        ]
    })
    // Read again in onActivate: this is made before the language is chosen
    property string code: "en"
    readonly property var texts: all[code] ?? all[code.split("_")[0]] ?? all.en
    property int page: 0
    Timer { id: change; interval: 12000; repeat: true; onTriggered: root.page = (root.page + 1) % root.texts.length }

    Lychee.Landscape { anchors.fill: parent; colors: (@COLOURS@) }
    Column {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 36 }
        spacing: 8
        Text {
            width: parent.width; wrapMode: Text.WordWrap
            text: root.texts[root.page][0]
            color: "@INK@"; font { family: "Inter"; pixelSize: 26; weight: Font.DemiBold }
        }
        Text {
            width: parent.width; wrapMode: Text.WordWrap
            text: root.texts[root.page][1]
            color: "@INK@"; font { family: "Inter"; pixelSize: 15 }
        }
    }
}

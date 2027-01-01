# Hilfe zu den Einstellungen

## Sich zurechtfinden
Die Einstellungen beginnen mit der Übersicht: dieser Pi, was Aufmerksamkeit braucht (etwa Updates oder ein fast voller Datenträger) und wie Netzwerk, Ton und Erscheinungsbild gerade eingestellt sind. Klicken Sie auf eine Zeile, um sie zu ändern.

![Die Übersicht der Einstellungen](images/overview.png)

- **Tippen Sie, was Sie suchen**, in *Einstellungen suchen*, zum Beispiel „WLAN“ oder „Passwort“. Die Eingabetaste öffnet den ersten Treffer. Das Suchfeld steht auf jeder Seite über der Liste.
- Auch Compass (**Super+Leertaste**) findet diese Seiten: Tippen Sie das Wort dort ein und öffnen Sie die Seite sofort.
- Klicken Sie auf eine Seite, um sie zu öffnen. Alle Gruppen bleiben links, und die offene zeigt ihre Seiten.
- **Übersicht**, ganz oben in der Liste, führt zurück zum Anfang.

Mit der Tastatur: Die Pfeiltasten wählen eine Seite, die Eingabetaste öffnet sie, **Alt+Links** geht zurück, **Strg+F** sucht und **F1** öffnet diese Hilfe. Die Schaltfläche **?** öffnet die Hilfe zur aktuellen Seite.

## Erscheinungsbild
<!-- pages: appearance -->
- **Hell oder dunkel**: *Automatisch* ist von Sonnenuntergang bis Sonnenaufgang dunkel. Der Ort ist die Stadt Ihrer Zeitzone; eine Zeitzone ohne Stadt ist von 20:00 bis 7:00 Uhr dunkel.
- **Design**: färbt die obere Leiste, das Dock, Fenster und Apps, mit passendem Hintergrundbild.
- **Textgröße** und **Hintergrund**: die Landschaft des Designs oder ein eigenes Bild aus dem Ordner Bilder.
- **Dock**: *Standard-Apps wiederherstellen* macht Ihre Änderungen am Dock rückgängig. Um eine App hinzuzufügen oder zu entfernen, klicken Sie sie im Dock mit der rechten Taste an.
- **Papierkorb**: Wählen Sie, ob er im Dock oder auf dem Desktop erscheint. In Dateien ist er immer zu sehen.

![Die Seite Erscheinungsbild](images/appearance.png)

## Eigene Designs
**Farben ändern…** (auf der Seite Erscheinungsbild) macht aus Ihrem jetzigen Design ein eigenes:

1. Beginnen Sie mit der **Designfarbe**: Schieben Sie *Farbe*, *Stärke* und *Helligkeit* oder geben Sie einen Farbcode wie `#B8304F` ein. Alle anderen Farben ziehen mit.
2. Noch nicht richtig? Klicken Sie auf einen anderen Punkt und ändern Sie auch diese Farbe. Sie zieht dann nicht mehr mit. *Tag* und *Nacht* zeigen beide Landschaften.
3. Geben Sie einen Namen ein und wählen Sie **Als mein Design speichern**. Das Design erscheint neben den eingebauten und wird sofort verwendet. Um es später zu ändern, wählen Sie wieder *Farben ändern…* und behalten den Namen.

![Die Farben eines Designs ändern](images/theme-editor.png)

Wofür die Farben sind:

- **Designfarbe**: Schaltflächen und das Gewählte. Weißer Text muss darauf lesbar sein.
- **Dunkler Ton** und **Heller Ton**: farbiger Text und der ruhige Hintergrund dahinter.
- **Himmel**, **Sonne** und **Hügel**: die Landschaft am Tag. Nachts, im dunklen Modus, hat sie eigene Farben, mit Mond.

Das Kreuz auf dem Bild Ihres Designs entfernt es.

**Ein Design teilen**: *Design in eine Datei speichern* erstellt eine Designdatei, die Sie weitergeben können. **Design hinzufügen** fügt eine solche Datei hinzu. Sie enthält nur Name und Farben, Ausprobieren ist also sicher.

## Bildschirme
<!-- pages: screens -->
Wählen Sie für jeden Bildschirm die **Auflösung**, die **Größe von Text und Schaltflächen** und die **Drehung**. Bei zwei Bildschirmen ziehen Sie sie dorthin, wo sie auf dem Tisch stehen, wählen den **Hauptbildschirm** (mit oberer Leiste und Dock) oder **spiegeln** sie, sodass beide dasselbe zeigen, zum Beispiel für einen Beamer.

Ein angeschlossener Bildschirm funktioniert sofort, neben den anderen und mit passender Textgröße (★). Was Sie ändern, wird **für diese Bildschirme gemerkt**: zu Hause, bei der Arbeit und mit Beamer kann es verschieden sein. Nach einer Änderung werden Sie gefragt, ob das Bild gut ist; ohne Antwort geht es nach 15 Sekunden zurück.

**Super+P** oder die Taste mit dem Bildschirm wechselt zwischen Bildschirme nebeneinander, auf allen Bildschirmen dasselbe, nur der andere Bildschirm und nur der eingebaute. **Automatisch anordnen** beginnt von vorn.

Auf einem Raspberry Pi 4 macht **4K mit 60 Bildern pro Sekunde** einen 4K-Bildschirm am ersten HDMI-Anschluss flüssiger.

## WLAN und Netzwerk
<!-- pages: network -->
Unter **WLANs in der Nähe** wählen Sie ein Netzwerk: Klicken Sie darauf und geben Sie das Passwort ein. Ein Schloss bedeutet, dass ein Passwort nötig ist; bei einem Netzwerk, das *bekannt* ist, hat der Pi es noch. Die **Schnelleinstellungen** oben rechts zeigen dieselben Netzwerke. Außerdem finden Sie hier:

- den **Namen** des Pi und seine **Adresse**, mit einem Code, den Sie mit dem Telefon scannen können;
- die WLAN-Netzwerke, die der Pi kennt: Das erste der Liste, das in der Nähe ist, wird verwendet; Sie können sie vergessen oder sich mit einem **versteckten Netzwerk** verbinden;
- das **WLAN-Land**;
- **WLAN spart Strom**: Schalte das aus, wenn das WLAN abbricht;
- eine **feste Adresse**, für einen Pi, der als Server läuft. Mit falscher Adresse erreichen Sie den Pi nur noch mit Bildschirm und Tastatur.
- eine **eigene Adresse** für ein Kabel direkt zu einem anderen Computer und ein **Proxyserver**, wenn deine Schule oder Firma ihn verlangt.

## VPN
<!-- pages: vpn -->
Mit einem VPN geht dieser Pi über den Server eines VPN-Anbieters ins Internet oder erreicht von anderswo das Netzwerk Ihrer Arbeit oder Ihres Zuhauses. Es kann nur eines verbunden sein.

Laden Sie die Datei Ihres Anbieters herunter (WireGuard, `.conf`, oder OpenVPN, `.ovpn`) und klicken Sie auf **Datei wählen…**. Gehören separate Zertifikate dazu? Legen Sie sie in denselben Ordner. Nach dem Hinzufügen klicken Sie auf **Verbinden**; ein Schild in der oberen Leiste zeigt, dass es an ist. Bei WireGuard können Sie auch alles **Von Hand…** eingeben.

- Befehle in der Datei werden nie ausgeführt; die Einstellungen sagen, welche weggelassen wurden.
- Ihre Schlüssel und Ihr Passwort werden so gespeichert, dass nur das System sie lesen kann. Die Datei dürfen Sie danach löschen.
- Geht der gesamte Verkehr durch das VPN, geht nichts daran vorbei, solange es verbunden ist. Bricht die Verbindung ab, geht Ihr Verkehr wieder den normalen Weg.
- Bei OpenVPN wählen Sie, ob der gesamte Verkehr hindurchgeht oder nur der für das VPN-Netzwerk.
- Was Sie unter **Fernzugriff** eingeschaltet haben, ist auch über das VPN erreichbar. Den Rest hält die Firewall an.

## Online-Konten
<!-- pages: accounts -->
Melden Sie sich einmal an, und **Mail** und **Kalender** verwenden das Konto. Wählen Sie die Art unter **Konto hinzufügen**:

- **Google**: Sie melden sich im Browser an. Die Einstellungen sehen Ihr Passwort nie.
- **iCloud**: Mail und Kalender zusammen, mit einem app-spezifischen Passwort. Erstellen Sie es auf account.apple.com unter Anmeldung und Sicherheit. Das Passwort Ihres Apple Accounts funktioniert nicht.
- **Nextcloud**: die Kalender, mit einem App-Passwort aus Einstellungen → Sicherheit in Ihrer Nextcloud.
- **Andere Mail** und **Anderer Kalender**: jeder Anbieter mit IMAP oder CalDAV. Die Mailserver werden von selbst gefunden; dafür geht nur der Teil nach dem @ an die Liste von Thunderbird. Nicht gefunden? Nehmen Sie **Server von Hand…**.

Das Passwort wird zuerst ausprobiert, und nur über eine sichere Verbindung. Es liegt im Schlüsselbund dieses Pi, nicht in einer Datei. Bei einem Konto mit beidem können Sie wählen: **In Mail verwenden** und **In Kalender verwenden**.

Passwort geändert? Klicken Sie auf **Neues Passwort…**. Ein Konto zu entfernen nimmt es nur von diesem Pi; Mail und Termine bleiben beim Anbieter.

Microsoft (Outlook, Hotmail) ist nicht dabei: Microsoft verlangt eine Anmeldung, die Mail nicht hat. Lesen Sie diese Mail im Browser. Kontakte und Dateien eines Kontos werden nicht verwendet.

## Mail: ungelesene Mails und Einstellungen
**Noch nicht gelesen** ist eine Mail in fetter Schrift mit einem farbigen Strich davor. Eine Mail gilt als gelesen, sobald Sie sie öffnen. Um sie für später aufzuheben, klicken Sie mit der rechten Maustaste darauf und wählen **Als ungelesen markieren**.

Die Einstellungen sind in Mail selbst: Klicken Sie auf den Knopf mit den drei Strichen und dann auf **Einstellungen**.

- **Automatisch die nächste Nachricht wählen** ist hier aus. Ist es an, öffnet Mail die neueste Mail von selbst, und die gilt dann als gelesen.
- **Konversationsvorschau anzeigen** zeigt in der Liste die ersten Wörter jeder Mail.
- **Im geschlossenen Zustand auf neue E-Mails prüfen** meldet neue Mails auch bei geschlossenem Fenster. Mail läuft dann weiter und braucht etwas Speicher.
- **Konten**, im selben Menü, enthält Ihre Signatur und wie viel alte Mail heruntergeladen wird.

**Werden die Bilder in einer Mail nicht gezeigt?** Das ist Absicht: Beim Laden erfährt der Absender, dass Sie die Mail lesen. Klicken Sie auf **Anzeigen**, wenn Sie dem Absender vertrauen.

## Zugriff von außen
<!-- pages: access -->
- **SSH** und **VNC**: diesen Pi von einem anderen Computer aus benutzen, mit Terminal oder dem ganzen Desktop.
- **Ordner freigeben**: einen Ordner dieses Pi auf einem Mac oder PC öffnen. Wählen Sie zuerst ein **Freigabepasswort** (ein anderes als Ihr Anmeldepasswort), dann **Ordner wählen…** und ob andere nur ansehen oder auch Dateien ändern dürfen.

Auf einem Mac erscheint der Pi im Finder unter *Netzwerk*; unter Windows geben Sie `\\` und den Namen des Pi in die Adressleiste des Explorers ein.

**Verbindet VNC nicht mehr, oder meldet Ihre VNC-App einen anderen Pi?** Die App erinnert sich vielleicht noch an den Pi vor einer Neuinstallation oder einem neuen Namen. Entfernen Sie den Pi dort aus der Liste und verbinden Sie sich mit dem Namen auf der Seite **Netzwerk**. Haben Sie nichts geändert, nehmen Sie die Warnung nicht an.

**Kopieren und Einfügen über VNC** geht in beide Richtungen, wenn Ihre VNC-App ihre Zwischenablage teilt. Kommt nichts an, suchen Sie in den Einstellungen dieser App nach *Zwischenablage* oder *clipboard*. Manche älteren Apps geben nur westeuropäische Buchstaben weiter und keine Emojis.

![Die Seite Fernzugriff](images/access.png)

## Firewall
<!-- pages: firewall -->
Auf der Seite *Zugriff von außen*.

Die **Firewall** verhindert, dass andere Computer sich mit diesem verbinden. Was Sie unter **Fernzugriff** einschalten (SSH, VNC, freigegebene Ordner), bleibt erreichbar, ebenso Drucker und Lautsprecher. Ein selbst installierter Server ist bei eingeschalteter Firewall nicht erreichbar. Haben Sie eine eigene Firewall eingerichtet? Dann bleibt sie, wie sie ist, und der Schalter funktioniert nicht.

## Audio
<!-- pages: sound -->
Wählen Sie, wo der Ton herauskommt und welches Mikrofon verwendet wird, stellen Sie Lautstärke und Balance zwischen links und rechts ein und die Lautstärke jeder App, während sie abspielt. Der **Hinweiston** ertönt bei neuen Mitteilungen.

![Die Seite Audio](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Um ein Gerät hinzuzufügen**, versetzen Sie es in den Kopplungsmodus (siehe seine Anleitung) und klicken daneben auf **Koppeln**. Fragt es nach einem Code, erscheint die Frage oben rechts am Bildschirm.

Ein vorhandenes Gerät können Sie verbinden, trennen, umbenennen oder **Dieses Gerät vergessen**. Um ein vergessenes Gerät wieder zu nutzen, koppeln Sie es erneut.

## Maus und Tastatur
<!-- pages: input -->
Stellen Sie ein, wie schnell sich der Zeiger bewegt und wie schnell der Doppelklick sein muss, wählen Sie natürliches Scrollen (wie auf dem Smartphone) und vertauschen Sie die Tasten für Linkshänder. Für die Tastatur: wie bald und wie schnell eine gehaltene Taste wiederholt. Die **Tastaturbelegung** finden Sie unter *Sprache und Zeit*.

Gibt es ein **Touchpad**, hat es eigenes Tempo und Scrollen: Tippen zum Klicken (zwei Finger: Rechtsklick), Tippen und ziehen, wie Sie beim Drücken rechtsklicken, es beim Tippen ignorieren und ausschalten, solange eine Maus angeschlossen ist. Scrollen mit zwei Fingern. Zoomen mit zwei Fingern geht in Apps, die das können, wie dem Browser; Fensterwechsel durch Wischen mit drei oder vier Fingern ist nicht möglich.

**Tasten für Helligkeit, Ton und Medien** an der Tastatur funktionieren von selbst und zeigen kurz, was sich geändert hat. Die Medientasten steuern, was gerade läuft, etwa Musik oder ein Video im Browser. Die Flugmodus-Taste schaltet WLAN und Bluetooth aus und wieder ein.

**Kopieren und Einfügen** geht überall gleich: Text auswählen und **Strg+C** zum Kopieren, **Strg+X** zum Ausschneiden und **Strg+V** zum Einfügen drücken, oder mit der rechten Maustaste ein Menü öffnen (mit der Tastatur: die Menütaste oder Umschalt+F10). Im Terminal sind es **Strg+Umschalt+C** und **Strg+Umschalt+V**. Was Sie kopiert haben, bleibt erhalten, wenn Sie das Programm schließen, aus dem es stammt, bis Sie etwas anderes kopieren oder sich abmelden. Ein Passwort lässt sich nicht aus seinem Feld kopieren, und was ein Passwortmanager kopiert, wird nicht aufbewahrt.

## Tastenkürzel
<!-- pages: shortcuts -->
Auf der Seite *Maus und Tastatur*.

Klicken Sie auf ein Tastenkürzel und drücken Sie die neuen Tasten. **Esc** bricht ab und die **Rücktaste** schaltet das Kürzel aus. Verwenden Sie Super, Strg oder Alt zusammen mit einer anderen Taste. Unter **App starten** geben Sie einer App ein eigenes Kürzel.

Praktisch: **Super+Leertaste** öffnet Kompass, **Super+D** zeigt den Desktop, **Super+L** sperrt den Bildschirm.

## Drucker
<!-- pages: printers -->
Drucker im Netzwerk oder an USB werden von selbst gefunden. Klicken Sie auf **Drucker hinzufügen…** und dann neben Ihrem auf **Hinzufügen**. Hier drucken Sie auch eine **Testseite**, machen einen Drucker zum **Standard**, sehen seine Tinte und brechen Druckaufträge ab.

Nicht in der Liste? Ist der Drucker eingeschaltet und per USB oder im selben Netzwerk wie der Pi verbunden?

## Standard-Apps
<!-- pages: defaults -->
Wählen Sie, welche App Webseiten, Mail, Musik, Video, Bilder und Text öffnet. Unter **Ein Dateityp** wählen Sie für eine Dateiart eine andere App. RTF-Dateien öffnen sich in LibreOffice Writer, wenn es installiert ist, sonst in **Texteditor**.

Darunter wählen Sie, was beim Anschließen eines Laufwerks passiert: eine Benachrichtigung, in „Dateien“ öffnen oder nichts. Die Laufwerke selbst finden Sie in der App **Laufwerke**: öffnen, auswerfen, umbenennen und formatieren.

## Mitteilungen
<!-- pages: notifications -->
- **Nicht stören**: keine Einblendungen und kein Ton. Meldungen warten in den Schnelleinstellungen oben rechts.
- **Auf dem Sperrbildschirm zeigen**: Dann kann jeder, der den Bildschirm sieht, App und Titel lesen.
- **Apps**: Die Mitteilungen einer App ausschalten. Eine App erscheint hier nach ihrer ersten Mitteilung.
- **Zahlen im Dock**: Ein Symbol zeigt, wie viele neue Mitteilungen die App hat, bis Sie die App oder die Schnelleinstellungen öffnen. Mail zeigt die ungelesenen E-Mails, so wie Mail sie zuletzt gesehen hat. Bei *Nicht stören* und für eine App, die hier ausgeschaltet ist, gibt es keine Zahlen.

## Personen
<!-- pages: users -->
Fügen Sie Personen hinzu, entfernen Sie sie, ändern Sie Namen und Passwörter und nehmen Sie Personen in **Gruppen** auf, die ihnen zusätzliche Rechte geben. Zum Ändern klickt ein Administrator zuerst mit seinem eigenen Passwort auf **Zum Ändern entsperren**. Ein *Administrator* kann den ganzen Pi ändern; ein *Standardbenutzer* kann ihn nutzen, aber nicht seine Einstellungen ändern.

## Anmeldung
<!-- pages: system -->
Auf der Seite *Personen*.

Ändern Sie Ihr **Passwort** und wählen Sie, ob der Pi beim Start danach fragt. *Trotzdem nach dem Passwort fragen* startet den Pi von allein, aber mit dem Sperrbildschirm.

Möchte jemand anderes den Pi kurz benutzen? Sperren Sie den Bildschirm und wählen Sie unten rechts **Person wechseln**. Ihre Programme bleiben offen, und niemand sonst kommt heran; Musik spielt weiter, bis sich jemand anders angemeldet hat. Wählen Sie im Anmeldebildschirm Ihren Namen, um dort weiterzumachen, wo Sie waren. Bevor der Pi neu startet oder ausgeht, sagt er, wer noch angemeldet ist.

Sehen Sie über **VNC** zu? Dann endet die Verbindung, wenn sich die andere Person anmeldet. Verbinden Sie sich neu mit Benutzername und Passwort der Person, die auf dem Bildschirm ist.

## Energie und Sperren
<!-- pages: power -->
Wählen Sie, nach welcher Zeit der Bildschirm ausgeht, wann nach dem Passwort gefragt wird und was die **Ein-/Aus-Taste** tut. Mehrere Sekunden gedrückt halten schaltet den Pi immer aus. **Super+L** sperrt den Bildschirm sofort.

Ein Pi ohne Monitor, der über VNC genutzt wird, hat nichts auszuschalten: Sein Bildschirm bleibt an und sperrt trotzdem zur gewählten Zeit.

Mit **Nach dem Herunterfahren ganz aus** braucht der ausgeschaltete Pi fast keinen Strom. Nutze das nicht mit einer Zusatzplatine, die immer Strom braucht.

## Barrierefreiheit
<!-- pages: accessibility -->
Macht den Pi leichter zu sehen, zu hören und zu bedienen.

- **Sehen**: hoher Kontrast, größerer Text, ein größerer Zeiger und eine Bildschirmlupe: **Super** (die Windows-Taste) halten und scrollen. **Weniger Bewegung** schaltet Animationen aus.
- **Zuhören**: Der Bildschirmleser Orca liest vor, was Sie mit Tab und den Pfeiltasten erreichen. Er wird beim ersten Einschalten installiert.
- **Tippen**: eine Bildschirmtastatur; mit *Einrastende Tasten* drücken Sie Umschalt, Strg oder Alt vor der anderen Taste statt gleichzeitig; die *Anschlagverzögerung* zählt eine Taste erst, wenn Sie sie kurz halten. Mit **Immer mit einem Touchscreen** erscheint die Tastatur von selbst.

## Über diesen Pi
<!-- pages: about -->
Das Modell Ihres Pi, sein Speicher und die Versionen des Systems und von Lychee Desktop. **Market öffnen** führt zu den Aktualisierungen für das System und die Apps.

## Sprache und Zeit
<!-- pages: region -->
Wählen Sie die **Sprache** für Menüs, Daten und Zahlen, die **Tastatur**, die **Zeitzone** und das WLAN-Land. Datum und Uhrzeit stellen Sie im Kalender unter der Uhr ein.

Die **Uhr** zeigt 24 Stunden (14:30) oder 12 Stunden (2:30 PM), und der **Erste Tag der Woche** ist Montag, Samstag oder Sonntag. *Automatisch* macht, was Ihre Sprache tut. Beides wirkt sofort: in der oberen Leiste, im Kalender und auf Sperr- und Anmeldebildschirm. GNOME Kalender folgt auch den 12 oder 24 Stunden, beginnt die Woche aber wie Ihre Sprache.

## Start und Tempo
<!-- pages: boot -->
Für das, was beim Start des Pi passiert:

- zum Desktop oder in eine Textanzeige starten, mit Bild oder mit Text;
- **Protokolle nach einem Neustart behalten**, um herauszufinden, warum der Pi abgestürzt ist;
- **Jetzt gestartet von**: das Laufwerk, von dem der Pi gerade läuft;
- **Zuerst versuchen**: ob der Pi zuerst SD-Karte, SSD oder USB-Laufwerk versucht;
- den **Bootloader** aktualisieren, das eigene Startprogramm des Pi;
- ein schnellerer Prozessor (nur bei guter Kühlung) und zusätzliche Hardware wie Soundkarte, Infrarot-Empfänger oder Uhrenmodul.

Die meisten Änderungen wirken nach einem Neustart.

## Leistung
<!-- pages: performance -->
Auf der Seite *Start und Tempo*.

Sehen Sie die Temperatur, geben Sie USB-Geräten an einem Pi 5 mehr Strom (nur mit dem offiziellen 27-W-Netzteil oder einem mit 5 A) oder richten Sie einen Gehäuselüfter ein.

**Änderungen beim Neustart vergessen** bringt den Pi bei jedem Neustart in den alten Zustand zurück, zum Beispiel für ein Klassenzimmer. Alles, was Sie nach dem Einschalten speichern, geht beim nächsten Neustart verloren, auch Dokumente und Fotos im persönlichen Ordner. Dateien auf einem USB-Laufwerk bleiben. Ausschalten auf derselben Seite; auch dafür ist ein Neustart nötig.

## Erweitert
<!-- pages: advanced risky -->
Was nur wenige brauchen. Lass eine Einstellung, wie sie ist, wenn du nicht weißt, was sie tut.

Der erste Teil ist harmlos: Anmelden über ein serielles Kabel, die Namen der Netzwerkadapter, Starten oder Installieren über das Netzwerk und ein alter Fernseher. **Vom Netzwerk starten** tut nur etwas, wenn auf keinem Laufwerk ein System ist.

Unter **Kann Schaden anrichten** kann ein Fehler dich das System kosten. Darum sagt jede Einstellung, was schiefgehen kann, und fragt noch einmal. Mach zuerst eine Sicherung.

- **Bootloader zurücksetzen** hilft, wenn der Pi nach einer Änderung am Startprogramm schlecht startet.
- **Testversionen (Beta)** bringen Updates, die noch nicht fertig sind. Zurück zu den alten Versionen geht es nicht einfach.
- **Administrator ohne Passwort** lässt jedes Programm den ganzen Pi ändern. Zum Einschalten brauchst du dein Passwort, zum Ausschalten nicht.

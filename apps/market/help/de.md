# Hilfe zu Markt

## Apps finden und installieren
<!-- pages: picks all internet office graphics media education programming games tools -->
In Markt bekommen Sie Software für Ihren Pi. **Empfohlen** ist eine kurze Liste guter Apps; die Gruppen links zeigen den Rest, und *Apps suchen…* findet eine App nach Name oder Funktion.

![Markt mit den empfohlenen Apps](images/recommended.png)

Klicken Sie auf eine App, um mehr über sie zu lesen, und dann auf **Installieren**. **Öffnen** startet eine installierte App. Zum Installieren braucht es eine Internetverbindung.

Oben bei **Empfohlen** steht die **App der Woche**: jede Woche eine andere. Mit der Taste auf einer Karte installieren oder öffnen Sie eine App direkt.

Sie können gleich die nächste App wählen: Markt erledigt alles nacheinander. Eine App, die noch nicht an der Reihe ist, zeigt **Wartet**; klicken Sie darauf, um sie wieder herauszunehmen. Die Zeile unten sagt, was gerade läuft und wie viele warten; ein Klick öffnet die Liste oben unter **Installiert**. Sie können Markt schließen: Es geht weiter, und eine Benachrichtigung kommt, wenn alles fertig ist. Klappt etwas nicht, geht der Rest weiter und der Grund steht bei dieser App. Auch Entfernen und Updates kommen in die Warteschlange; ein Paket aus einer Datei fragt nach Ihrem Passwort und kann beginnen, wenn die Warteschlange fertig ist.

## Eine App entfernen
<!-- pages: installed lychee -->
Unter **Installiert** stehen die Apps, die Sie mit Markt hinzugefügt haben, auch die aus einer Datei. Öffnen Sie eine und klicken Sie auf **Entfernen**, dann zur Bestätigung auf **Wirklich entfernen?** Bei jeder steht, woher sie kommt: aus einer Softwarequelle wie Debian oder Raspberry Pi oder aus einer Datei.

Unter **Von Lychee** stehen die Apps von Lychee Desktop selbst, auf die Sie verzichten können: Fotos, Musik, Camera Studio, Pi Lab und Pit Crew. Haben Sie eine entfernt oder bei der Einrichtung ausgeschaltet, installieren Sie sie hier wieder. Dafür ist eine Internetverbindung nötig. Ihre eigenen Dateien bleiben erhalten.

## Ein Paket aus einer Datei installieren
<!-- pages: file -->
Manche Hersteller bieten ihre App als Datei an, die auf **.deb** endet. Doppelklicken Sie darauf in Dateien, oder wählen Sie in Markt **Aus einer Datei** und dann **Datei auswählen…**.

Markt zeigt zuerst, was darin ist: den Namen, die Version, den Hersteller und was sonst noch installiert oder entfernt wird. Geben Sie dann Ihr Passwort ein und klicken Sie auf **Installieren**.

- Ein Paket kann alles auf Ihrem Pi ändern, und Debian und Lychee haben es nicht geprüft. Installieren Sie nur Pakete von Herstellern, denen Sie vertrauen.
- Wählen Sie auf einer Website die Datei für **arm64**. Eine Datei für **amd64** ist für einen gewöhnlichen PC.
- Entfernen: Öffnen Sie es unter **Installiert**, oder wählen Sie die Datei noch einmal. Ein Paket, das nicht im Menü steht, finden Sie dort auch, unter seinem eigenen Namen.

## Updates
<!-- pages: updates -->
Alles, was aktualisiert werden kann, steht hier an einem Ort: Ihre Apps, das System, Lychee Desktop und der **Bootloader** (das eigene Startprogramm des Pi).

![Die Seite Updates](images/updates.png)

- **Alle aktualisieren** installiert alles.
- **Updates automatisch installieren** erledigt das jeden Tag im Hintergrund. Der Bootloader wird nur aktualisiert, wenn Sie *Alle aktualisieren* wählen.
- Manchmal bittet Markt Sie, **den Pi neu zu starten**, um abzuschließen.
- Wenn der Pi bei jedem Neustart Änderungen vergisst (Einstellungen → Start und Tempo), warten Updates, bis Sie das ausschalten.

## Alle Pakete
<!-- pages: packages -->
Wer möchte, schaltet unten links **Erweitert** ein und durchsucht jedes Paket, auch solche, die keine Apps sind, wie Bibliotheken und Werkzeuge für das Terminal. Für den Alltag braucht man das nicht.

## Softwarequellen
<!-- pages: sources -->
Auch unter **Erweitert**: **Softwarequellen** zeigt, woher Software und Updates kommen. Bei denen, die Lychee braucht, steht **Erforderlich**; die anderen können Sie ausschalten.

Mit **Optionen**, bei Debian und Raspberry Pi, schalten Sie Teile dieser Quellen ein oder aus: zusätzliche Software, Zwischenupdates, Testupdates und Quellcode. Bei jedem steht, wofür er ist. Ist **Quellcode** an, holt `apt source name` im Terminal den Quellcode eines Pakets. Was jeder Pi braucht, ist immer an.

Manche Hersteller haben eine eigene Quelle, damit ihre App auch Updates bekommt:

1. Suchen Sie auf der Website des Herstellers, wie man die App unter **Debian** installiert, und kopieren Sie die Zeilen für das Terminal.
2. Wählen Sie **Quelle hinzufügen…**, fügen Sie die Zeilen ein und klicken Sie auf **Prüfen**. Markt liest sie nur und führt nichts aus.
3. Markt zeigt, von wem die Quelle ist und wie viele Pakete sie hat. Geben Sie Ihr Passwort ein und klicken Sie auf **Hinzufügen**. Installieren Sie danach die App über ihren Namen.

- Wer eine Quelle betreibt, kann alles auf Ihrem Pi ändern, auch mit jedem späteren Update. Fügen Sie nur Quellen von Herstellern hinzu, denen Sie vertrauen.
- **Entfernen** nimmt eine Quelle weg, die Sie hier hinzugefügt haben. Was Sie daraus installiert haben, bleibt, bekommt aber keine Updates mehr.

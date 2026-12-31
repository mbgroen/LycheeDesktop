# Hilfe zu Laufwerke

## Was Sie sehen
<!-- pages: drives -->
Links stehen die Datenträger dieses Pi. **Angeschlossene Laufwerke** sind die USB-Festplatten, Sticks und Speicherkarten, die Sie entfernen oder formatieren können. **In diesem Pi** stehen die Datenträger, die eingebaut sind oder die das System verwendet. Eine eingebaute Festplatte, die das System nicht verwendet, lässt sich ebenfalls öffnen, umbenennen und formatieren; eventuell wird nach Ihrem Passwort gefragt, und auswerfen lässt sie sich nicht. Einen Datenträger, den das System verwendet, können Sie nur ansehen.

Rechts oben sehen Sie, wie viel Platz frei ist, mit den Knöpfen **Öffnen**, **Umbenennen…**, **Auswerfen**, **Prüfen** und **Formatieren…**. Liegt mehr als eines auf einem Laufwerk, hat jeder Teil eine eigene Zeile. **Details** zeigt das Technische: Modell, Gerät, Dateisystem, Ordner und die Aufteilung des Datenträgers.

- **Öffnen** zeigt die Dateien.
- **Auswerfen** schreibt die letzten Dateien, sodass Sie das Laufwerk sicher abziehen können. Tun Sie das immer zuerst.
- **Wieder verbinden** holt ein Laufwerk zurück, das Sie ausgeworfen haben und das noch im Pi steckt.
- Ein verschlüsseltes Laufwerk öffnet sich mit seinem Passwort: Wählen Sie **Öffnen…**.

## Den Namen ändern
**Umbenennen…** gibt einem Laufwerk einen anderen Namen. Die Dateien bleiben erhalten. Das Laufwerk wird kurz geschlossen; schließen Sie also zuerst Dateien, die darauf geöffnet sind.

Ein Name kann bei FAT32 und exFAT 11 Zeichen haben, bei ext4 16; bei FAT32 steht er immer in Großbuchstaben.

## Prüfen und reparieren
**Prüfen** sucht nach Fehlern auf einem Laufwerk, zum Beispiel wenn sich Dateien nicht mehr öffnen lassen oder das Laufwerk ohne Auswerfen abgezogen wurde. Nichts auf dem Laufwerk ändert sich. Es wird kurz geschlossen, schließen Sie also zuerst Dateien, die darauf geöffnet sind. Bei einem großen Laufwerk kann es viele Minuten dauern.

Gibt es Fehler, können Sie **Reparieren…** wählen. Das ändert das Laufwerk, und beschädigte Dateien können verloren gehen: Kopieren Sie Ihre Dateien zuerst auf ein anderes Laufwerk, falls sie sich noch öffnen lassen.

- **exFAT**, **FAT32** und **ext4** lassen sich prüfen und reparieren.
- **NTFS** gehört zu Windows: Nur Windows kann es richtig prüfen.

## Formatieren
**Formatieren…** macht ein Laufwerk leer und bereit zur Verwendung. **Das löscht alles auf dem ganzen Laufwerk** und lässt sich nicht rückgängig machen. Prüfen Sie also zuerst Hersteller, Größe und Namen.

- **exFAT** funktioniert mit Windows, Mac und Linux: die beste Wahl für die meisten Laufwerke.
- **FAT32** funktioniert auch mit alten Geräten, aber nicht mit Dateien über 4 GB.
- **ext4** ist nur für Linux: am besten für ein Laufwerk, das an diesem Pi bleibt.

## Ein Laufwerk mit Passwort
Schalten Sie beim Formatieren **Mit einem Passwort verschlüsseln** ein. Was Sie auf dem Laufwerk speichern, kann dann ohne das Passwort niemand lesen, auch nicht, wenn Sie es verlieren. **Wenn Sie das Passwort vergessen, sind Ihre Dateien verloren**: Niemand kann es wiederherstellen.

Wenn Sie das Laufwerk anschließen, wählen Sie **Öffnen…** und geben das Passwort ein. **Sperren** schließt es wieder, ebenso das Auswerfen.

- Ein solches Laufwerk verwendet ext4 und öffnet sich nur unter Linux, wie auf diesem Pi, nicht unter Windows oder auf einem Mac.
- Das Öffnen braucht bis zu 1 GB Speicher. Auf einem Pi mit wenig Speicher gelingt es vielleicht nicht, wenn das Laufwerk auf einem größeren Pi erstellt wurde.

## Ein Abbild auf eine Karte schreiben
**Abbild schreiben…** bringt ein Abbild auf eine Karte oder einen Stick, etwa ein heruntergeladenes System für einen Raspberry Pi. **Dabei wird alles auf dem ganzen Laufwerk gelöscht**. Laufwerke sieht zuerst nach, ob die Datei in Ordnung ist und passt, und fragt erst dann. Sie geben Ihr Passwort ein, und nach dem Schreiben wird alles noch einmal gelesen und verglichen.

Wenn Sie mittendrin anhalten, ist das Laufwerk nicht benutzbar, bis Sie wieder ein Abbild schreiben oder es formatieren.

- Es geht mit .img und .iso, auch gepackt als .xz, .zst, .gz, .bz2 oder .zip.
- Sie möchten vorher einen Namen, ein Passwort oder WLAN einstellen? Das kann Raspberry Pi Imager.

## Ein Laufwerk in Partitionen aufteilen
Eine Partition ist ein Teil eines Laufwerks, der sich wie ein eigenes Laufwerk verhält. Wählen Sie ein Laufwerk: Das Bild zeigt alle Partitionen und den freien Platz, von Anfang bis Ende. Klicken Sie auf einen Block; darunter steht, was Sie damit tun können. Was für das ganze Laufwerk gilt, steht unter **Ganzes Laufwerk**.

- **Neue Partition…** erstellt eine im freien Platz. Die anderen bleiben, wie sie sind.
- **Entfernen…** löscht nach einer Frage eine Partition mit allem darauf.
- **Größe ändern…** macht eine ext4-Partition größer oder kleiner; Ihre Dateien bleiben erhalten. Größer geht nur, wenn direkt dahinter freier Platz ist. Kopieren Sie wichtige Dateien vorher auf ein anderes Laufwerk.

Die Größe von exFAT, FAT32, NTFS und verschlüsselten Partitionen kann der Pi nicht ändern. Kopieren Sie dann die Dateien, entfernen Sie die Partition und erstellen Sie eine neue.

## Der Zustand eines Datenträgers
Viele Festplatten überwachen sich selbst (SMART). Meldet ein Datenträger etwas, sehen Sie es unter **Details** bei **Zustand**. Meldet er, dass er bald ausfallen könnte, steht das ganz oben: Kopieren Sie Ihre Dateien sofort auf eine andere Festplatte, zum Beispiel mit der App Sicherung. Sticks, Speicherkarten und manche USB-Gehäuse melden nichts; dann fehlt die Zeile.

## Beim Anschließen eines Laufwerks
Eine Benachrichtigung, den Ordner sofort öffnen oder nichts: Das wählen Sie in den Einstellungen auf der Seite **Standard-Apps**. Die Schaltfläche **Wenn Sie ein Laufwerk anschließen…** unten links bringt Sie dorthin.

# Hilfe zu Pit Crew

## Etwas fragen
<!-- pages: chat -->
Geben Sie Ihre Frage unten ein und drücken Sie die Eingabetaste; Umschalt+Eingabe beginnt eine neue Zeile. Die Antwort erscheint, während sie geschrieben wird, und **Stopp** bricht sie ab. Links sind Ihre Gespräche. **Neues Gespräch** (Strg+N) beginnt ein leeres; der Papierkorb löscht eines, aber die Dateien in Ihrem Ordner bleiben.

## Dateien und Bilder hinzufügen
<!-- pages: chat -->
Klicken Sie auf die Büroklammer, ziehen Sie Dateien in das Gespräch oder fügen Sie ein kopiertes Bild ein. Sie sehen sie über Ihrer Frage und entfernen sie mit dem Kreuz wieder. Pit Crew bekommt nur eine Kopie dieser Dateien, nicht den Ordner, in dem sie liegen, und kann sie nicht ändern. Was Sie hinzufügen, geht an den Anbieter des Modells. Löschen Sie das Gespräch, verschwinden auch die Kopien.

## Etwas erlauben
<!-- pages: chat -->
Pit Crew kann in Ihrem Ordner Dateien anlegen und ändern und dort Befehle ausführen. Es fragt zuerst und zeigt genau, was es tun will.

- **Erlauben**: nur dieses Mal.
- **Dies in diesem Gespräch immer erlauben**: Es fragt hier nicht mehr danach, bis Sie auf **Wieder fragen** klicken.
- **Ablehnen**: Es geschieht nicht.

Lehnen Sie im Zweifel ab und fragen Sie Pit Crew, wozu es dient.

## Optionen eines Gesprächs
<!-- pages: options -->
Mit **Optionen** wählen Sie, was für dieses Gespräch gilt. Ein neues Gespräch beginnt wieder mit dem Standard.

- **Modell**: das Modell dieses Gesprächs. Nicht jedes Modell kann Bilder ansehen.
- **Internet**: **Aus**: Nichts im Gespräch kann es nutzen. **Nur Erweiterungen**: der Standard; Pit Crew selbst hat kein Internet. **An**: Auch Befehle können es nutzen und könnten nach außen senden, was Pit Crew lesen kann. Sehen Sie also genau hin, was es fragt.
- **Nachdenken**: Länger hilft bei schwierigen Fragen, dauert aber länger und kann mehr kosten.
- **Erweiterungen**: welche teilnehmen.

Nach einer Änderung fragt Pit Crew wieder um Erlaubnis für das, was immer erlaubt war.

## Einen Schlüssel bekommen
<!-- pages: setup -->
Wählen Sie einen Anbieter und klicken Sie auf **Einen Schlüssel erstellen…**. Auf der Website erstellen Sie ein Konto und einen Schlüssel. Kopieren Sie ihn, fügen Sie ihn in Pit Crew ein und klicken Sie auf **Prüfen und speichern**. Geben Sie einen Schlüssel nie weiter.

- **OpenRouter** ist kostenlos: Ein Konto genügt. Sie haben etwa 50 Fragen am Tag, und eine Aufgabe kann mehrere brauchen. Der Anbieter kann diese Zahl ändern.
- **Anthropic** und **OpenAI** verlangen Geld für das, was Sie verbrauchen. Ein Abonnement ihrer eigenen App zählt hierfür nicht.

Ein kostenloses Modell ist manchmal ausgelastet oder langsam; wählen Sie dann ein anderes. Manche funktionieren nur, wenn Sie in den Datenschutzeinstellungen auf der Website von OpenRouter erlauben, dass Ihre Fragen zu ihrer Verbesserung genutzt werden.

## Was es sehen kann
<!-- pages: setup -->
Pit Crew sieht nur die Dateien in dem Ordner, den Sie wählen, und die, die Sie einer Frage hinzufügen, nicht Ihre anderen Dateien. Es hat selbst kein Internet, außer wenn Sie es für ein Gespräch einschalten. Was es liest, wird an den Anbieter gesendet. Halten Sie Passwörter und Privates von anderen aus diesem Ordner heraus, und behalten Sie eine Kopie von Dateien, die Sie nicht verlieren dürfen.

## Eine Erweiterung hinzufügen
<!-- pages: extensions -->
Mit einer Erweiterung kann Pit Crew etwas Neues. Klicken Sie auf **Erweiterung hinzufügen** und fügen Sie ein, was ihre Website für andere Assistenten angibt: einen Befehl, eine Webadresse oder ein Stück Einstellungen. Tragen Sie den Schlüssel ein, falls sie einen braucht, wählen Sie, was sie darf, und klicken Sie auf **Prüfen und hinzufügen**. Pit Crew startet sie einmal und zeigt, was sie kann. Gelingt das nicht, wird nichts gespeichert.

Mit dem Schalter schalten Sie sie ein und aus. Klicken Sie auf eine Erweiterung, um sie zu ändern oder zu entfernen. Manche brauchen zuerst ein Programm: Installieren Sie für einen Befehl, der mit `npx` beginnt, das Paket `npm`.

## Eine Erweiterungsdatei hinzufügen
<!-- pages: extensions -->
Manche Erweiterungen sind eine Datei, die auf `.mcpb` endet. Doppelklicken Sie darauf in Dateien, oder klicken Sie auf **Erweiterung hinzufügen** und dann auf **Datei auswählen…**. Sie sehen, wer angibt, sie gemacht zu haben, und was sie kann; niemand hat das geprüft. Füllen Sie die Einstellungen aus und klicken Sie auf **Prüfen und hinzufügen**. Eine neuere Datei derselben Erweiterung ersetzt die alte und behält Ihre Einstellungen.

Danach ist es eine eigene Erweiterung in der Liste. Klicken Sie daneben auf **Einstellungen**, um die Einstellungen später zu ändern oder sie zu entfernen. Die Datei selbst brauchen Sie nicht mehr.

Braucht sie Node, installiert Pit Crew es mit einem Klick. Manche Dateien sind nur für Mac oder Windows; dann sagt Pit Crew das. Fragt eine Einstellung nach einer versteckten Datei, etwa einem Schlüssel für SSH, tippen Sie ein, wo sie liegt, zum Beispiel `~/.ssh/id_ed25519`: Dann darf die Erweiterung nur diese Datei lesen.

## Was eine Erweiterung darf
<!-- pages: extensions -->
Eine Erweiterung ist ein Programm von jemand anderem und wird deshalb abgeschirmt. Sie sieht nur die Ordner, die Sie wählen, und nutzt das Netzwerk nur, wenn Sie es erlauben. Ihre Schlüssel sind im Schlüsselbund. Pit Crew fragt, bevor es eine Erweiterung verwendet; **Dies in diesem Gespräch immer erlauben** gilt dann für eine Sache, die die Erweiterung kann, nicht für alle.

Eine Erweiterung mit einer Webadresse arbeitet auf dem Computer von jemand anderem, und was Pit Crew fragt, geht dorthin. Fügen Sie also nur eine Erweiterung hinzu, der Sie vertrauen.

## Im Terminal
<!-- pages: terminal -->
Pit Crew funktioniert auch in einem Terminal, und von einem anderen Computer aus über SSH: Geben Sie `pitcrew` ein. Die Gespräche, das Modell und die Erweiterungen sind dieselben wie im Fenster. `pitcrew -c` macht mit Ihrem letzten Gespräch weiter, und `pitcrew "Ihre Frage"` fragt sofort etwas. Unten stehen die Tasten, die Sie verwenden können. Auf dem Pi selbst fügen Sie mit **Strg+V** oder einem Rechtsklick ein; über SSH mit den Tasten Ihres eigenen Terminalprogramms. Mit **F6** wählen Sie die Optionen des Gesprächs, und mit **Strg+O** fügen Sie eine Datei hinzu.

Wenn Pit Crew um Erlaubnis bittet, drücken Sie **1** zum Erlauben, **2**, um es in diesem Gespräch immer zu erlauben, oder **3** zum Ablehnen. Über SSH kann der Schlüsselbund gesperrt sein: Geben Sie dann sein Passwort ein, meist das, mit dem Sie sich anmelden. Erweiterungen fügen Sie im Fenster hinzu.

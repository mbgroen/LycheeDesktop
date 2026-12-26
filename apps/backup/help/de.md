# Hilfe zur Sicherung

## Meine Dateien
<!-- pages: home -->
Das sind Ihre Dokumente, Bilder, Musik und die Einstellungen Ihrer Apps (Ihr persönlicher Ordner). Schließen Sie einen USB-Stick oder eine Festplatte an, klicken Sie das Laufwerk unter **Schritt 1: Laufwerk wählen** an und dann auf **Jetzt sichern**. Die Sicherung kommt in den Ordner *Lychee backup*; was sonst auf dem Laufwerk ist, bleibt. Mit **Anderes Laufwerk wählen…** wählen Sie ein anderes Laufwerk.

- Gelöschte Dateien werden auch aus der Sicherung entfernt. Temporäre Dateien und der Papierkorb werden ausgelassen.
- **Zurückholen…** holt Dateien zurück. Neuere Dateien auf dem Computer bleiben erhalten, und nichts wird entfernt.
- Wählen Sie **Auswerfen**, bevor Sie das Laufwerk abziehen.
- Auch eine zweite, eingebaute Festplatte lässt sich wählen. Beachten Sie: Geht der Computer kaputt oder wird er gestohlen, ist auch diese Sicherung verloren.

## Der ganze Computer
<!-- pages: system -->
Kopiert alles auf eine andere Festplatte, von der der Computer starten kann: das System, Ihre Apps und die Dateien aller Benutzer. Zum Beispiel für den Umzug auf eine größere oder schnellere Festplatte oder als Reserve.

- Wählen Sie die Festplatte. Hersteller, Größe und jetziger Inhalt helfen bei der Wahl. **Alles darauf wird gelöscht**, deshalb wird Ihr Passwort verlangt.
- Eine zu kleine Festplatte oder eine, die das System benutzt, lässt sich nicht wählen.
- Sie können währenddessen weiterarbeiten. Wenn Sie abbrechen, kann von dieser Festplatte nicht gestartet werden.
- *Raspberry Pi*: Die Kopie kann auf eine SSD, ein USB-Laufwerk oder eine Speicherkarte. Unter Einstellungen → Start und Tempo wählen Sie, was er zuerst versucht.
- *PC oder Laptop*: Wählen Sie die Festplatte im Startmenü des Computers selbst, oft mit F12, F11, F8 oder Esc. Die Kopie ändert nichts an der Startreihenfolge des Computers.
- Die alte und die neue Festplatte können zusammen angeschlossen bleiben.

## Ein Computer oder zwei
- **Dieser Computer**: Die Kopie ist genau gleich, auch der Name, die SSH-Schlüssel und die VPN-Verbindungen. Das passt für den Umzug und als Reserve. Benutzen Sie nicht beide gleichzeitig.
- **Ein zweiter**: Die Kopie bekommt eine neue Identität im Netzwerk und neue SSH-Schlüssel. VPN-Verbindungen bleiben, starten aber nicht von selbst, denn ein Schlüssel gilt oft nur für einen Computer zugleich. Geben Sie dem zweiten Computer unter Einstellungen → WLAN und Netzwerk einen anderen Namen.

Die Firewall ist in beiden gleich. Vergisst der Computer Änderungen bei jedem Neustart (Einstellungen → Start und Tempo), schalten Sie das vor dem Kopieren aus.

## Was nicht kopiert werden kann
Das wird geprüft, bevor etwas gelöscht wird. Auf einem PC kann ein System nicht kopiert werden,

- das mit einem alten BIOS statt mit UEFI startet;
- auf einer verschlüsselten oder mit LVM oder RAID aufgeteilten Festplatte;
- das seine Festplatte mit anderen Partitionen teilt, etwa Windows, oder dessen persönliche Ordner auf einer eigenen Partition liegen.

Auslagerungsspeicher (Swap) wird in der Kopie eine Datei. Auch das System auf dem USB-Stick oder der DVD des Installationsprogramms kann nicht kopiert werden: Installieren Sie es zuerst.

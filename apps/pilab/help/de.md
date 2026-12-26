# Hilfe zu Pi Lab

## Die Pins
<!-- pages: pins -->
Der Pi hat 40 Pins, an die Sie LEDs, Taster und Sensoren anschließen können. Pi Lab zeigt sie alle. Klicken Sie auf einen Pin, um zu sehen, was er tut.

![Pi Lab mit dem Pinplan](images/pins.png)

Für einen GPIO-Pin wählen Sie:

- **Eingang**: etwas messen, wie einen Taster.
- **Ausgang**: etwas ein- und ausschalten, wie eine LED.
- **PWM**: eine LED dimmen oder die Drehzahl eines Motors einstellen.

Bei Eingang oder Ausgang sehen Sie ein Beispiel in Python, das Sie **kopieren** oder im Code-Editor öffnen können. **Rückgängig** setzt jeden Pin zurück, den Pi Lab geändert hat.

Mit der Tastatur führt **Tab** zu den Pins, und die **Pfeiltasten** wählen einen aus.

## Sicher arbeiten
Die Pins arbeiten mit **3,3 Volt**. Schließen Sie nie 5 Volt an einen GPIO-Pin an, und setzen Sie immer einen Widerstand vor eine LED. Schalten Sie im Zweifel den Pi aus, bevor Sie Leitungen umstecken.

## Schnittstellen
<!-- pages: interfaces -->
Schalten Sie **I²C**, **SPI**, **seriell** und **1-Wire** ein oder aus: Wege, auf denen der Pi mit Sensoren und anderen Teilen spricht. Manchmal ist ein Neustart nötig, damit die Änderung wirkt. Rechts sehen Sie, was angeschlossen ist: Sensoren, eine Kamera, ein HAT (Aufsteckplatine) oder ein PCIe-Gerät.

## Erste Projekte
<!-- pages: projects -->
Kleine Projekte zum Anfangen, von der blinkenden LED bis zum Temperatursensor. Jedes sagt, was Sie brauchen und wie Sie es anschließen. **Im Pinplan zeigen** markiert die benötigten Pins, und Sie können den Code direkt in Ihrem Editor öffnen.

![Die ersten Projekte](images/projects.png)

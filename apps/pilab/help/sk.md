# Pomocník Pi Lab

## Piny
<!-- pages: pins -->
Pi má 40 pinov na pripojenie LED, tlačidiel a senzorov. Pi Lab ich ukazuje všetky. Kliknutím na pin zistíte, čo robí.

![Pi Lab s mapou pinov](images/pins.png)

Pre GPIO pin si vyberiete:

- **Vstup**: meranie, napríklad tlačidla.
- **Výstup**: zapínanie a vypínanie, napríklad LED.
- **PWM**: stmievanie LED alebo rýchlosť motora.

Pri voľbe Vstup alebo Výstup vidíte príklad v Pythone, ktorý môžete **Kopírovať** alebo otvoriť v editore kódu. **Vrátiť** obnoví všetky piny, ktoré Pi Lab zmenil.

Klávesnicou: **Tab** prejde na piny a **šípkami** vyberiete jeden.

## Buďte opatrní
Piny pracujú na **3,3 voltu**. Na GPIO pin nikdy nepripájajte 5 voltov a pred LED vždy dajte rezistor. Ak si nie ste istí, pred prepájaním vodičov Pi vypnite.

## Rozhrania
<!-- pages: interfaces -->
Zapnite alebo vypnite **I²C**, **SPI**, **sériové** a **1-Wire**: spôsoby, ktorými sa Pi rozpráva so senzormi a inými súčasťami. Niekedy sa zmena prejaví až po reštarte. Vpravo vidíte, čo je pripojené: senzory, kamera, HAT (rozširujúca doska) alebo zariadenie PCIe.

## Začiatočnícke projekty
<!-- pages: projects -->
Malé projekty na začiatok, od blikajúcej LED po teplotný senzor. Pri každom je, čo potrebujete a ako to zapojiť. **Ukázať na mape pinov** označí potrebné piny a kód otvoríte priamo v editore.

![Začiatočnícke projekty](images/projects.png)

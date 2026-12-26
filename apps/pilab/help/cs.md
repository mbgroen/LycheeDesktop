# Nápověda Pi Lab

## Piny
<!-- pages: pins -->
Pi má 40 pinů pro diody, tlačítka a čidla. Pi Lab je ukazuje všechny. Kliknutím na pin zjistíte, co dělá.

![Pi Lab s mapou pinů](images/pins.png)

U pinu GPIO volíte:

- **Vstup**: něco změřit, třeba tlačítko.
- **Výstup**: něco zapínat a vypínat, třeba LED.
- **PWM**: stmívat LED nebo řídit rychlost motoru.

U Vstupu nebo Výstupu uvidíte příklad v Pythonu, který můžete **zkopírovat** nebo otevřít v editoru. **Vrátit** obnoví všechny piny změněné Pi Labem.

Na klávesnici přejdete klávesou **Tab** na piny a **šipkami** jeden vyberete.

## Bezpečnost
Piny pracují na **3,3 voltu**. Nikdy nepřipojujte 5 voltů na pin GPIO a před LED vždy dejte rezistor. Při pochybnostech Pi před přepojováním vypněte.

## Rozhraní
<!-- pages: interfaces -->
Zapínejte a vypínejte **I²C**, **SPI**, **sériový** a **1-Wire**: tak Pi komunikuje s čidly a dalšími díly. Někdy je nutný restart. Vpravo vidíte, co je připojeno: čidla, kamera, HAT (rozšiřující deska) nebo zařízení PCIe.

## První projekty
<!-- pages: projects -->
Malé projekty na začátek, od blikající diody po teplotní čidlo. Každý řekne, co potřebujete a jak zapojit. **Ukázat na mapě pinů** vyznačí piny a kód otevřete v editoru.

![První projekty](images/projects.png)

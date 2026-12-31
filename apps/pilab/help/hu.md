# A Pi Lab súgója

## A lábak
<!-- pages: pins -->
A Pin 40 láb van LED-ek, gombok és érzékelők csatlakoztatásához. A Pi Lab mindet megmutatja. Kattintson egy lábra, hogy lássa, mire való.

![A Pi Lab a lábkiosztással](images/pins.png)

Egy GPIO-lábhoz választhat:

- **Bemenet**: mérés, például gomb.
- **Kimenet**: be- és kikapcsolás, például LED.
- **PWM**: LED halványítása vagy motor sebességének beállítása.

Bemenetnél vagy Kimenetnél Python-példát lát, amelyet a **Másolás** gombbal lemásolhat, vagy megnyithat a kódszerkesztőben. A **Visszavonás** visszaállít minden lábat, amelyet a Pi Lab módosított.

Billentyűzettel a **Tab** a lábakra lép, a **nyílbillentyűk** választanak egyet.

## Biztonság
A lábak **3,3 voltosak**. Soha ne kössön 5 voltot GPIO-lábra, és a LED elé mindig tegyen ellenállást. Ha bizonytalan, kapcsolja ki a Pit, mielőtt átdugja a vezetékeket.

## Interfészek
<!-- pages: interfaces -->
Kapcsolja be vagy ki az **I²C**, **SPI**, **soros** és **1-Wire** kapcsolatot: így beszélhet a Pi érzékelőkkel és más alkatrészekkel. Néha újraindítás kell, hogy a módosítás érvényes legyen. Jobbra látja, mi van csatlakoztatva: érzékelők, kamera, HAT (kiegészítő panel) vagy PCIe-eszköz.

## Kezdő projektek
<!-- pages: projects -->
Kis projektek kezdéshez, a villogó LED-től a hőmérséklet-érzékelőig. Mindegyiknél le van írva, mi kell és hogyan kell bekötni. A **Mutatás a lábkiosztáson** megjelöli a használandó lábakat, a kódot pedig rögtön megnyithatja a szerkesztőben.

![A kezdő projektek](images/projects.png)

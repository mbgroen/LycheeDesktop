# Pi Labin ohje

## Nastat
<!-- pages: pins -->
Pi:ssä on 40 nastaa LEDeille, painikkeille ja antureille. Pi Lab näyttää ne kaikki. Napsauta nastaa nähdäksesi, mitä se tekee.

![Pi Lab ja nastakartta](images/pins.png)

GPIO-nastalle valitset:

- **Tulo**: mittaa jotain, kuten painiketta.
- **Lähtö**: kytkee jotain päälle ja pois, kuten LEDiä.
- **PWM**: himmentää LEDiä tai säätää moottorin nopeutta.

Tulossa tai Lähdössä näet Python-esimerkin, jonka voit **kopioida** tai avata editorissa. **Kumoa** palauttaa kaikki Pi Labin muuttamat nastat.

Näppäimistöllä **Tab** vie nastoihin ja **nuolinäppäimillä** valitaan yksi.

## Turvallisuus
Nastat toimivat **3,3 voltilla**. Älä koskaan kytke 5 volttia GPIO-nastaan ja laita aina vastus LEDin eteen. Jos olet epävarma, sammuta Pi ennen johtojen siirtämistä.

## Liitännät
<!-- pages: interfaces -->
Kytke **I²C**, **SPI**, **sarja** ja **1-Wire** päälle ja pois: näin Pi keskustelee antureiden ja muiden osien kanssa. Joskus tarvitaan uudelleenkäynnistys. Oikealla näet, mitä on liitetty: anturit, kamera, HAT (lisäkortti) tai PCIe-laite.

## Ensimmäiset projektit
<!-- pages: projects -->
Pieniä projekteja alkuun, vilkkuvasta LEDistä lämpötila-anturiin. Jokainen kertoo, mitä tarvitset ja miten kytket. **Näytä nastakartalla** merkitsee nastat, ja koodin voit avata editorissa.

![Ensimmäiset projektit](images/projects.png)

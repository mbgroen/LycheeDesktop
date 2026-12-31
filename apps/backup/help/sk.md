# Pomocník Zálohy

## Moje súbory
<!-- pages: home -->
Sú to vaše dokumenty, obrázky, hudba a nastavenia aplikácií (váš domovský priečinok). Pripojte USB kľúč alebo disk, kliknite naň pod **Krok 1: vyberte disk** a kliknite na **Zálohovať teraz**. Záloha sa uloží do priečinka *Lychee backup*; ostatný obsah disku ostane. **Vybrať iný disk…** umožní zvoliť iný.

- Odstránené súbory sa odstránia aj zo zálohy. Dočasné súbory a Kôš sa preskakujú.
- **Obnoviť…** vráti súbory späť. Novšie súbory na Pi ostanú a nič sa neodstráni.
- Pred vybratím disk vysuňte tlačidlom **Vysunúť**.
- Vybrať sa dá aj druhý disk vstavaný v Pi. Pozor: ak sa Pi pokazí alebo ho niekto ukradne, stratí sa aj táto záloha.

## Celé Pi
<!-- pages: system -->
Skopíruje všetko na iný disk, z ktorého sa Pi vie spustiť: systém, aplikácie aj súbory všetkých. Použite to na prechod na väčší či rýchlejší disk alebo ako rezervu.

- Vyberte disk. Výrobca, veľkosť a jeho súčasný obsah vám pomôžu vybrať ten správny. **Všetko na ňom sa vymaže**, preto sa pýta heslo.
- Disk, ktorý je primalý alebo ho používa systém, sa vybrať nedá.
- Počas kopírovania môžete ďalej pracovať. Ak ho zastavíte, z disku sa nedá spúšťať.
- Kópia môže byť na SSD, USB disku alebo pamäťovej karte. Čo sa skúša najprv, vyberiete v Nastavenia → Spustenie a rýchlosť.
- Starý aj nový disk môžu ostať pripojené naraz.

## Jedno Pi alebo dve
- **Toto Pi**: kópia je úplne rovnaká, aj s názvom, kľúčmi SSH a pripojeniami VPN. To je správne pri sťahovaní a rezervnom disku. Nepoužívajte obe naraz.
- **Druhé**: kópia dostane v sieti novú identitu a nové kľúče SSH. Pripojenia VPN ostanú, ale nespúšťajú sa samy, lebo jeden kľúč často funguje naraz len na jednom Pi. Druhému Pi dajte iný názov v Nastavenia → Wi-Fi a sieť.

Firewall je v oboch rovnaký. Ak Pi pri každom reštarte zabúda zmeny (Nastavenia → Spustenie a rýchlosť), pred kopírovaním to vypnite.

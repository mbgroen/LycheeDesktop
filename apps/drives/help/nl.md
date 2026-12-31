# Hulp bij Schijven

## Wat je ziet
<!-- pages: drives -->
Links staan de schijven van deze Pi. **Aangesloten schijven** zijn de USB-schijven, sticks en geheugenkaarten die je eruit kunt halen of formatteren. **In deze Pi** staan de schijven die ingebouwd zijn of die het systeem gebruikt. Een ingebouwde schijf die het systeem niet gebruikt, kun je ook openen, een andere naam geven en formatteren; er kan om je wachtwoord worden gevraagd, en uitwerpen kan niet. Een schijf die het systeem gebruikt, kun je alleen bekijken.

Rechts zie je bovenaan hoeveel ruimte er vrij is, met de knoppen **Openen**, **Naam wijzigen…**, **Uitwerpen**, **Controleren** en **Formatteren…**. Staat er meer dan één ding op een schijf, dan heeft elk deel een eigen regel. **Details** toont de technische dingen: het model, het apparaat, het bestandssysteem, de map en hoe de schijf is ingedeeld.

- **Openen** laat de bestanden zien.
- **Uitwerpen** schrijft de laatste bestanden weg, zodat je de schijf veilig kunt weghalen. Doe dit altijd eerst.
- **Opnieuw koppelen** haalt een schijf terug die je hebt uitgeworpen en die nog in de Pi zit.
- Een versleutelde schijf gaat open met het wachtwoord: kies **Openen…**.

## De naam wijzigen
**Naam wijzigen…** geeft een schijf een andere naam. De bestanden blijven staan. De schijf wordt even gesloten, dus sluit eerst bestanden die erop open staan.

Een naam mag 11 tekens hebben bij FAT32 en exFAT, en 16 bij ext4; bij FAT32 is hij altijd in hoofdletters.

## Controleren en herstellen
**Controleren** zoekt naar fouten op een schijf, bijvoorbeeld als bestanden niet meer opengaan, of als de schijf eruit is gehaald zonder hem uit te werpen. Er verandert niets op de schijf. Hij wordt even gesloten, dus sluit eerst bestanden die erop open zijn. Bij een grote schijf kan het vele minuten duren.

Zijn er fouten, dan kun je **Herstellen…** kiezen. Dat verandert de schijf wel, en beschadigde bestanden kunnen verloren gaan: kopieer je bestanden eerst naar een andere schijf, als je ze nog kunt openen.

- **exFAT**, **FAT32** en **ext4** kunnen worden gecontroleerd en hersteld.
- **NTFS** hoort bij Windows: alleen Windows kan het goed controleren.

## Formatteren
**Formatteren…** maakt een schijf leeg en klaar voor gebruik. **Dit wist alles op de hele schijf** en kan niet ongedaan worden gemaakt. Kijk dus eerst goed naar het merk, de grootte en de namen die erop staan.

- **exFAT** werkt op Windows, Mac en Linux: de beste keuze voor de meeste schijven.
- **FAT32** werkt ook op oude apparaten, maar niet met bestanden groter dan 4 GB.
- **ext4** is alleen voor Linux: het best voor een schijf die op deze Pi aangesloten blijft.

## Een schijf met een wachtwoord
Zet bij het formatteren **Versleutelen met een wachtwoord** aan. Wat je op de schijf bewaart, kan niemand dan zonder het wachtwoord lezen, ook niet als je hem kwijtraakt. **Vergeet je het wachtwoord, dan zijn je bestanden weg**: niemand kan het herstellen.

Als je de schijf aansluit, kies je **Openen…** en typ je het wachtwoord. **Vergrendelen** sluit hem weer, net als uitwerpen.

- Zo'n schijf gebruikt ext4 en gaat alleen open op Linux, zoals deze Pi, niet op Windows of een Mac.
- Openen kost tot 1 GB geheugen. Op een Pi met weinig geheugen lukt het misschien niet met een schijf die op een grotere Pi is gemaakt.

## Een image op een kaart zetten
**Image schrijven…** zet een image op een kaart of stick, zoals een systeem voor een Raspberry Pi dat je hebt gedownload. **Dit wist alles op de hele schijf**. Schijven kijkt eerst of het bestand goed is en past, en vraagt dan pas of het mag. Je typt je wachtwoord, en na het schrijven wordt alles nog eens gelezen en vergeleken.

Stop je halverwege, dan is de schijf niet te gebruiken tot je opnieuw een image schrijft of hem formatteert.

- Het kan met .img en .iso, ook ingepakt als .xz, .zst, .gz, .bz2 of .zip.
- Wil je vooraf een naam, een wachtwoord of wifi instellen? Dat kan Raspberry Pi Imager.

## Een schijf in partities verdelen
Een partitie is een deel van een schijf dat werkt als een eigen schijf. Kies een schijf: het figuur laat al zijn partities en de lege ruimte zien, van begin tot eind. Klik op een blok; eronder staat wat je ermee kunt doen. Wat voor de hele schijf geldt, staat onder **Hele schijf**.

- **Nieuwe partitie…** maakt er een in lege ruimte. De andere blijven zoals ze zijn.
- **Verwijderen…** wist één partitie met alles erop, na een vraag.
- **Grootte wijzigen…** maakt een ext4-partitie groter of kleiner; je bestanden blijven staan. Groter kan alleen als er direct achter lege ruimte is. Kopieer belangrijke bestanden eerst naar een andere schijf.

De grootte van exFAT, FAT32, NTFS en versleutelde partities kan de Pi niet veranderen. Kopieer dan de bestanden, verwijder de partitie en maak een nieuwe.

## De gezondheid van een schijf
Veel schijven houden zichzelf in de gaten (SMART). Meldt een schijf iets, dan zie je dat onder **Details**, bij **Gezondheid**. Meldt hij dat hij binnenkort kapot kan gaan, dan staat dat bovenaan: kopieer je bestanden meteen naar een andere schijf, bijvoorbeeld met de app Back-up. Sticks, geheugenkaarten en sommige USB-behuizingen melden niets; dan staat die regel er niet.

## Als je een schijf aansluit
Een melding, meteen de map openen, of niets: dat kies je in Instellingen, op de pagina **Standaardapps**. De knop **Als je een schijf aansluit…** linksonder brengt je daar.

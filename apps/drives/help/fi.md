# Asemat-sovelluksen ohje

## Mitä näet
<!-- pages: drives -->
Vasemmalla ovat tämän tietokoneen levyt. **Liitetyt asemat** ovat USB-levyjä, tikkuja ja muistikortteja, jotka voit irrottaa tai alustaa. **Tässä tietokoneessa** ovat levyt, jotka ovat sisäisiä tai järjestelmän käytössä. Myös sisäisen levyn, jota järjestelmä ei käytä, voi avata, nimetä uudelleen ja alustaa; sinulta voidaan kysyä salasanaa, eikä levyä voi poistaa käytöstä. Järjestelmän käyttämää levyä voi vain katsella.

Oikealla näet, miten valittu levy on jaettu, ja jokaisesta osasta nimen, vapaan tilan ja tiedostojärjestelmän tyypin.

- **Avaa** näyttää tiedostot.
- **Poista asema** kirjoittaa viimeiset tiedostot, jotta aseman voi irrottaa turvallisesti. Tee se aina ensin.
- Salattu asema avataan Tiedostoissa sen salasanalla.

## Nimen vaihtaminen
**Nimeä uudelleen…** antaa asemalle toisen nimen. Tiedostot säilyvät. Asema suljetaan hetkeksi, joten sulje ensin siinä avoinna olevat tiedostot.

Nimessä voi olla 11 merkkiä FAT32:ssa ja exFATissa ja 16 ext4:ssä; FAT32:ssa se on aina isoin kirjaimin.

## Alustaminen
**Alusta…** tyhjentää aseman käyttövalmiiksi. **Tämä poistaa kaiken koko asemalta** eikä sitä voi perua, joten tarkista ensin merkki, koko ja nimet.

- **exFAT** toimii Windowsissa, Macissa ja Linuxissa: paras valinta useimmille asemille.
- **FAT32** toimii myös vanhoissa laitteissa, mutta ei yli 4 Gt:n tiedostoilla.
- **ext4** on vain Linuxille: paras asemalle, joka pysyy tässä tietokoneessa.

## Levyn kunto
Monet levyt valvovat itseään (SMART). Niiden ilmoitukset näkyvät kohdassa **Kunto**. Jos levy ilmoittaa, että se voi pian rikkoutua, kopioi tiedostosi heti toiselle levylle, esimerkiksi Varmuuskopio-sovelluksella. Muistitikut, muistikortit ja jotkin USB-kotelot eivät ilmoita mitään; silloin riviä ei ole.

## Kun liität aseman
Ilmoitus, kansion avaaminen heti tai ei mitään: valitset sen asetuksissa sivulla **Oletussovellukset**. Painike **Kun liität aseman…** alhaalla vasemmalla vie sinne.

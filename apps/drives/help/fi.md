# Asemat-sovelluksen ohje

## Mitä näet
<!-- pages: drives -->
Vasemmalla ovat tämän Pi:n levyt. **Liitetyt asemat** ovat USB-levyjä, tikkuja ja muistikortteja, jotka voit irrottaa tai alustaa. **Tässä Pi:ssä** ovat levyt, jotka ovat sisäisiä tai järjestelmän käytössä. Myös sisäisen levyn, jota järjestelmä ei käytä, voi avata, nimetä uudelleen ja alustaa; sinulta voidaan kysyä salasanaa, eikä levyä voi poistaa käytöstä. Järjestelmän käyttämää levyä voi vain katsella.

Oikealla ylhäällä näet vapaan tilan ja painikkeet **Avaa**, **Nimeä uudelleen…**, **Poista asema**, **Tarkista** ja **Alusta…**. Jos asemalla on useampi osa, jokaisella on oma rivinsä. **Tiedot** näyttää tekniset asiat: mallin, laitteen, tiedostojärjestelmän, kansion ja levyn osituksen.

- **Avaa** näyttää tiedostot.
- **Poista asema** kirjoittaa viimeiset tiedostot, jotta aseman voi irrottaa turvallisesti. Tee se aina ensin.
- **Yhdistä uudelleen** palauttaa aseman, jonka olet poistanut mutta joka on vielä kiinni Pi:ssä.
- Salattu asema aukeaa salasanalla: valitse **Avaa…**.

## Nimen vaihtaminen
**Nimeä uudelleen…** antaa asemalle toisen nimen. Tiedostot säilyvät. Asema suljetaan hetkeksi, joten sulje ensin siinä avoinna olevat tiedostot.

Nimessä voi olla 11 merkkiä FAT32:ssa ja exFATissa ja 16 ext4:ssä; FAT32:ssa se on aina isoin kirjaimin.

## Tarkistaminen ja korjaaminen
**Tarkista** etsii asemalta virheitä, esimerkiksi kun tiedostot eivät enää aukea tai kun asema on irrotettu poistamatta sitä ensin käytöstä. Mikään asemalla ei muutu. Se suljetaan hetkeksi, joten sulje ensin siinä avoinna olevat tiedostot. Suuri asema voi viedä monta minuuttia.

Jos virheitä on, voit valita **Korjaa…**. Se muuttaa asemaa, ja vaurioituneita tiedostoja voi kadota: kopioi tiedostosi ensin toiselle asemalle, jos voit vielä avata ne.

- **exFAT**, **FAT32** ja **ext4** voidaan tarkistaa ja korjata.
- **NTFS** kuuluu Windowsille: vain Windows voi tarkistaa sen kunnolla.

## Alustaminen
**Alusta…** tyhjentää aseman käyttövalmiiksi. **Tämä poistaa kaiken koko asemalta** eikä sitä voi perua, joten tarkista ensin merkki, koko ja nimet.

- **exFAT** toimii Windowsissa, Macissa ja Linuxissa: paras valinta useimmille asemille.
- **FAT32** toimii myös vanhoissa laitteissa, mutta ei yli 4 Gt:n tiedostoilla.
- **ext4** on vain Linuxille: paras asemalle, joka pysyy tässä Pi:ssä.

## Asema, jolla on salasana
Ota alustaessasi käyttöön **Salaa salasanalla**. Silloin kukaan ei voi lukea aseman tiedostoja ilman salasanaa, vaikka asema katoaisi. **Jos unohdat salasanan, tiedostosi on menetetty**: kukaan ei voi palauttaa sitä.

Kun liität aseman, valitse **Avaa…** ja kirjoita salasana. **Lukitse** sulkee sen taas, samoin aseman poistaminen.

- Tällainen asema käyttää ext4:ää ja aukeaa vain Linuxissa, kuten tässä Pi:ssä, ei Windowsissa eikä Macissa.
- Avaaminen vaatii jopa 1 Gt muistia. Pi:llä, jossa on vähän muistia, isommalla Pi:llä tehty asema ei ehkä aukea.

## Levykuvan kirjoittaminen kortille
**Kirjoita levykuva…** vie kortille tai tikulle levykuvan, esimerkiksi lataamasi Raspberry Pi:n järjestelmän. **Tämä poistaa kaiken koko asemalta**. Asemat katsoo ensin, onko tiedosto kunnossa ja mahtuuko se, ja kysyy vasta sitten. Kirjoitat salasanasi, ja kirjoittamisen jälkeen kaikki luetaan uudelleen ja verrataan.

Jos pysäytät kesken, asemaa ei voi käyttää ennen kuin kirjoitat levykuvan uudelleen tai alustat aseman.

- Se toimii .img- ja .iso-tiedostoilla, myös pakattuina: .xz, .zst, .gz, .bz2 tai .zip.
- Haluatko asettaa nimen, salasanan tai Wi-Fin etukäteen? Sen osaa Raspberry Pi Imager.

## Aseman jakaminen osioihin
Osio on aseman osa, joka toimii kuin oma asemansa. Valitse asema: kuva näyttää kaikki sen osiot ja tyhjän tilan alusta loppuun. Napsauta lohkoa; sen alla on, mitä voit tehdä sille. Koko asemaa koskevat toiminnot ovat kohdassa **Koko asema**.

- **Uusi osio…** luo osion tyhjään tilaan. Muut pysyvät ennallaan.
- **Poista…** poistaa kysymyksen jälkeen yhden osion ja kaiken sillä olevan.
- **Muuta kokoa…** suurentaa tai pienentää ext4-osiota; tiedostosi säilyvät. Suurentaa voi vain, jos heti perässä on tyhjää tilaa. Kopioi tärkeät tiedostot ensin toiselle asemalle.

Pi ei voi muuttaa exFAT-, FAT32-, NTFS- eikä salattujen osioiden kokoa. Kopioi silloin tiedostot, poista osio ja luo uusi.

## Levyn kunto
Monet levyt tarkkailevat itseään (SMART). Kun levy kertoo jotain, näet sen kohdassa **Tiedot**, rivillä **Kunto**. Jos se ilmoittaa voivansa pian hajota, se näkyy ylhäällä: kopioi tiedostosi heti toiselle levylle, esimerkiksi Varmuuskopio-sovelluksella. USB-tikut, muistikortit ja jotkin USB-kotelot eivät kerro mitään; silloin riviä ei ole.

## Kun liität aseman
Ilmoitus, kansion avaaminen heti tai ei mitään: valitset sen asetuksissa sivulla **Oletussovellukset**. Painike **Kun liität aseman…** alhaalla vasemmalla vie sinne.

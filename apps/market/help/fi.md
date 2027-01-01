# Kaupan ohje

## Sovellusten etsiminen ja asentaminen
<!-- pages: picks all internet office graphics media education programming games tools -->
Kaupasta saat ohjelmistoja. **Suositellut** on lyhyt lista hyviä sovelluksia; vasemman reunan ryhmät näyttävät muut, ja *Etsi sovelluksia…* löytää sovelluksen nimen tai tarkoituksen perusteella.

![Kauppa ja suositellut sovellukset](images/recommended.png)

Napsauta sovellusta saadaksesi lisätietoja ja sitten **Asenna**. **Avaa** käynnistää asennetun sovelluksen. Asentamiseen tarvitaan internet.

**Suositeltujen** yläosassa on **Viikon sovellus**: joka viikko eri. Kortin painikkeella asennat tai avaat sovelluksen heti.

Voit valita heti seuraavan sovelluksen: Kauppa tekee kaiken yksi kerrallaan. Sovellus, jonka vuoro ei ole vielä tullut, näyttää **Odottaa**; napsauta sitä, niin se poistuu jonosta. Alareunan rivi kertoo, mitä tehdään ja kuinka moni odottaa; napsautus avaa luettelon kohdan **Asennetut** yläosassa. Voit sulkea Kaupan: työ jatkuu, ja saat ilmoituksen, kun kaikki on valmista. Jos jokin ei onnistu, muut jatkuvat ja syy näkyy kyseisen sovelluksen kohdalla. Myös poistot ja päivitykset menevät jonoon; tiedostosta asennettava paketti kysyy salasanasi ja voi alkaa, kun jono on valmis.

## Sovelluksen poistaminen
<!-- pages: installed lychee -->
**Asennetut**-kohdassa ovat Kaupan kautta lisätyt sovellukset, myös tiedostosta asennetut. Avaa yksi, napsauta **Poista** ja vahvista **Poistetaanko varmasti?**. Jokaisen kohdalla lukee, mistä se on peräisin: ohjelmistolähteestä, kuten Debian tai Raspberry Pi, tai tiedostosta.

**Lycheeltä**-kohdassa ovat ne Lychee Desktopin omat sovellukset, joita ilman pärjää: Kuvat, Musiikki, Camera Studio, Pi Lab ja Pit Crew. Jos poistit sovelluksen täällä tai käyttöönotossa, asenna se täältä uudelleen. Siihen tarvitaan internetyhteys. Omat tiedostosi säilyvät.

## Paketin asentaminen tiedostosta
<!-- pages: file -->
Jotkut tekijät tarjoavat sovelluksensa tiedostona, jonka pääte on **.deb**. Kaksoisnapsauta sitä Tiedostoissa tai valitse Kaupassa **Tiedostosta** ja sitten **Valitse tiedosto…**.

Kauppa näyttää ensin, mitä siinä on: nimen, version, tekijän ja mitä muuta asennetaan tai poistetaan. Kirjoita sitten salasanasi ja napsauta **Asenna**.

- Paketti voi muuttaa kaikkea Pi:ssäsi, eivätkä Debian ja Lychee ole tarkistaneet sitä. Asenna vain sellaisten tekijöiden paketteja, joihin luotat.
- Valitse verkkosivulla tiedosto, joka on tarkoitettu **arm64**:lle. **amd64**-tiedosto on tavalliselle PC:lle.
- Poistaminen: avaa se kohdasta **Asennetut** tai valitse tiedosto uudelleen. Myös paketti, joka ei ole valikossa, on siellä omalla nimellään.

## Päivitykset
<!-- pages: updates -->
Tässä on kaikki päivitettävä: sovelluksesi, järjestelmä, Lychee Desktop ja **käynnistyslatain** (Pi:n käynnistysohjelma).

![Päivitykset-sivu](images/updates.png)

- **Päivitä kaikki** asentaa kaiken.
- **Asenna päivitykset automaattisesti** tekee sen päivittäin taustalla. Käynnistyslatain päivittyy vain valinnalla *Päivitä kaikki*.
- Joskus Kauppa pyytää **käynnistämään Pi:n uudelleen** viimeistelyä varten.
- Jos Pi unohtaa muutokset joka käynnistyksessä (Asetukset → Käynnistys ja nopeus), päivitykset odottavat, kunnes poistat sen käytöstä.

## Kaikki paketit
<!-- pages: packages -->
Halutessasi ota vasemmasta alakulmasta käyttöön **Lisäasetukset** hakeaksesi kaikista paketeista, myös niistä, jotka eivät ole sovelluksia, kuten kirjastoista ja päätetyökaluista. Arjessa sitä ei tarvita.

## Ohjelmistolähteet
<!-- pages: sources -->
Myös **Lisäasetukset**-kytkimen takana: **Ohjelmistolähteet** näyttää, mistä ohjelmistot ja päivitykset tulevat. Lycheen tarvitsemien kohdalla lukee **Tarvitaan**; muut voi poistaa käytöstä.

**Valinnat** Debianin ja Raspberry Pin kohdalla ottaa näiden lähteiden osia käyttöön tai poistaa ne käytöstä: lisäohjelmistot, välipäivitykset, testipäivitykset ja lähdekoodi. Jokaisen kohdalla lukee, mihin se on. Kun **Lähdekoodi** on käytössä, `apt source nimi` hakee päätteessä paketin lähdekoodin. Se, mitä jokainen Pi tarvitsee, on aina käytössä.

Joillakin tekijöillä on oma lähde, jotta heidän sovelluksensa saa myös päivityksiä:

1. Etsi tekijän verkkosivustolta, miten sovellus asennetaan **Debianiin**, ja kopioi päätteen rivit.
2. Valitse **Lisää lähde…**, liitä rivit ja napsauta **Tarkista**. Kauppa vain lukee ne eikä suorita mitään.
3. Kauppa näyttää, kenen lähde se on ja montako pakettia siinä on. Kirjoita salasanasi ja napsauta **Lisää**. Asenna sovellus sitten nimellä.

- Lähteen ylläpitäjä voi muuttaa kaikkea Pi:ssäsi, myös jokaisen myöhemmän päivityksen yhteydessä. Lisää vain sellaisten tekijöiden lähteitä, joihin luotat.
- **Poista** poistaa täällä lisäämäsi lähteen. Siitä asentamasi ohjelmat säilyvät, mutta eivät enää saa päivityksiä.

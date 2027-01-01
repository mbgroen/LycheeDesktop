# Asetusten ohje

## Liikkuminen
Asetukset avautuu yleiskuvaan: tämä Pi, mikä vaatii huomiota (kuten päivitykset tai melkein täysi levy) ja miten verkko, ääni ja ulkoasu on nyt asetettu. Muuta asetusta napsauttamalla riviä.

![Asetusten yleiskuva](images/overview.png)

- **Kirjoita mitä etsit** kohtaan *Etsi asetuksista*, esimerkiksi ”wifi” tai ”salasana”. Enter avaa ensimmäisen tuloksen. Hakukenttä on luettelon yläpuolella joka sivulla.
- Myös Compass (**Super+Väli**) löytää nämä sivut: kirjoita sana siihen ja avaa sivu heti.
- Avaa sivu napsauttamalla. Kaikki ryhmät jäävät vasemmalle, ja avoin ryhmä näyttää sivunsa.
- **Yleiskuva** luettelon ylimpänä palaa alkuun.

Näppäimistöllä: nuolet valitsevat sivun, Enter avaa, **Alt+Vasen** palaa, **Ctrl+F** hakee ja **F1** avaa tämän ohjeen. **?**-painike avaa nykyisen sivun ohjeen.

## Ulkoasu
<!-- pages: appearance -->
- **Vaalea tai tumma**: *Automaattinen* on tumma auringonlaskusta auringonnousuun. Paikka on aikavyöhykkeesi kaupunki; ilman kaupunkia se on tumma klo 20.00–7.00.
- **Teema**: värittää yläpalkin, Dockin, ikkunat ja sovellukset sopivalla taustalla.
- **Tekstin koko** ja **Tausta**: teeman maisema tai oma kuva Kuvat-kansiosta.
- **Dock**: *Palauta vakiosovellukset* kumoaa muutokset. Lisää tai poista sovellus napsauttamalla sitä Dockissa oikealla.
- **Roskakori**: valitse, näkyykö se Dockissa vai työpöydällä. Tiedostoissa se näkyy aina.

![Ulkoasu-sivu](images/appearance.png)

## Omat teemat
**Muuta värejä…** (Ulkoasu-sivu) tekee teeman nykyisestä:

1. Aloita **Teemaväri**-kohdasta: säädä *Väri*, *Kylläisyys* ja *Vaaleus*, tai kirjoita koodi, kuten `#B8304F`. Muut värit seuraavat.
2. Ei vielä aivan? Napsauta toista kohtaa ja muuta sekin väri. Sen jälkeen se ei enää seuraa. *Päivä* ja *Yö* näyttävät molemmat maisemat.
3. Kirjoita nimi ja valitse **Tallenna omaksi teemaksi**. Se näkyy sisäänrakennettujen vieressä ja otetaan heti käyttöön. Muuta sitä valitsemalla taas *Muuta värejä…* ja pitämällä nimi.

![Teeman värien muuttaminen](images/theme-editor.png)

Mihin värit ovat:

- **Teemaväri**: painikkeet ja valitut kohteet. Valkoisen tekstin on oltava siinä luettavaa.
- **Tumma sävy** ja **Vaalea sävy**: värillinen teksti ja pehmeät taustat.
- **Taivas**, **Aurinko** ja **Kukkulat**: päivämaisema. Yöllä, tummassa tilassa, sillä on omat värit ja kuu.

Oman teeman kuvan rasti poistaa sen.

**Teeman jakaminen**: *Tallenna teema tiedostoon* tekee tiedoston toiselle. **Lisää teema** lisää sellaisen. Siinä on vain nimi ja värit, joten sen kokeileminen on turvallista.

## Näytöt
<!-- pages: screens -->
Valitse jokaisen näytön **tarkkuus**, **tekstin ja painikkeiden koko** ja **kierto**. Kahdella näytöllä vedä ne paikoilleen ja valitse **Päänäyttö** (yläpalkki ja Dock) tai **Peilaa näytöt**, esimerkiksi projektorille.

Liitetty näyttö toimii heti, muiden vieressä ja sopivalla tekstikoolla (★). Asetukset muistetaan **näille näytöille**: kotona, töissä ja projektorin kanssa ne voivat olla erilaiset. Muutoksen jälkeen kysytään, onko kuva hyvä; ilman vastausta palataan 15 sekunnin kuluttua.

**Super+P** tai näyttönäppäin vaihtaa: näytöt vierekkäin, sama kaikkialla, vain toinen näyttö, vain oma. **Järjestä automaattisesti** aloittaa alusta.

Raspberry Pi 4:ssä **4K, 60 kuvaa sekunnissa** tekee ensimmäiseen HDMI-liitäntään liitetystä 4K-näytöstä sulavamman.

## Wi-Fi ja verkko
<!-- pages: network -->
Kohdassa **Lähellä olevat Wi-Fi-verkot** valitset verkon: napsauta sitä ja kirjoita salasana. Lukko tarkoittaa, että salasana tarvitaan; *tunnetun* verkon salasana on Pi:llä jo. Oikean yläkulman **pikapaneeli** näyttää samat verkot. Lisäksi täällä ovat:

- Pi:n **nimi** ja **verkko-osoite** sekä puhelimella skannattava koodi;
- tunnetut Wi-Fi-verkot: ensimmäistä lähellä olevaa käytetään; voit unohtaa verkkoja tai liittyä **piilotettuun verkkoon**;
- **Wi-Fi-maa**;
- **Wi-Fi säästää virtaa**: poista käytöstä, jos Wi-Fi katkeilee;
- **kiinteä osoite** palvelinkäytössä. Väärällä osoitteella pääsee vain näytöllä ja näppäimistöllä.
- **oma osoite** kaapelille suoraan toiseen tietokoneeseen ja **välityspalvelin**, jos koulu tai yritys vaatii sen.

## VPN
<!-- pages: vpn -->
VPN:llä Pi menee internetiin palveluntarjoajan palvelimen kautta tai tavoittaa työ- tai kotiverkon muualta. Vain yksi kerrallaan.

Lataa tiedosto palveluntarjoajalta (WireGuard, `.conf`, tai OpenVPN, `.ovpn`) ja napsauta **Valitse tiedosto…**. Laita erilliset varmennetiedostot samaan kansioon. Lisäämisen jälkeen napsauta **Yhdistä**; yläpalkin kilpi kertoo, että se on päällä. WireGuardin voi täyttää myös **Käsin…**.

- Tiedoston komentoja ei koskaan suoriteta; Asetukset näyttää, mitkä jätettiin pois.
- Avaimet ja salasana tallennetaan niin, että vain järjestelmä lukee ne. Tiedoston voi sitten poistaa.
- Kun kaikki liikenne kulkee VPN:n kautta, mikään ei ohita sitä, kun se on yhdistetty. Katkeamisen jälkeen liikenne palaa tavalliselle reitille.
- OpenVPN:ssä valitset, kulkeeko kaikki vai vain VPN:n verkkoon menevä.
- **Etäkäytössä** käyttöön otettu tavoitetaan VPN:n kautta. Muun palomuuri estää.

## Verkkotilit
<!-- pages: accounts -->
Kirjaudu kerran, niin **Sähköposti** ja **Kalenteri** käyttävät tiliä. Valitse laji kohdasta **Lisää tili**:

- **Google**: kirjaudut selaimessasi. Asetukset ei koskaan näe salasanaasi.
- **iCloud**: posti ja kalenteri yhdessä, appikohtaisella salasanalla. Luo se osoitteessa account.apple.com kohdassa Sisäänkirjautuminen ja suojaus. Apple-tilisi salasana ei toimi.
- **Nextcloud**: kalenterit, sovellussalasanalla, jonka luot Nextcloudissasi kohdassa Asetukset → Turvallisuus.
- **Muu sähköposti** ja **Muu kalenteri**: mikä tahansa palveluntarjoaja, jolla on IMAP tai CalDAV. Postipalvelimet löytyvät itsestään; sitä varten vain @-merkin jälkeinen osa lähetetään Thunderbirdin luetteloon. Eikö löytynyt? Käytä **Palvelimet käsin…**.

Salasanaa kokeillaan ensin, ja vain suojatulla yhteydellä. Se on tämän Pi:n avainrenkaassa, ei tiedostossa. Jos tilissä on molemmat, voit valita **Käytä Sähköpostissa** ja **Käytä Kalenterissa**.

Vaihtuiko salasana? Napsauta **Uusi salasana…**. Tilin poistaminen poistaa sen tästä Pi:stä; posti ja tapaamiset jäävät palveluntarjoajalle.

Microsoft (Outlook, Hotmail) ei ole mukana: Microsoft vaatii kirjautumisen, jota Sähköpostissa ei ole. Lue se posti selaimessa. Tilin yhteystietoja ja tiedostoja ei käytetä.

## Sähköposti: lukemattomat viestit ja asetukset
**Vielä lukematon** viesti on lihavoitu, ja sen edessä on värillinen viiva. Viesti lasketaan luetuksi, kun avaat sen. Jos haluat jättää sen myöhemmäksi, napsauta sitä hiiren oikealla painikkeella ja valitse **Merkitse lukemattomaksi**.

Asetukset ovat itse Sähköpostissa: napsauta painiketta, jossa on kolme viivaa, ja sitten **Asetukset**.

- **Valitse automaattisesti seuraava viesti** on täällä pois päältä. Kun se on päällä, Sähköposti avaa uusimman viestin itsestään, ja se lasketaan silloin luetuksi.
- **Näytä keskustelun esikatselu** näyttää luettelossa jokaisen viestin ensimmäiset sanat.
- **Tarkkaile uusia viestejä suljettuna** kertoo uusista viesteistä myös silloin, kun ikkuna on kiinni. Sähköposti jää silloin käyntiin ja käyttää hieman muistia.
- **Tilit** samassa valikossa sisältää allekirjoituksesi ja sen, paljonko vanhaa postia ladataan.

**Eivätkö viestin kuvat näy?** Se on tarkoituksellista: kun ne ladataan, lähettäjä saa tietää, että luet viestin. Napsauta **Näytä**, jos luotat lähettäjään.

## Pääsy ulkoa
<!-- pages: access -->
- **SSH** ja **VNC**: käytä Pi:tä toiselta tietokoneelta, päätteessä tai koko työpöydällä.
- **Jaa kansioita**: avaa kansio Macilla tai PC:llä. Valitse ensin **Jakosalasana** (muu kuin kirjautumissalasana), sitten **Valitse kansio…** ja saavatko muut vain lukea vai myös muuttaa.

Macissa Pi näkyy Finderin *Verkossa*; Windowsissa kirjoita Resurssienhallinnan osoiteriville `\\` ja Pi:n nimi.

**Eikö VNC enää yhdistä, tai sanooko VNC-sovellus, että tämä on toinen Pi?** Sovellus voi yhä muistaa Pi:n ajalta ennen uutta asennusta tai uutta nimeä. Poista Pi sovelluksen luettelosta ja yhdistä nimeen, joka on sivulla **Verkko**. Jos et ole muuttanut mitään, älä hyväksy varoitusta.

**Kopioiminen ja liittäminen VNC:n kautta** toimii molempiin suuntiin, jos VNC-sovelluksesi jakaa leikepöytänsä. Jos mitään ei tule perille, etsi sovelluksen asetuksista *leikepöytä* tai *clipboard*. Jotkin vanhemmat sovellukset välittävät vain länsieurooppalaisia kirjaimia, eivät emojeja.

![Etäkäyttö-sivu](images/access.png)

## Palomuuri
<!-- pages: firewall -->
Sivulla *Pääsy ulkoa*.

**Palomuuri** estää muita tietokoneita yhdistämästä. **Etäkäytössä** käyttöön otettu (SSH, VNC, jaetut kansiot) pysyy tavoitettavana, samoin tulostimet ja kaiuttimet. Itse asentamaasi palvelinta ei tavoiteta, kun muuri on päällä. Onko sinulla oma palomuuri? Se jää ennalleen, eikä kytkin toimi.

## Ääni
<!-- pages: sound -->
Valitse äänilähtö ja mikrofoni, säädä voimakkuus, vasen–oikea-tasapaino ja jokaisen soittavan sovelluksen voimakkuus. **Merkkiääni** soi ilmoituksen saapuessa.

![Ääni-sivu](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Laitteen lisääminen**: aseta se paritustilaan (katso ohje) ja napsauta vieressä **Muodosta pari**. Jos se pyytää koodia, kysymys näkyy oikeassa yläkulmassa.

Lisätyn laitteen voi yhdistää, katkaista, nimetä uudelleen tai **Unohda laite**. Käytä uudelleen muodostamalla pari uudestaan.

## Hiiri ja näppäimistö
<!-- pages: input -->
Säädä osoittimen ja kaksoisnapsautuksen nopeus, luonnollinen vieritys (kuin puhelimessa) ja painikkeiden vaihto vasenkätisille. Näppäimistössä: milloin ja miten nopeasti näppäin toistuu. **Näppäimistöasettelu** on kohdassa *Kieli ja aika*.

**Kosketuslevyllä** on oma nopeus ja vieritys: napauta napsauttaaksesi (kaksi sormea: oikea), napauta ja vedä, oikean napsautuksen tapa painettaessa, ohita kirjoittaessa ja pois hiiren ollessa liitetty. Vieritä kahdella sormella. Nipistyszoomaus toimii sitä tukevissa sovelluksissa, kuten selaimessa; ikkunoiden vaihtaminen kolmella tai neljällä sormella ei onnistu.

Näppäimistön **kirkkaus-, ääni- ja medianäppäimet** toimivat itsestään ja näyttävät hetken muutoksen. Medianäppäimet ohjaavat soivaa, kuten Musiikkia tai selaimen videota. Lentotilanäppäin kytkee Wi-Fin ja Bluetoothin pois ja päälle.

**Kopioiminen ja liittäminen** toimii kaikkialla samalla tavalla: valitse tekstiä ja paina **Ctrl+C** kopioidaksesi, **Ctrl+X** leikataksesi ja **Ctrl+V** liittääksesi, tai avaa valikko hiiren oikealla painikkeella (näppäimistöllä: valikkonäppäin tai Vaihto+F10). Päätteessä näppäimet ovat **Ctrl+Vaihto+C** ja **Ctrl+Vaihto+V**. Kopioimasi säilyy, kun suljet ohjelman, josta se on peräisin, kunnes kopioit jotain muuta tai kirjaudut ulos. Salasanaa ei voi kopioida kentästään, eikä salasanojen hallintaohjelman kopioimaa säilytetä.

## Pikanäppäimet
<!-- pages: shortcuts -->
Sivulla *Hiiri ja näppäimistö*.

Napsauta pikanäppäintä ja paina uudet näppäimet. **Esc** peruuttaa ja **Askelpalautin** poistaa käytöstä. Käytä Superia, Ctrliä tai Altia toisen näppäimen kanssa. **Käynnistä sovellus** -kohdassa annat sovellukselle oman.

Hyödyllisiä: **Super+Väli** avaa Kompassin, **Super+D** näyttää työpöydän, **Super+L** lukitsee näytön.

## Tulostimet
<!-- pages: printers -->
Verkon ja USB:n tulostimet löytyvät itsestään. Napsauta **Lisää tulostin…** ja sitten **Lisää** omasi kohdalla. Täällä voit tulostaa **Testisivun**, valita **Aseta oletukseksi**, nähdä musteen ja peruuttaa töitä.

Ei luettelossa? Tarkista, että tulostin on päällä ja liitetty USB:llä tai samaan verkkoon.

## Oletussovellukset
<!-- pages: defaults -->
Valitse sovellus verkkosivuille, sähköpostille, musiikille, videoille, kuville ja tekstille. **Yksi tiedostotyyppi** -kohdassa valitset muun tietylle tyypille. RTF-tiedostot avautuvat LibreOffice Writerissa, jos se on asennettu, ja muuten sovelluksessa **Tekstieditori**.

Sen alla valitset, mitä tapahtuu, kun liität aseman: ilmoitus, avaaminen Tiedostoissa tai ei mitään. Itse asemat löydät **Asemat**-sovelluksesta: avaaminen, irrottaminen, nimeäminen ja alustaminen.

## Ilmoitukset
<!-- pages: notifications -->
- **Älä häiritse**: ei ponnahduksia eikä ääntä. Viestit odottavat oikean yläkulman pikapaneelissa.
- **Näytä lukitusnäytöllä**: näytön näkevä lukee sovelluksen ja otsikon.
- **Sovellukset**: poista sovelluksen ilmoitukset käytöstä. Sovellus näkyy täällä ensimmäisen ilmoituksensa jälkeen.
- **Numerot Dockissa**: kuvake näyttää sovelluksen uusien ilmoitusten määrän, kunnes avaat sovelluksen tai pikapaneelin. Sähköposti näyttää lukemattomat viestit sellaisina kuin se ne viimeksi näki. Numeroita ei ole, kun *Älä häiritse* on päällä, eikä täällä pois käytöstä otetulla sovelluksella.

## Henkilöt
<!-- pages: users -->
Lisää ja poista henkilöitä, muuta nimiä ja salasanoja ja liitä heidät **ryhmiin**, jotka antavat lisäoikeuksia. Ennen muutoksia ylläpitäjä napsauttaa **Avaa muutoksia varten** ja antaa salasanansa. *Ylläpitäjä* voi muuttaa kaiken; *peruskäyttäjä* käyttää Pi:tä muuttamatta asetuksia.

## Kirjautuminen
<!-- pages: system -->
Sivulla *Henkilöt*.

Vaihda **salasanasi** ja valitse, kysyykö Pi sitä käynnistyessä. *Pyydä salasanaa silti* käynnistää itse, mutta lukitusnäytölle.

Haluaako joku muu käyttää Pi:tä hetken? Lukitse näyttö ja valitse oikealta alhaalta **Vaihda henkilöä**. Ohjelmasi pysyvät avoinna, eikä kukaan muu pääse niihin; musiikki soi, kunnes joku muu on kirjautunut sisään. Valitse kirjautumisruudussa oma nimesi, niin voit jatkaa siitä, mihin jäit. Ennen uudelleenkäynnistystä tai sammutusta Pi kertoo, kuka on yhä kirjautuneena.

Käytätkö **VNC**:tä? Yhteys katkeaa, kun toinen kirjautuu. Yhdistä uudelleen sen käyttäjätunnuksella ja salasanalla, joka on näytöllä.

## Virta ja lukitus
<!-- pages: power -->
Valitse, milloin näyttö sammuu, milloin salasana tarvitaan ja mitä **virtapainike** tekee. Pohjassa muutaman sekunnin se sammuttaa aina. **Super+L** lukitsee heti.

Näytöttömällä, VNC:llä käytettävällä koneella ei ole sammutettavaa: näyttö pysyy päällä, mutta lukittuu valittuna aikana.

Kun **Kokonaan pois sammutuksen jälkeen** on päällä, sammutettu Pi ei käytä juuri lainkaan virtaa. Älä käytä sitä lisäkortin kanssa, joka tarvitsee virtaa koko ajan.

## Esteettömyys
<!-- pages: accessibility -->
Helpottaa näkemistä, kuulemista ja kirjoittamista.

- **Näkeminen**: suuri kontrasti, suurempi teksti, suurempi osoitin ja suurennuslasi: pidä **Super** (Windows-näppäin) ja vieritä. **Vähemmän liikettä** poistaa animaatiot käytöstä.
- **Kuuleminen**: ruudunlukija Orca lukee sen, mihin siirryt Sarkain- ja nuolinäppäimillä. Se asennetaan ensimmäisellä käyttöönotolla.
- **Kirjoittaminen**: näyttönäppäimistö; *alas jäävät näppäimet* antavat painaa Shift, Ctrl tai Alt ennen toista näppäintä; *hitaat näppäimet* laskevat näppäimen vasta hetken pidon jälkeen. **Aina kosketusnäytön kanssa** tuo näppäimistön esiin itsestään.

## Tietoja Pi:stä
<!-- pages: about -->
Pi:n malli, muisti sekä järjestelmän ja Lychee Desktopin versiot. **Avaa Market** vie järjestelmän ja sovellusten päivityksiin.

## Kieli ja aika
<!-- pages: region -->
Valitse valikoiden, päivämäärien ja lukujen **kieli**, **näppäimistöasettelu**, **aikavyöhyke** ja Wi-Fi-maa. Päivä ja aika asetetaan kalenterissa kellon alla.

**Kello** on 24 tunnin (14:30) tai 12 tunnin (2:30 PM) ja **Viikon ensimmäinen päivä** maanantai, lauantai tai sunnuntai. *Automaattinen* noudattaa kieltä. Molemmat toimivat heti: yläpalkki, kalenteri, lukitus- ja kirjautumisnäyttö. GNOME Kalenteri noudattaa myös 12/24 tuntia, mutta viikko alkaa kielen mukaan.

## Käynnistys ja nopeus
<!-- pages: boot -->
Käynnistyksen aikaiset asiat:

- käynnistä työpöydälle vai tekstiin, kuvalla vai tekstillä;
- **Säilytä lokit uudelleenkäynnistyksen jälkeen**, jotta selviää, miksi Pi kaatui;
- **Käynnistetty laitteelta**: asema, jolta Pi toimii nyt;
- **Kokeile ensin**: kokeileeko Pi ensin SD-korttia, SSD:tä vai USB-asemaa;
- päivitä **käynnistyslatain**;
- nopeampi suoritin (vain hyvällä jäähdytyksellä) ja lisälaitteisto: äänikortti, infrapunavastaanotin tai kellomoduuli.

Useimmat muutokset toimivat uudelleenkäynnistyksen jälkeen.

## Suorituskyky
<!-- pages: performance -->
Sivulla *Käynnistys ja nopeus*.

Näe lämpötila, anna Pi 5:llä USB-laitteille enemmän virtaa (vain virallisella 27 W:n tai 5 A:n virtalähteellä) tai aseta kotelotuuletin.

**Unohda muutokset käynnistyksessä** palauttaa Pi:n joka käynnistyksessä, esimerkiksi luokassa. Kaikki sen jälkeen tallennettu häviää, myös asiakirjat ja valokuvat. USB:n tiedostot säilyvät. Poista käytöstä samalla sivulla; vaatii uudelleenkäynnistyksen.

## Lisäasetukset
<!-- pages: advanced risky -->
Asioita, joita vain harva tarvitsee. Jätä asetus ennalleen, jos et tiedä, mitä se tekee.

Ensimmäinen osa on vaaraton: kirjautuminen sarjakaapelilla, verkkosovittimien nimet, käynnistys tai asennus verkosta ja vanha televisio. **Käynnistä verkosta** vaikuttaa vain, kun millään asemalla ei ole järjestelmää.

Kohdassa **Voi aiheuttaa vahinkoa** virhe voi maksaa koko järjestelmän, joten jokainen asetus kertoo, mikä voi mennä vikaan, ja kysyy vielä kerran. Varmuuskopioi ensin.

- **Palauta käynnistyslatain** auttaa, kun Pi käynnistyy huonosti käynnistysohjelman muutoksen jälkeen.
- **Testiversiot (beta)** tuo keskeneräisiä päivityksiä. Vanhoihin versioihin ei voi palata noin vain.
- **Järjestelmänvalvoja ilman salasanaa** antaa jokaisen ohjelman muuttaa koko Pi:tä. Käyttöönotto vaatii salasanasi, poistaminen ei.

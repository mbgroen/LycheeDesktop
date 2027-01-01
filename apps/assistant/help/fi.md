# Pit Crew'n ohje

## Kysyminen
<!-- pages: chat -->
Kirjoita kysymyksesi alas ja paina Enter; Vaihto+Enter aloittaa uuden rivin. Vastaus näkyy sitä mukaa kuin se kirjoitetaan, ja **Pysäytä** keskeyttää sen. Vasemmalla ovat keskustelusi. **Uusi keskustelu** (Ctrl+N) aloittaa tyhjän; roskakori poistaa keskustelun, mutta kansiosi tiedostot säilyvät.

## Tiedostojen ja kuvien lisääminen
<!-- pages: chat -->
Napsauta klemmaria, vedä tiedostoja keskusteluun tai liitä kopioitu kuva. Näet ne kysymyksesi yläpuolella ja poistat ne rastista. Pit Crew saa vain kopion niistä tiedostoista, ei kansiota, jossa ne ovat, eikä se voi muuttaa niitä. Lisäämäsi tiedot menevät mallin palveluntarjoajalle. Kun poistat keskustelun, myös kopiot häviävät.

## Salliminen
<!-- pages: chat -->
Pit Crew voi luoda ja muuttaa tiedostoja kansiossasi ja suorittaa siellä komentoja. Se kysyy ensin ja näyttää tarkasti, mitä se haluaa tehdä.

- **Salli**: vain tämän kerran.
- **Salli tämä aina tässä keskustelussa**: se ei kysy tätä täällä enää, ennen kuin napsautat **Kysy taas**.
- **Kiellä**: sitä ei tehdä.

Jos epäröit, kiellä ja kysy Pit Crew'lta, mihin sitä tarvitaan.

## Keskustelun valinnat
<!-- pages: options -->
Kohdassa **Valinnat** valitset, mikä koskee tätä keskustelua. Uusi keskustelu alkaa taas tavallisilla valinnoilla.

- **Malli**: tämän keskustelun malli. Kaikki mallit eivät osaa katsoa kuvia.
- **Internet**: **Pois**: mikään keskustelussa ei voi käyttää sitä. **Vain laajennukset**: tavallinen valinta; Pit Crew'lla itsellään ei ole internetiä. **Päällä**: myös komennot voivat käyttää sitä ja voisivat lähettää sen, mitä Pit Crew voi lukea. Katso siis tarkkaan, mitä se pyytää.
- **Mietintä**: pidempi auttaa vaikeissa kysymyksissä, mutta vie enemmän aikaa ja voi maksaa enemmän.
- **Laajennukset**: mitkä ovat mukana.

Muutoksen jälkeen Pit Crew pyytää taas lupaa siihen, mikä oli aina sallittu.

## Avaimen hankkiminen
<!-- pages: setup -->
Valitse palveluntarjoaja ja napsauta **Tee avain…**. Sivustolla teet tilin ja avaimen. Kopioi avain, liitä se Pit Crew'hun ja napsauta **Tarkista ja tallenna**. Älä koskaan anna avainta toiselle.

- **OpenRouter** on ilmainen: tili riittää. Saat noin 50 kysymystä päivässä, ja yksi tehtävä voi viedä useita. Palveluntarjoaja voi muuttaa määrää.
- **Anthropic** ja **OpenAI** veloittavat käytöstä. Niiden oman sovelluksen tilaus ei kata tätä.

Ilmainen malli on joskus ruuhkainen tai hidas; valitse silloin toinen. Jotkin toimivat vain, jos sallit OpenRouterin sivuston tietosuoja-asetuksissa, että kysymyksiäsi käytetään niiden parantamiseen.

## Mitä se näkee
<!-- pages: setup -->
Pit Crew näkee vain valitsemasi kansion tiedostot ja ne, jotka lisäät kysymykseen, ei muita tiedostojasi. Sillä itsellään ei ole internetiä, ellet kytke sitä päälle keskustelua varten. Se, mitä se lukee, lähetetään palveluntarjoajalle. Pidä siis salasanat ja muiden yksityisasiat poissa kansiosta, ja säilytä kopio tiedostoista, joita et voi menettää.

## Laajennuksen lisääminen
<!-- pages: extensions -->
Laajennus antaa Pit Crew'lle jotain uutta, mitä se osaa. Napsauta **Lisää laajennus** ja liitä se, minkä sen sivusto antaa muille avustajille: komento, verkko-osoite tai pätkä asetuksia. Täytä avain, jos se tarvitsee sellaisen, valitse, mitä se saa tehdä, ja napsauta **Tarkista ja lisää**. Pit Crew käynnistää sen kerran ja näyttää, mitä se osaa. Jos se ei onnistu, mitään ei tallenneta.

Kytkin ottaa sen käyttöön ja pois käytöstä. Napsauta laajennusta, kun haluat muuttaa sitä tai poistaa sen. Jotkin tarvitsevat ensin ohjelman: jos komento alkaa `npx`, asenna paketti `npm`.

## Laajennustiedoston lisääminen
<!-- pages: extensions -->
Jotkin laajennukset ovat tiedosto, jonka nimi päättyy `.mcpb`. Kaksoisnapsauta sitä Tiedostoissa, tai napsauta **Lisää laajennus** ja sitten **Valitse tiedosto…**. Näet, kuka sanoo tehneensä sen ja mitä se osaa; kukaan ei ole tarkistanut sitä. Täytä asetukset ja napsauta **Tarkista ja lisää**. Saman laajennuksen uudempi tiedosto korvaa vanhan ja säilyttää asetuksesi.

Sen jälkeen se on oma laajennuksensa luettelossa. Napsauta sen vieressä **Asetukset**, kun haluat myöhemmin muuttaa sen asetuksia tai poistaa sen. Itse tiedostoa et enää tarvitse.

Jos se tarvitsee Noden, Pit Crew asentaa sen yhdellä napsautuksella. Jotkin tiedostot ovat vain Macille tai Windowsille; silloin Pit Crew kertoo sen. Jos asetus kysyy piilotettua tiedostoa, kuten SSH-avainta, kirjoita sen sijainti, esimerkiksi `~/.ssh/id_ed25519`: silloin laajennus saa lukea vain sen tiedoston.

## Mitä laajennus saa tehdä
<!-- pages: extensions -->
Laajennus on jonkun muun tekemä ohjelma, joten se on eristetty. Se näkee vain valitsemasi kansiot ja käyttää verkkoa vain, kun sallit sen. Sen avaimet ovat avainnipussa. Pit Crew kysyy, ennen kuin se käyttää laajennusta; **Salli tämä aina tässä keskustelussa** koskee silloin yhtä asiaa, jonka laajennus osaa, ei kaikkia.

Laajennus, jolla on verkko-osoite, toimii jonkun muun tietokoneella, ja se, mitä Pit Crew kysyy, menee sinne. Lisää siis vain laajennus, johon luotat.

## Päätteessä
<!-- pages: terminal -->
Pit Crew toimii myös päätteessä, ja toiselta tietokoneelta SSH-yhteydellä: kirjoita `pitcrew`. Keskustelut, malli ja laajennukset ovat samat kuin ikkunassa. `pitcrew -c` jatkaa viimeisintä keskustelua, ja `pitcrew "kysymyksesi"` kysyy jotain heti. Käytettävät näppäimet näkyvät alhaalla. Itse Pi:llä liität näppäimillä **Ctrl+V** tai hiiren oikealla painikkeella; SSH:n kautta oman pääteohjelmasi näppäimillä. Näppäimellä **F6** valitset keskustelun valinnat, ja näppäimillä **Ctrl+O** lisäät tiedoston.

Kun Pit Crew pyytää lupaa, paina **1** salliaksesi, **2** salliaksesi aina tässä keskustelussa tai **3** kieltääksesi. SSH-yhteydellä avainnippu voi olla lukossa: kirjoita silloin sen salasana, yleensä se, jolla kirjaudut sisään. Laajennukset lisätään ikkunassa.

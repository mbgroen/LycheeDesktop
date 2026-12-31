# Pit Crew'n ohje

## Kysyminen
<!-- pages: chat -->
Kirjoita kysymyksesi alas ja paina Enter; Vaihto+Enter aloittaa uuden rivin. Vastaus näkyy sitä mukaa kuin se kirjoitetaan, ja **Pysäytä** keskeyttää sen. Vasemmalla ovat keskustelusi. **Uusi keskustelu** (Ctrl+N) aloittaa tyhjän; roskakori poistaa keskustelun, mutta kansiosi tiedostot säilyvät.

## Salliminen
<!-- pages: chat -->
Pit Crew voi luoda ja muuttaa tiedostoja kansiossasi ja suorittaa siellä komentoja. Se kysyy ensin ja näyttää tarkasti, mitä se haluaa tehdä.

- **Salli**: vain tämän kerran.
- **Salli tämä aina tässä keskustelussa**: se ei kysy tätä täällä enää, ennen kuin napsautat **Kysy taas**.
- **Kiellä**: sitä ei tehdä.

Jos epäröit, kiellä ja kysy Pit Crew'lta, mihin sitä tarvitaan.

## Avaimen hankkiminen
<!-- pages: setup -->
Valitse palveluntarjoaja ja napsauta **Tee avain…**. Sivustolla teet tilin ja avaimen. Kopioi avain, liitä se Pit Crew'hun ja napsauta **Tarkista ja tallenna**. Älä koskaan anna avainta toiselle.

- **OpenRouter** on ilmainen: tili riittää. Saat noin 50 kysymystä päivässä, ja yksi tehtävä voi viedä useita. Palveluntarjoaja voi muuttaa määrää.
- **Anthropic** ja **OpenAI** veloittavat käytöstä. Niiden oman sovelluksen tilaus ei kata tätä.

Ilmainen malli on joskus ruuhkainen tai hidas; valitse silloin toinen. Jotkin toimivat vain, jos sallit OpenRouterin sivuston tietosuoja-asetuksissa, että kysymyksiäsi käytetään niiden parantamiseen.

## Mitä se näkee
<!-- pages: setup -->
Pit Crew näkee vain valitsemasi kansion tiedostot, ei muita tiedostojasi, eikä sillä itsellään ole internetiä. Se, mitä se lukee, lähetetään palveluntarjoajalle. Pidä siis salasanat ja muiden yksityisasiat poissa kansiosta, ja säilytä kopio tiedostoista, joita et voi menettää.

## Laajennuksen lisääminen
<!-- pages: extensions -->
Laajennus antaa Pit Crew'lle jotain uutta, mitä se osaa. Napsauta **Lisää laajennus** ja liitä se, minkä sen sivusto antaa muille avustajille: komento, verkko-osoite tai pätkä asetuksia. Täytä avain, jos se tarvitsee sellaisen, valitse, mitä se saa tehdä, ja napsauta **Tarkista ja lisää**. Pit Crew käynnistää sen kerran ja näyttää, mitä se osaa. Jos se ei onnistu, mitään ei tallenneta.

Kytkin ottaa sen käyttöön ja pois käytöstä. Napsauta laajennusta, kun haluat muuttaa sitä tai poistaa sen. Jotkin tarvitsevat ensin ohjelman: jos komento alkaa `npx`, asenna paketti `npm`.

## Mitä laajennus saa tehdä
<!-- pages: extensions -->
Laajennus on jonkun muun tekemä ohjelma, joten se on eristetty. Se näkee vain valitsemasi kansiot ja käyttää verkkoa vain, kun sallit sen. Sen avaimet ovat avainnipussa. Pit Crew kysyy, ennen kuin se käyttää laajennusta; **Salli tämä aina tässä keskustelussa** koskee silloin yhtä asiaa, jonka laajennus osaa, ei kaikkia.

Laajennus, jolla on verkko-osoite, toimii jonkun muun tietokoneella, ja se, mitä Pit Crew kysyy, menee sinne. Lisää siis vain laajennus, johon luotat.

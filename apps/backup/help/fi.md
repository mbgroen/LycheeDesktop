# Varmuuskopion ohje

## Omat tiedostot
<!-- pages: home -->
Nämä ovat asiakirjasi, kuvasi, musiikkisi ja sovellusten asetukset (kotikansiosi). Liitä USB-tikku tai -levy, napsauta sitä kohdassa **Vaihe 1: valitse asema** ja sitten **Varmuuskopioi nyt**. Kopio menee kansioon *Lychee backup*; muu asemalla säilyy. **Valitse toinen asema…** valitsee toisen aseman.

- Poistamasi tiedostot poistuvat kopiostakin. Väliaikaiset tiedostot ja roskakori ohitetaan.
- **Palauta…** palauttaa tiedostot. Tietokoneen uudemmat tiedostot säilyvät eikä mitään poisteta.
- Valitse **Poista asema**, ennen kuin irrotat sen.
- Voit valita myös toisen, sisäisen levyn. Huomaa: jos tietokone rikkoutuu tai varastetaan, myös tämä kopio menetetään.

## Koko tietokone
<!-- pages: system -->
Kopioi kaiken toiselle levylle, jolta tietokone voi käynnistyä: järjestelmän, sovelluksesi ja kaikkien tiedostot. Käytä sitä suurempaan tai nopeampaan levyyn siirtymiseen tai varalevyn tekemiseen.

- Valitse levy. Valmistaja, koko ja nykyinen sisältö auttavat valitsemaan oikean. **Kaikki sillä oleva poistetaan**, joten salasanasi kysytään.
- Liian pientä tai järjestelmän käyttämää levyä ei voi valita.
- Voit jatkaa työtä kopioinnin aikana. Jos pysäytät sen, levyltä ei voi käynnistää.
- *Raspberry Pi*: kopio voi olla SSD:llä, USB-asemalla tai muistikortilla. Kohdassa Asetukset → Käynnistys ja nopeus valitset, mitä kokeillaan ensin.
- *PC tai kannettava*: valitse levy tietokoneen omassa käynnistysvalikossa, usein F12, F11, F8 tai Esc. Kopio ei muuta tietokoneen käynnistysjärjestystä.
- Vanha ja uusi levy voivat olla yhtä aikaa liitettyinä.

## Yksi tietokone vai kaksi
- **Tässä tietokoneessa**: kopio on täysin samanlainen, myös nimi, SSH-avaimet ja VPN-yhteydet. Se sopii levyn vaihtoon ja varalle. Älä käytä molempia yhtä aikaa.
- **Toisessa**: kopio saa uuden identiteetin verkossa ja uudet SSH-avaimet. VPN-yhteydet säilyvät mutta eivät käynnisty itsestään, koska avain toimii usein vain yhdessä tietokoneessa kerrallaan. Anna toiselle tietokoneelle toinen nimi kohdassa Asetukset → Wi-Fi ja verkko.

Palomuuri on kummassakin sama. Jos tietokone unohtaa muutokset joka käynnistyksessä (Asetukset → Käynnistys ja nopeus), poista se käytöstä ennen kopiointia.

## Mitä ei voi kopioida
Tämä tarkistetaan ennen kuin mitään poistetaan. PC:llä ei voi kopioida järjestelmää, joka

- käynnistyy vanhalla BIOSilla eikä UEFIlla;
- on salatulla levyllä tai LVM:llä tai RAIDilla jaetulla levyllä;
- jakaa levyn muiden osioiden, kuten Windowsin, kanssa tai jonka kotikansiot ovat omalla osiollaan.

Näennäismuisti (swap) on kopiossa tiedosto. Asennusohjelman USB-tikulla tai DVD:llä olevaa järjestelmää ei myöskään voi kopioida: asenna se ensin.

# Hjelp for Butikk

## Finne og installere apper
<!-- pages: picks all internet office graphics media education programming games tools -->
Butikk er stedet for ny programvare. **Anbefalt** er en kort liste med gode apper; gruppene til venstre viser resten, og *Søk etter apper…* finner en app på navn eller bruk.

![Butikk med anbefalte apper](images/recommended.png)

Klikk på en app for å lese mer, og så på **Installer**. **Åpne** starter en installert app. Installering krever internett.

Øverst under **Anbefalt** står **Ukens app**: en ny hver uke. Med knappen på et kort installerer eller åpner du en app med en gang.

## Fjerne en app
<!-- pages: installed -->
Under **Installert** står appene du har lagt til med Butikk, også de fra en fil. Åpne en, klikk på **Fjern** og så **Virkelig fjerne?** for å bekrefte. Ved hver står det hvor den kommer fra: en programvarekilde som Debian eller Raspberry Pi, eller en fil.

## Installere en pakke fra en fil
<!-- pages: file -->
Noen utviklere tilbyr appen sin som en fil som slutter på **.deb**. Dobbeltklikk på den i Filer, eller velg **Fra en fil** i Butikk og så **Velg en fil…**.

Butikk viser først hva som er i den: navnet, versjonen, hvem som har laget den, og hva annet som installeres eller fjernes. Skriv så passordet ditt og klikk på **Installer**.

- En pakke kan endre alt på Pi-en din, og verken Debian eller Lychee har kontrollert den. Installer bare pakker fra noen du stoler på.
- Velg filen for **arm64** på et nettsted. En fil for **amd64** er for en vanlig PC.
- Fjerne den: åpne den under **Installert**, eller velg filen på nytt. En pakke som ikke er i menyen, står der også, under sitt eget navn.

## Oppdateringer
<!-- pages: updates -->
Alt som kan oppdateres står her: programmene dine, systemet, Lychee Desktop og **oppstartslasteren** (programmet som starter Pi-en).

![Siden Oppdateringer](images/updates.png)

- **Oppdater alt** installerer alt.
- **Installer oppdateringer automatisk** gjør det hver dag i bakgrunnen. Oppstartslasteren oppdateres bare med *Oppdater alt*.
- Noen ganger ber Butikk deg om å **starte Pi-en på nytt** for å fullføre.
- Glemmer Pi-en endringer ved hver omstart (Innstillinger → Oppstart og hastighet), venter oppdateringene til du slår det av.

## Alle pakker
<!-- pages: packages -->
For de som vil: slå på **Avansert** nede til venstre for å søke i alle pakker, også de som ikke er apper, som biblioteker og terminalverktøy. Til daglig bruk trengs det ikke.

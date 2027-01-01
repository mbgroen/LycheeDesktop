# Hjelp til Pit Crew

## Spørre om noe
<!-- pages: chat -->
Skriv spørsmålet nederst og trykk Enter; Shift+Enter begynner en ny linje. Svaret vises mens det skrives, og **Stopp** avbryter det. Til venstre er samtalene dine. **Ny samtale** (Ctrl+N) begynner en tom; papirkurven sletter en, men filene i mappen din blir værende.

## Legge til filer og bilder
<!-- pages: chat -->
Klikk på bindersen, dra filer til samtalen eller lim inn et kopiert bilde. Du ser dem over spørsmålet ditt og fjerner dem igjen med krysset. Pit Crew får bare en kopi av de filene, ikke mappen de ligger i, og kan ikke endre dem. Det du legger til, sendes til leverandøren av modellen. Sletter du samtalen, forsvinner kopiene også.

## Tillate noe
<!-- pages: chat -->
Pit Crew kan lage og endre filer i mappen din og kjøre kommandoer der. Det spør først og viser nøyaktig hva det vil gjøre.

- **Tillat**: bare denne gangen.
- **Tillat alltid dette i denne samtalen**: det spør ikke om dette mer her, før du klikker på **Spør igjen**.
- **Avslå**: det skjer ikke.

Er du i tvil, avslå, og spør Pit Crew hva det er til.

## Valg for en samtale
<!-- pages: options -->
Med **Valg** velger du hva som gjelder for denne samtalen. En ny samtale begynner igjen med standardvalgene.

- **Modell**: modellen for denne samtalen. Ikke alle modeller kan se på bilder.
- **Internett**: **Av**: ingenting i samtalen kan bruke det. **Bare utvidelser**: standarden; Pit Crew har ikke internett selv. **På**: kommandoer kan også bruke det og kunne sende ut det Pit Crew kan lese. Se derfor nøye på hva den spør om.
- **Tenketid**: lengre hjelper ved vanskelige spørsmål, men tar mer tid og kan koste mer.
- **Utvidelser**: hvilke som er med.

Etter en endring spør Pit Crew igjen om tillatelse til det som alltid var tillatt.

## Få en nøkkel
<!-- pages: setup -->
Velg en leverandør og klikk på **Lag en nøkkel…**. På nettstedet lager du en konto og en nøkkel. Kopier nøkkelen, lim den inn i Pit Crew og klikk på **Sjekk og lagre**. Gi aldri en nøkkel til andre.

- **OpenRouter** er gratis: en konto er nok. Du får omtrent 50 spørsmål om dagen, og én oppgave kan bruke flere. Leverandøren kan endre tallet.
- **Anthropic** og **OpenAI** tar betalt for det du bruker. Et abonnement på deres egen app gjelder ikke her.

En gratis modell er noen ganger opptatt eller treg; velg da en annen. Noen virker bare når du i personverninnstillingene på nettstedet til OpenRouter tillater at spørsmålene dine brukes til å forbedre dem.

## Hva det kan se
<!-- pages: setup -->
Pit Crew ser bare filene i mappen du velger og dem du legger til et spørsmål, ikke de andre filene dine. Den har ikke internett selv, med mindre du slår det på for en samtale. Det det leser, sendes til leverandøren. Hold derfor passord og andres private ting utenfor mappen, og ta vare på en kopi av filer du ikke kan miste.

## Legge til en utvidelse
<!-- pages: extensions -->
En utvidelse gir Pit Crew noe nytt det kan gjøre. Klikk på **Legg til en utvidelse** og lim inn det nettstedet dens oppgir for andre assistenter: en kommando, en nettadresse eller et stykke innstillinger. Fyll inn nøkkelen hvis den trenger en, velg hva den får gjøre, og klikk på **Sjekk og legg til**. Pit Crew starter den én gang og viser hva den kan. Hvis det mislykkes, lagres ingenting.

Bryteren slår den av og på. Klikk på en utvidelse for å endre eller fjerne den. Noen trenger et program først: for en kommando som begynner med `npx`, installer pakken `npm`.

## Legge til en utvidelsesfil
<!-- pages: extensions -->
Noen utvidelser er en fil som slutter på `.mcpb`. Dobbeltklikk på den i Filer, eller klikk på **Legg til en utvidelse** og så på **Velg en fil…**. Du ser hvem som sier de har laget den, og hva den kan; ingen har kontrollert det. Fyll inn innstillingene og klikk på **Sjekk og legg til**. En nyere fil av samme utvidelse erstatter den gamle og beholder innstillingene dine.

Etterpå er det en egen utvidelse i listen. Klikk på **Innstillinger** ved siden av for å endre innstillingene senere eller fjerne den. Selve filen trenger du ikke lenger.

Trenger den Node, installerer Pit Crew det med ett klikk. Noen filer er bare for Mac eller Windows; da sier Pit Crew det. Ber en innstilling om en skjult fil, som en nøkkel for SSH, skriver du hvor den ligger, for eksempel `~/.ssh/id_ed25519`: da får utvidelsen bare lese den filen.

## Hva en utvidelse får gjøre
<!-- pages: extensions -->
En utvidelse er et program fra noen andre, så den er skjermet. Den ser bare mappene du velger, og bruker bare nettverket når du tillater det. Nøklene dens er i nøkkelringen. Pit Crew spør før det bruker en utvidelse; **Tillat alltid dette i denne samtalen** gjelder da for én ting utvidelsen kan, ikke for alle.

En utvidelse med en nettadresse kjører på datamaskinen til noen andre, og det Pit Crew spør om, går dit. Legg derfor bare til en utvidelse du stoler på.

## I terminalen
<!-- pages: terminal -->
Pit Crew virker også i en terminal, og fra en annen datamaskin over SSH: skriv `pitcrew`. Samtalene, modellen og utvidelsene er de samme som i vinduet. `pitcrew -c` fortsetter den siste samtalen, og `pitcrew "spørsmålet ditt"` spør om noe med en gang. Nederst står tastene du kan bruke. På selve Pi-en limer du inn med **Ctrl+V** eller et høyreklikk; over SSH med tastene i ditt eget terminalprogram. Med **F6** velger du hva som gjelder for samtalen, og med **Ctrl+O** legger du til en fil.

Når Pit Crew ber om tillatelse, trykker du **1** for å tillate, **2** for alltid å tillate det i denne samtalen eller **3** for å avslå. Over SSH kan nøkkelringen være låst: skriv da passordet til den, som regel det du logger inn med. Du legger til utvidelser i vinduet.

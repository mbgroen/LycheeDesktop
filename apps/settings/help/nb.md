# Hjelp for Innstillinger

## Finne fram
Innstillinger åpner med oversikten: denne Pi-en, det som trenger oppmerksomhet (som oppdateringer eller en disk som nesten er full), og hvordan nettverk, lyd og utseende er stilt inn nå. Klikk på en linje for å endre den.

![Oversikten i Innstillinger](images/overview.png)

- **Skriv det du leter etter** i *Søk i innstillinger*, for eksempel «wifi» eller «passord». Enter åpner første treff. Søkefeltet står over listen på alle sidene.
- Compass (**Super+Mellomrom**) finner også disse sidene: skriv ordet der og åpne siden med en gang.
- Klikk på en side for å åpne den. Alle gruppene blir stående til venstre, og den åpne viser sidene sine.
- **Oversikt**, øverst i listen, går tilbake til begynnelsen.

Med tastaturet: pilene velger side, Enter åpner den, **Alt+Venstre** går tilbake, **Ctrl+F** søker og **F1** åpner denne hjelpen. Knappen **?** åpner hjelp om siden du er på.

## Utseende
<!-- pages: appearance -->
- **Lys eller mørk**: *Automatisk* er mørk fra solnedgang til soloppgang. Stedet er byen i tidssonen din; en tidssone uten by er mørk fra 20:00 til 7:00.
- **Tema**: farger topplinjen, Dock, vinduer og apper, med passende bakgrunn.
- **Tekststørrelse** og **Bakgrunn**: temaets landskap eller ditt eget bilde fra Bilder-mappen.
- **Dock**: *Sett tilbake standardappene* angrer endringene. For å legge til eller fjerne en app, høyreklikk på den i Dock.
- **Papirkurv**: velg om den vises i Dock eller på skrivebordet. I Filer vises den alltid.

![Siden Utseende](images/appearance.png)

## Egne temaer
**Endre fargene…** (siden Utseende) lager et tema ut fra det du har nå:

1. Start med **Temafarge**: still *Farge*, *Styrke* og *Lyshet*, eller skriv en kode som `#B8304F`. De andre fargene følger med.
2. Ikke helt bra? Klikk på et annet punkt og endre den fargen også. Den følger da ikke lenger. *Dag* og *Natt* viser de to landskapene.
3. Skriv et navn og velg **Lagre som mitt tema**. Det vises ved siden av de innebygde og tas i bruk straks. For å endre det senere, velg *Endre fargene…* igjen og behold navnet.

![Endre fargene i et tema](images/theme-editor.png)

Hva fargene brukes til:

- **Temafarge**: knapper og valgte ting. Hvit tekst må være lesbar på den.
- **Mørk nyanse** og **Lys nyanse**: farget tekst og myk bakgrunn bak.
- **Himmel**, **Sol** og **Åser**: landskapet om dagen. Om natten, i mørk modus, har det egne farger, med en måne.

Krysset på bildet av ditt eget tema fjerner det.

**Dele et tema**: *Lagre temaet til en fil* lager en fil du kan gi til noen. **Legg til et tema** legger til en slik. Den har bare navn og farger, så det er trygt å prøve.

## Skjermer
<!-- pages: screens -->
Velg **oppløsning**, **størrelse på tekst og knapper** og **rotasjon** for hver skjerm. Med to skjermer drar du dem dit de står på pulten, velger **Hovedskjerm** (topplinje og Dock) eller **Speil skjermene**, for eksempel til en projektor.

En skjerm du kobler til virker straks, ved siden av de andre og med passende tekststørrelse (★). Innstillingene huskes **for disse skjermene**: hjemme, på jobb og med en projektor kan det være forskjellig. Etter en endring spør den om bildet er bra; uten svar går den tilbake etter 15 sekunder.

**Super+P**, eller skjermtasten, bytter mellom skjermene side om side, det samme overalt, bare den andre skjermen og bare Pi-ens egen. **Ordne automatisk** starter på nytt.

På en Raspberry Pi 4 gjør **4K med 60 bilder i sekundet** en 4K-skjerm på den første HDMI-kontakten jevnere.

## Wi-Fi og nettverk
<!-- pages: network -->
Under **Wi-Fi-nettverk i nærheten** velger du et nettverk: klikk på det og skriv passordet. En hengelås betyr at det trengs et passord; til et nettverk som er *kjent*, har Pi-en det allerede. **Hurtigpanelet** øverst til høyre viser de samme nettverkene. Her finner du også:

- Pi-ens **navn** og **nettverksadresse**, med en kode du kan skanne med telefonen;
- kjente Wi-Fi-nettverk: det første i listen som er i nærheten brukes; du kan glemme dem eller koble til et **skjult nettverk**;
- **Wi-Fi-land**;
- **Wi-Fi sparer strøm**: slå det av når Wi-Fi faller ut;
- **Fast adresse**, for en Pi som er tjener. Med feil adresse trenger du skjerm og tastatur for å nå den igjen.
- en **egen adresse** for en kabel rett til en annen datamaskin, og en **proxyserver** når skolen eller firmaet krever det.

## VPN
<!-- pages: vpn -->
Med VPN går Pi-en på internett via en VPN-leverandørs tjener, eller når nettverket på jobben eller hjemme. Én om gangen.

Last ned filen fra leverandøren (WireGuard, `.conf`, eller OpenVPN, `.ovpn`) og klikk på **Velg en fil…**. Kommer det med egne sertifikatfiler, legg dem i samme mappe. Etter at den er lagt til, klikk på **Koble til**; et skjold i topplinjen viser at den er på. Med WireGuard kan du også fylle inn alt **For hånd…**.

- Kommandoer i filen kjøres aldri; Innstillinger sier hvilke som utelates.
- Nøklene og passordet lagres slik at bare systemet kan lese dem. Du kan slette filen etterpå.
- Når all trafikk går gjennom VPN-et, kommer ingenting forbi mens den er tilkoblet. Faller den ut, går trafikken den vanlige veien igjen.
- Med OpenVPN velger du om all trafikk skal gjennom, eller bare trafikken til VPN-ets nettverk.
- Det du slo på i **Fjerntilgang** kan fortsatt nås via VPN-et. Brannmuren holder resten ute.

## Nettkontoer
<!-- pages: accounts -->
Logg inn én gang, så bruker **E-post** og **Kalender** kontoen. Velg slag under **Legg til en konto**:

- **Google**: du logger inn i nettleseren. Innstillinger ser aldri passordet ditt.
- **iCloud**: e-post og kalender sammen, med et appspesifikt passord. Lag det på account.apple.com under Pålogging og sikkerhet. Passordet til Apple-kontoen virker ikke.
- **Nextcloud**: kalenderne, med et app-passord fra Innstillinger → Sikkerhet i Nextcloud.
- **Annen e-post** og **Annen kalender**: enhver leverandør med IMAP eller CalDAV. E-postserverne finnes av seg selv; til det sendes bare delen etter @ til Thunderbirds liste. Ikke funnet? Bruk **Servere for hånd…**.

Passordet prøves først, og bare over en sikker forbindelse. Det ligger i nøkkelringen på denne Pi-en, ikke i en fil. For en konto med begge deler kan du velge **Bruk den i E-post** og **Bruk den i Kalender**.

Byttet passord? Klikk på **Nytt passord…**. Å fjerne en konto tar den bort fra denne Pi-en; e-post og avtaler blir hos leverandøren.

Microsoft (Outlook, Hotmail) er ikke med: Microsoft krever en innlogging som E-post ikke har. Les den e-posten i nettleseren. Kontakter og filer fra en konto brukes ikke.

## E-post: ulest e-post og innstillinger
**Ikke lest ennå** er en e-post med fete bokstaver og en farget strek foran. En e-post regnes som lest når du åpner den. Vil du spare den til senere, høyreklikk på den og velg **Marker som ulest**.

Innstillingene er i selve E-post: klikk på knappen med de tre strekene og deretter på **Innstillinger**.

- **Velg neste melding automatisk** er av her. Når det er på, åpner E-post den nyeste e-posten av seg selv, og den regnes da som lest.
- **Forhåndsvisning av samtale** viser de første ordene i hver e-post i listen.
- **Watch for new mail when closed** sier også fra om ny e-post når vinduet er lukket. E-post kjører da videre og bruker litt minne.
- **Accounts**, i samme meny, har signaturen din og hvor mye gammel e-post som hentes.

**Vises ikke bildene i en e-post?** Det er med vilje: når de lastes inn, får avsenderen vite at du leser e-posten. Klikk på **Show** hvis du stoler på avsenderen.

## Tilgang utenfra
<!-- pages: access -->
- **SSH** og **VNC**: bruk Pi-en fra en annen datamaskin, i en terminal eller med hele skrivebordet.
- **Del mapper**: åpne en mappe på en Mac eller PC. Velg først et **Passord for deling** (et annet enn innloggingen), så **Velg en mappe…** og om de andre bare kan se eller også endre.

På en Mac vises Pi-en i Finder under *Nettverk*; i Windows skriver du `\\` og Pi-ens navn i adressefeltet i Utforsker.

**Kobler ikke VNC til lenger, eller sier VNC-appen at dette er en annen Pi?** Appen kan fortsatt huske Pi-en fra før en ny installasjon eller et nytt navn. Fjern Pi-en fra listen der, og koble til navnet på siden **Nettverk**. Har du ikke endret noe, må du ikke godta advarselen.

**Kopier og lim inn over VNC** virker begge veier når VNC-appen din deler utklippstavlen sin. Kommer det ikke noe, se etter *utklippstavle* eller *clipboard* i innstillingene til appen. Noen eldre apper sender bare vesteuropeiske bokstaver videre, og ingen emojier.

![Siden Fjerntilgang](images/access.png)

## Brannmur
<!-- pages: firewall -->
På siden *Tilgang utenfra*.

**Brannmuren** hindrer andre datamaskiner i å koble til denne. Det du slår på i **Fjerntilgang** (SSH, VNC, delte mapper) kan fortsatt nås, det samme gjelder skrivere og høyttalere. En tjener du installerte selv nås ikke mens brannmuren er på. Har du en egen brannmur, blir den som den er, og bryteren virker ikke.

## Lyd
<!-- pages: sound -->
Velg hvor lyden går og hvilken mikrofon, still volum, balanse venstre–høyre og volum per app mens den spiller. **Varsellyd** spilles når et varsel kommer.

![Siden Lyd](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Legge til en enhet**: sett den i paringsmodus (se bruksanvisningen) og klikk på **Par** ved siden av. Ber den om en kode, vises spørsmålet øverst til høyre.

En enhet du allerede har lagt til kan kobles til, fra, gis nytt navn, eller **Glem denne enheten**. For å bruke den igjen må du pare den på nytt.

## Mus og tastatur
<!-- pages: input -->
Still pekerens hastighet og dobbeltklikket, velg naturlig rulling (som på telefon) og bytt om knappene hvis du er venstrehendt. For tastaturet: når og hvor fort en tast gjentas. **Tastaturoppsettet** finnes under *Språk og tid*.

Finnes det en **styreplate**, har den egen hastighet og rulling: trykk for å klikke (to fingre for høyreklikk), trykk og dra, hvordan du høyreklikker ved å trykke den ned, ignorer mens du skriver og av når en mus er koblet til. Rull med to fingre. Zooming med klypebevegelse virker i apper som støtter det, som nettleseren; å bytte vindu med tre eller fire fingre går ikke.

**Tastene for lysstyrke, lyd og media** på et tastatur virker av seg selv og viser kort hva som endres. Medietastene styrer det som spilles, som Musikk eller en video i nettleseren. Flymodustasten slår Wi-Fi og Bluetooth av og på.

**Kopier og lim inn** virker likt overalt: merk tekst og trykk **Ctrl+C** for å kopiere, **Ctrl+X** for å klippe ut og **Ctrl+V** for å lime inn, eller høyreklikk for å få en meny (med tastaturet: Meny-tasten eller Shift+F10). I terminalen er det **Ctrl+Shift+C** og **Ctrl+Shift+V**. Det du har kopiert, blir værende når du lukker programmet det kom fra, til du kopierer noe annet eller logger ut. Et passord kan ikke kopieres ut av feltet sitt, og det en passordbehandler kopierer, blir ikke tatt vare på.

## Hurtigtaster
<!-- pages: shortcuts -->
På siden *Mus og tastatur*.

Klikk på en snarvei og trykk de nye tastene. **Esc** avbryter og **Tilbaketast** slår den av. Bruk Super, Ctrl eller Alt med en annen tast. Under **Start en app** gir du en app sin egen snarvei.

Noen nyttige: **Super+Mellomrom** åpner Kompass, **Super+D** viser skrivebordet, **Super+L** låser skjermen.

## Skrivere
<!-- pages: printers -->
Skrivere på nettverket eller USB blir funnet av seg selv. Klikk på **Legg til en skriver…** og så **Legg til** ved din. Her skriver du også ut en **Testside**, setter den som standard (**Sett som standard**), ser blekket og avbryter utskrifter.

Ikke i listen? Sjekk at skriveren er på og koblet med USB eller i samme nettverk som Pi-en.

## Standardapper
<!-- pages: defaults -->
Velg hvilken app som åpner nettsider, e-post, musikk, video, bilder og tekst. Under **Én filtype** velger du en annen app for én type. RTF-filer åpnes i LibreOffice Writer når det er installert, og ellers i **Tekstredigering**.

Nedenfor velger du hva som skjer når du kobler til en disk: et varsel, åpne den i Filer, eller ingenting. Selve diskene finner du i appen **Disker**: åpne, løse ut, gi nytt navn og formatere.

## Varsler
<!-- pages: notifications -->
- **Ikke forstyrr**: ingen sprettopp-vinduer eller lyd. Meldingene venter i hurtigpanelet øverst til høyre.
- **Vis på låseskjermen**: alle som ser skjermen kan lese appen og tittelen.
- **Apper**: slå av varsler for en app. En app vises her etter sitt første varsel.
- **Tall i Dock**: et ikon viser hvor mange nye varsler appen har, til du åpner appen eller hurtigpanelet. E-post viser uleste e-poster, slik appen sist så dem. Det er ingen tall med *Ikke forstyrr*, eller for en app som er slått av her.

## Personer
<!-- pages: users -->
Legg til personer, fjern dem, endre navn og passord og sett dem i **grupper** som gir ekstra rettigheter. For å endre noe klikker en administrator først på **Lås opp for å endre** med sitt passord. En *administrator* kan endre alt; en *vanlig bruker* kan bruke Pi-en uten å endre innstillingene.

## Innlogging
<!-- pages: system -->
På siden *Personer*.

Endre **passordet** ditt og velg om Pi-en spør etter det ved oppstart. *Be om passord likevel* starter av seg selv, men på låseskjermen.

Vil noen andre bruke Pi-en en stund? Lås skjermen og velg **Bytt person** nederst til høyre. Programmene dine forblir åpne, og ingen andre kommer til dem; musikken spiller videre til noen andre har logget inn. Velg navnet ditt på innloggingsskjermen for å fortsette der du var. Før Pi-en starter på nytt eller slås av, sier den hvem som fortsatt er logget inn.

Bruker du **VNC**? Da avsluttes tilkoblingen når den andre logger inn. Koble til på nytt med brukernavnet og passordet til den som er på skjermen.

## Strøm og lås
<!-- pages: power -->
Velg hvor lenge skjermen er på, når passordet kreves og hva **Av/på-knappen** gjør. Holder du den noen sekunder, slås Pi-en alltid av. **Super+L** låser straks.

En Pi uten skjerm som brukes over VNC har ingen skjerm å slå av: skjermen blir på og låses likevel til valgt tid.

Med **Helt av etter avslutning** bruker Pi-en nesten ingen strøm når den er av. Ikke bruk det med et tilleggskort som alltid trenger strøm.

## Tilgjengelighet
<!-- pages: accessibility -->
Gjør det lettere å se, høre og skrive.

- **Syn**: høy kontrast, større tekst, større peker og et forstørrelsesglass: hold **Super** (Windows-tasten) og rull. **Mindre bevegelse** slår av animasjoner.
- **Hørsel**: skjermleseren Orca leser høyt det du når med Tab og piltastene. Den installeres første gang du slår den på.
- **Skriving**: skjermtastatur; *trege taster* lar deg trykke Shift, Ctrl eller Alt før den andre tasten; *forsinkede taster* teller en tast først når du holder den en stund. Med **Alltid med en berøringsskjerm** kommer tastaturet av seg selv.

## Om denne Pi-en
<!-- pages: about -->
Pi-ens modell, minne og versjonene av systemet og Lychee Desktop. **Åpne Market** går til oppdateringene for systemet og appene.

## Språk og tid
<!-- pages: region -->
Velg **språk** for menyer, datoer og tall, **tastaturoppsett**, **tidssone** og Wi-Fi-land. Dato og klokkeslett stilles i kalenderen under klokken.

**Klokke** er 24-timers (14:30) eller 12-timers (2:30 PM), og **Første dag i uken** er mandag, lørdag eller søndag. *Automatisk* følger språket. Begge virker straks: topplinje, kalender, lås- og innloggingsskjerm. GNOME Kalender følger også 12- eller 24-timers, men starter uken som språket.

## Oppstart og hastighet
<!-- pages: boot -->
For det som skjer under oppstart:

- start til skrivebordet eller tekst, med bilde eller tekst;
- **Behold loggene etter en omstart**, for å finne ut hvorfor Pi-en krasjet;
- **Startet fra**: disken Pi-en kjører fra nå;
- **Prøv først**: om Pi-en først prøver SD-kort, SSD eller USB-disk;
- oppdater **oppstartslasteren**;
- raskere prosessor (bare med god kjøling) og ekstra maskinvare: lydkort, infrarød mottaker eller klokkemodul.

De fleste endringer virker etter omstart.

## Ytelse
<!-- pages: performance -->
På siden *Oppstart og hastighet*.

Se hvor varm Pi-en er, gi USB-enheter mer strøm på en Pi 5 (bare med den offisielle 27 W-strømforsyningen eller en på 5 A) eller sett opp en kabinettvifte.

**Glem endringer ved omstart** setter Pi-en tilbake ved hver omstart, for eksempel i et klasserom. Alt du lagrer etterpå går tapt, også dokumenter og bilder. Filer på USB blir. Slå det av på samme side; det krever omstart.

## Avansert
<!-- pages: advanced risky -->
Det bare noen få trenger. La en innstilling være hvis du ikke vet hva den gjør.

Den første delen er harmløs: innlogging via en seriell kabel, navnene på nettverkskort, start eller installasjon over nettverket og en gammel TV. **Start fra nettverket** gjør bare noe når ingen disk har et system.

Under **Kan gjøre skade** kan en feil koste deg systemet, så hver innstilling sier hva som kan gå galt, og spør en gang til. Ta en sikkerhetskopi først.

- **Tilbakestill oppstartslasteren** hjelper når Pi-en starter dårlig etter en endring i oppstartsprogrammet.
- **Testversjoner (beta)** gir oppdateringer som ikke er ferdige. Du kan ikke bare gå tilbake til de gamle versjonene.
- **Administrator uten passord** lar alle programmer endre hele Pi-en. Å slå det på krever passordet ditt, å slå det av gjør ikke det.

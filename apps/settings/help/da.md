# Hjælp til Indstillinger

## Find rundt
Indstillinger åbner med oversigten: denne Pi, det der kræver opmærksomhed (fx opdateringer eller en disk, der næsten er fuld), og hvordan netværk, lyd og udseende er indstillet nu. Klik på en linje for at ændre den.

![Oversigten i Indstillinger](images/overview.png)

- **Skriv det, du leder efter**, i *Søg i indstillinger*, fx “wifi” eller “adgangskode”. Enter åbner det første resultat. Søgefeltet står over listen på alle sider.
- Compass (**Super+Mellemrum**) finder også disse sider: skriv ordet der, og åbn siden med det samme.
- Klik på en side for at åbne den. Alle grupper bliver til venstre, og den åbne viser sine sider.
- **Oversigt**, øverst på listen, går tilbage til begyndelsen.

Med tastaturet: pilene vælger side, Enter åbner, **Alt+Venstre** går tilbage, **Ctrl+F** søger, og **F1** åbner hjælpen. Knappen **?** åbner hjælp om den side, du er på.

## Udseende
<!-- pages: appearance -->
- **Lys eller mørk**: *Automatisk* er mørk fra solnedgang til solopgang. Stedet er byen i din tidszone; en tidszone uden by er mørk 20:00–7:00.
- **Tema**: farver toplinjen, Dock, vinduer og programmer med en passende baggrund.
- **Tekststørrelse** og **Baggrund**: temaets landskab eller et eget billede fra mappen Billeder.
- **Dock**: *Sæt standardprogrammerne tilbage* fortryder ændringerne. Højreklik på et program i Dock for at tilføje eller fjerne det.
- **Papirkurv**: vælg, om den vises i Dock eller på skrivebordet. I Filer vises den altid.

![Siden Udseende](images/appearance.png)

## Egne temaer
**Skift farverne…** (siden Udseende) laver et tema ud fra det nuværende:

1. Start med **Temafarve**: indstil *Farve*, *Styrke* og *Lyshed*, eller skriv en kode som `#B8304F`. De andre farver følger med.
2. Ikke helt rigtigt? Klik på et andet punkt, og skift også den farve. Den følger så ikke længere. *Dag* og *Nat* viser de to landskaber.
3. Skriv et navn, og vælg **Gem som mit tema**. Det vises ved siden af de indbyggede og bruges straks. Vil du ændre det senere, så vælg *Skift farverne…* igen, og behold navnet.

![Skift farverne i et tema](images/theme-editor.png)

Hvad farverne bruges til:

- **Temafarve**: knapper og valgte ting. Hvid tekst skal kunne læses på den.
- **Mørk nuance** og **Lys nuance**: farvet tekst og blød baggrund.
- **Himmel**, **Sol** og **Bakker**: landskabet om dagen. Om natten, i mørk tilstand, har det egne farver med en måne.

Krydset på billedet af dit tema fjerner det.

**Del et tema**: *Gem temaet i en fil* laver en fil, du kan give væk. **Tilføj et tema** tilføjer sådan en. Den har kun navn og farver, så det er ufarligt at prøve.

## Skærme
<!-- pages: screens -->
Vælg **opløsning**, **størrelse på tekst og knapper** og **rotation** for hver skærm. Med to skærme trækker du dem derhen, hvor de står, vælger **Hovedskærm** (toplinje og Dock) eller **Spejl skærmene**, fx til en projektor.

En tilsluttet skærm virker straks, ved siden af de andre og med passende tekststørrelse (★). Indstillingerne huskes **for de skærme**: hjemme, på arbejde og med projektor kan det være forskelligt. Efter en ændring spørger den, om billedet er godt; uden svar går den tilbage efter 15 sekunder.

**Super+P**, eller skærmtasten, skifter mellem skærme side om side, det samme overalt, kun den anden og kun Pi'ens egen. **Arranger automatisk** begynder forfra.

På en Raspberry Pi 4 gør **4K med 60 billeder i sekundet** en 4K-skærm på det første HDMI-stik mere flydende.

## Wi-Fi og netværk
<!-- pages: network -->
Under **Wifi-netværk i nærheden** vælger du et netværk: klik på det, og skriv adgangskoden. En hængelås betyder, at der kræves en adgangskode; til et netværk, der er *kendt*, har Pi'en den allerede. **Hurtigpanelet** øverst til højre viser de samme netværk. Her finder du også:

- Pi'ens **navn** og **netværksadresse** med en kode, du kan scanne med telefonen;
- kendte wifi-netværk: det første på listen i nærheden bruges; du kan glemme dem eller forbinde til et **skjult netværk**;
- **Wifi-land**;
- **Wi-Fi sparer strøm**: slå det fra, når Wi-Fi falder ud;
- **Fast adresse** til en Pi, der er server. Med forkert adresse kræves skærm og tastatur for at nå den.
- en **egen adresse** til et kabel direkte til en anden computer, og en **proxyserver**, når din skole eller dit firma kræver det.

## VPN
<!-- pages: vpn -->
Med et VPN går Pi'en på nettet via en udbyders server eller når arbejdets eller hjemmets netværk. Ét ad gangen.

Hent udbyderens fil (WireGuard, `.conf`, eller OpenVPN, `.ovpn`), og klik på **Vælg en fil…**. Kommer der separate certifikatfiler med, så læg dem i samme mappe. Når det er tilføjet, klik på **Forbind**; et skjold i toplinjen viser, at det er slået til. Med WireGuard kan du også udfylde alt **Manuelt…**.

- Kommandoer i filen køres aldrig; Indstillinger siger, hvilke der udelades.
- Nøgler og adgangskode gemmes, så kun systemet kan læse dem. Du kan derefter slette filen.
- Når al trafik går gennem VPN'et, kommer intet udenom, mens det er forbundet. Afbrydes det, går trafikken den normale vej igen.
- Med OpenVPN vælger du, om al trafik skal gennem, eller kun trafikken til VPN'ets netværk.
- Det, du har slået til i **Fjernadgang**, kan nås via VPN'et. Firewallen holder resten ude.

## Onlinekonti
<!-- pages: accounts -->
Log ind én gang, så bruger **Mail** og **Kalender** kontoen. Vælg slags under **Tilføj en konto**:

- **Google**: du logger ind i din browser. Indstillinger ser aldrig din adgangskode.
- **iCloud**: mail og kalender sammen, med en appspecifik adgangskode. Lav den på account.apple.com under Login og sikkerhed. Adgangskoden til din Apple-konto virker ikke.
- **Nextcloud**: kalenderne, med en app-adgangskode fra Indstillinger → Sikkerhed i din Nextcloud.
- **Anden mail** og **Anden kalender**: enhver udbyder med IMAP eller CalDAV. Mailserverne findes af sig selv; til det sendes kun delen efter @ til Thunderbirds liste. Ikke fundet? Brug **Servere i hånden…**.

Adgangskoden prøves først, og kun over en sikker forbindelse. Den ligger i nøgleringen på denne Pi, ikke i en fil. For en konto med begge dele kan du vælge **Brug den i Mail** og **Brug den i Kalender**.

Skiftet adgangskode? Klik på **Ny adgangskode…**. At fjerne en konto tager den af denne Pi; mail og aftaler bliver hos udbyderen.

Microsoft (Outlook, Hotmail) er ikke med: Microsoft kræver et login, som Mail ikke har. Læs den mail i browseren. En kontos kontakter og filer bruges ikke.

## Mail: ulæst mail og indstillinger
**Ikke læst endnu** er en mail med fede bogstaver og en farvet streg foran. En mail tæller som læst, når du åbner den. Vil du gemme den til senere, så højreklik på den og vælg **Markér som ulæst**.

Indstillingerne er i selve Mail: klik på knappen med de tre streger og derefter på **Indstillinger**.

- **Vælg automatisk næste besked** er slået fra her. Er det slået til, åbner Mail selv den nyeste mail, og den tæller så som læst.
- **Vis samtaleforudvisning** viser de første ord af hver mail på listen.
- **Tjek for ny mail når lukket** fortæller også om ny mail, når vinduet er lukket. Mail kører så videre og bruger lidt hukommelse.
- **Konti**, i samme menu, har din signatur og hvor meget gammel mail der hentes.

**Vises billederne i en mail ikke?** Det er med vilje: når de hentes, kan afsenderen se, at du læser mailen. Klik på **Vis**, hvis du stoler på afsenderen.

## Adgang udefra
<!-- pages: access -->
- **SSH** og **VNC**: brug Pi'en fra en anden computer, i en terminal eller med hele skrivebordet.
- **Del mapper**: åbn en mappe på en Mac eller PC. Vælg først en **Adgangskode til deling** (en anden end login), så **Vælg en mappe…** og om andre kun må se eller også ændre.

På en Mac vises Pi'en i Finder under *Netværk*; i Windows skriver du `\\` og Pi'ens navn i Stifinders adresselinje.

**Forbinder VNC ikke længere, eller siger din VNC-app, at det er en anden Pi?** Appen husker måske stadig Pi'en fra før en ny installation eller et nyt navn. Fjern Pi'en fra listen dér, og opret forbindelse til navnet på siden **Netværk**. Har du ikke ændret noget, så accepter ikke advarslen.

**Kopiér og sæt ind via VNC** virker begge veje, hvis din VNC-app deler sin udklipsholder. Kommer der ikke noget, så se efter *udklipsholder* eller *clipboard* i appens indstillinger. Nogle ældre apps sender kun vesteuropæiske bogstaver videre og ingen emojier.

![Siden Fjernadgang](images/access.png)

## Firewall
<!-- pages: firewall -->
På siden *Adgang udefra*.

**Firewallen** forhindrer andre computere i at forbinde. Det, du slår til i **Fjernadgang** (SSH, VNC, delte mapper), kan stadig nås, ligesom printere og højttalere. En server, du selv har installeret, nås ikke, mens firewallen er slået til. Har du din egen firewall, bliver den, som den er, og kontakten virker ikke.

## Lyd
<!-- pages: sound -->
Vælg, hvor lyden går, og hvilken mikrofon, indstil lydstyrke, balance venstre–højre og lydstyrke pr. program, mens det spiller. **Advarselslyd** afspilles, når en meddelelse kommer.

![Siden Lyd](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Tilføj en enhed**: sæt den i parringstilstand (se vejledningen), og klik på **Par** ved siden af. Beder den om en kode, vises spørgsmålet øverst til højre.

En tilføjet enhed kan forbindes, afbrydes, omdøbes eller **Glem enheden**. For at bruge den igen skal du parre på ny.

## Mus og tastatur
<!-- pages: input -->
Indstil markørens og dobbeltklikkets hastighed, vælg naturlig rulning (som på telefonen), og byt knapper, hvis du er venstrehåndet. For tastaturet: hvornår og hvor hurtigt en tast gentages. **Tastaturlayout** findes under *Sprog og tid*.

Har Pi'en et **pegefelt**, har det egen hastighed og rulning: tryk for at klikke (to fingre for højreklik), tryk og træk, hvordan du højreklikker ved at trykke det ned, ignorer under indtastning og fra når en mus er tilsluttet. Rul med to fingre. Knibezoom virker i programmer, der understøtter det, som browseren; at skifte vindue med tre eller fire fingre kan man ikke.

**Tasterne til lysstyrke, lyd og medier** på et tastatur virker af sig selv og viser kort, hvad der ændres. Medietasterne styrer det, der spiller, som Musik eller en video i browseren. Flytilstandstasten slår wifi og Bluetooth fra og til.

**Kopiér og sæt ind** virker ens overalt: markér tekst, og tryk på **Ctrl+C** for at kopiere, **Ctrl+X** for at klippe og **Ctrl+V** for at sætte ind, eller højreklik for at få en menu (med tastaturet: Menu-tasten eller Shift+F10). I terminalen er det **Ctrl+Shift+C** og **Ctrl+Shift+V**. Det, du har kopieret, bliver, når du lukker det program, det kom fra, indtil du kopierer noget andet eller logger ud. En adgangskode kan ikke kopieres ud af sit felt, og det, en adgangskodeadministrator kopierer, bliver ikke gemt.

## Tastaturgenveje
<!-- pages: shortcuts -->
På siden *Mus og tastatur*.

Klik på en genvej, og tryk de nye taster. **Esc** annullerer, og **Tilbagetasten** slår den fra. Brug Super, Ctrl eller Alt med en anden tast. Under **Start et program** giver du et program sin egen genvej.

Nogle nyttige: **Super+Mellemrum** åbner Kompas, **Super+D** viser skrivebordet, **Super+L** låser skærmen.

## Printere
<!-- pages: printers -->
Printere på netværket eller USB findes af sig selv. Klik på **Tilføj en printer…**, og så på **Tilføj** ved din. Her udskriver du også en **Testside**, vælger **Gør til standard**, ser blækket og annullerer udskrifter.

Ikke på listen? Tjek at printeren er tændt og forbundet med USB eller på samme netværk som Pi'en.

## Standardprogrammer
<!-- pages: defaults -->
Vælg, hvilket program der åbner websider, mail, musik, video, billeder og tekst. Under **Én filtype** vælger du et andet program til en bestemt type. RTF-filer åbnes i LibreOffice Writer, når det er installeret, og ellers i **Teksteditor**.

Nedenunder vælger du, hvad der sker, når du tilslutter et drev: en meddelelse, åbn det i Filer eller ingenting. Selve drevene finder du i appen **Drev**: åbne, skubbe ud, omdøbe og formatere.

## Meddelelser
<!-- pages: notifications -->
- **Forstyr ikke**: ingen pop op-vinduer eller lyd. Beskeder venter i hurtigpanelet øverst til højre.
- **Vis på låseskærmen**: alle, der ser skærmen, kan læse program og titel.
- **Programmer**: slå meddelelser fra for et program. Et program vises her efter sin første meddelelse.
- **Tal i Dock**: et ikon viser, hvor mange nye meddelelser programmet har, indtil du åbner programmet eller hurtigpanelet. Mail viser sine ulæste mails, som Mail sidst så dem. Der er ingen tal med *Forstyr ikke* eller for et program, der er slået fra her.

## Personer
<!-- pages: users -->
Tilføj og fjern personer, skift navne og adgangskoder, og læg dem i **grupper**, der giver ekstra rettigheder. For at ændre noget klikker en administrator først på **Lås op for at ændre** med sin adgangskode. En *administrator* kan ændre alt; en *almindelig bruger* kan bruge Pi'en uden at ændre indstillingerne.

## Login
<!-- pages: system -->
På siden *Personer*.

Skift din **adgangskode**, og vælg, om Pi'en beder om den ved start. *Bed alligevel om adgangskode* starter selv, men på låseskærmen.

Vil en anden bruge Pi'en et øjeblik? Lås skærmen, og vælg **Skift person** nederst til højre. Dine programmer forbliver åbne, og ingen andre kan komme til dem; musikken spiller videre, indtil en anden er logget på. Vælg dit navn på loginskærmen for at fortsætte, hvor du var. Før Pi'en genstarter eller slukker, siger den, hvem der stadig er logget på.

Bruger du **VNC**? Så slutter forbindelsen, når den anden logger på. Opret forbindelse igen med brugernavnet og adgangskoden for den, der er på skærmen.

## Strøm og låsning
<!-- pages: power -->
Vælg, hvor længe skærmen er tændt, hvornår adgangskoden kræves, og hvad **Tænd/sluk-knappen** gør. Holder du den nede i nogle sekunder, slukker Pi'en altid. **Super+L** låser straks.

En Pi uden skærm, der bruges over VNC, har ingen skærm at slukke: skærmen bliver tændt og låses alligevel til det valgte tidspunkt.

Med **Helt slukket efter nedlukning** bruger Pi'en næsten ingen strøm, når den er slukket. Brug det ikke med et tilføjelseskort, der altid skal have strøm.

## Tilgængelighed
<!-- pages: accessibility -->
Gør det lettere at se, høre og skrive.

- **Syn**: høj kontrast, større tekst, større markør og forstørrelsesglas: hold **Super** (Windows-tasten) nede, og rul. **Mindre bevægelse** slår animationer fra.
- **Hørelse**: skærmlæseren Orca læser højt det, du når med Tab og piletasterne. Den installeres, første gang du slår den til.
- **Indtastning**: skærmtastatur; *klistrede taster* lader dig trykke Skift, Ctrl eller Alt før den anden tast; *langsomme taster* tæller først en tast, når du holder den lidt. Med **Altid med en berøringsskærm** kommer tastaturet af sig selv.

## Om denne Pi
<!-- pages: about -->
Pi'ens model, hukommelse og versionerne af systemet og Lychee Desktop. **Åbn Market** fører til opdateringerne for systemet og appene.

## Sprog og tid
<!-- pages: region -->
Vælg **sprog** til menuer, datoer og tal, **tastaturlayout**, **tidszone** og wifi-land. Dato og klokkeslæt indstilles i kalenderen under uret.

**Uret** er 24-timers (14:30) eller 12-timers (2:30 PM), og **Ugens første dag** er mandag, lørdag eller søndag. *Automatisk* følger sproget. Begge gælder straks: toplinje, kalender, lås- og loginskærm. GNOME Kalender følger også 12- eller 24-timers, men begynder ugen som sproget.

## Start og hastighed
<!-- pages: boot -->
Til det, der sker under start:

- start til skrivebordet eller tekst, med billede eller tekst;
- **Behold loggene efter en genstart**, for at finde ud af, hvorfor Pi'en gik ned;
- **Startet fra**: det drev, som Pi'en kører fra nu;
- **Prøv først**: om Pi'en først prøver SD-kort, SSD eller USB-drev;
- opdater **bootloaderen**;
- hurtigere processor (kun med god køling) og ekstra hardware: lydkort, infrarød modtager eller urmodul.

De fleste ændringer virker efter genstart.

## Ydeevne
<!-- pages: performance -->
På siden *Start og hastighed*.

Se, hvor varm Pi'en er, giv USB-enheder mere strøm på en Pi 5 (kun med den officielle 27 W-forsyning eller en på 5 A), eller indstil en kabinetblæser.

**Glem ændringer ved genstart** sætter Pi'en tilbage ved hver genstart, fx i et klasseværelse. Alt, du gemmer bagefter, går tabt, også dokumenter og billeder. Filer på USB bliver. Slå det fra på samme side; det kræver genstart.

## Avanceret
<!-- pages: advanced risky -->
Det, som kun få har brug for. Lad en indstilling være, hvis du ikke ved, hvad den gør.

Den første del er harmløs: log ind via et serielt kabel, navnene på netkort, start eller installation over netværket og et gammelt fjernsyn. **Start fra netværket** gør kun noget, når intet drev har et system.

Under **Kan gøre skade** kan en fejl koste dig systemet, så hver indstilling siger, hvad der kan gå galt, og spørger en gang til. Lav først en sikkerhedskopi.

- **Nulstil bootloaderen** hjælper, når Pi'en starter dårligt efter en ændring i startprogrammet.
- **Testversioner (beta)** giver opdateringer, der ikke er færdige. Du kan ikke bare gå tilbage til de gamle versioner.
- **Administrator uden adgangskode** lader alle programmer ændre hele Pi'en. Det kræver din adgangskode at slå det til, men ikke at slå det fra.

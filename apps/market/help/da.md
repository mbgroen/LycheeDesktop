# Hjælp til Butik

## Find og installer programmer
<!-- pages: picks all internet office graphics media education programming games tools -->
Butik er stedet for ny software. **Anbefalet** er en kort liste med gode programmer; grupperne til venstre viser resten, og *Søg efter programmer…* finder et program på navn eller formål.

![Butik med anbefalede programmer](images/recommended.png)

Klik på et program for at læse mere, og så på **Installer**. **Åbn** starter et installeret program. Installation kræver internet.

Øverst i **Anbefalede** står **Ugens app**: en ny hver uge. Med knappen på et kort installerer eller åbner du en app med det samme.

Du kan vælge den næste app med det samme: Butik gør det hele, én ting ad gangen. En app, der ikke er nået til endnu, viser **Venter**; klik på det for at tage den ud igen. Linjen nederst siger, hvad der er i gang, og hvor mange der venter; et klik åbner listen øverst under **Installeret**. Du kan lukke Butik: det fortsætter, og du får en meddelelse, når alt er færdigt. Lykkes én ikke, fortsætter resten, og grunden står ved den app. Fjernelse og opdateringer kommer også i køen; en pakke fra en fil beder om din adgangskode og kan begynde, når køen er færdig.

## Fjern et program
<!-- pages: installed lychee -->
Under **Installeret** står de programmer, du har tilføjet med Butik, også dem fra en fil. Åbn et, klik på **Fjern** og så på **Virkelig fjerne?** for at bekræfte. Ved hvert står der, hvor det kommer fra: en softwarekilde som Debian eller Raspberry Pi, eller en fil.

Under **Fra Lychee** står de af Lychee Desktops egne programmer, du kan undvære: Fotos, Musik, Camera Studio, Pi Lab og Pit Crew. Har du fjernet et, eller slået det fra under opsætningen, installerer du det igen her. Det kræver en internetforbindelse. Dine egne filer bliver.

## Installer en pakke fra en fil
<!-- pages: file -->
Nogle udviklere tilbyder deres program som en fil, der ender på **.deb**. Dobbeltklik på den i Filer, eller vælg **Fra en fil** i Butik og derefter **Vælg en fil…**.

Butik viser først, hvad der er i den: navnet, versionen, hvem der har lavet den, og hvad der ellers installeres eller fjernes. Skriv derefter din adgangskode, og klik på **Installer**.

- En pakke kan ændre alt på din Pi, og hverken Debian eller Lychee har kontrolleret den. Installer kun pakker fra nogen, du stoler på.
- Vælg filen til **arm64** på et websted. En fil til **amd64** er til en almindelig pc.
- Fjern den: åbn den under **Installeret**, eller vælg filen igen. En pakke, der ikke er i menuen, står der også, under sit eget navn.

## Programmer fra Flathub
**Flathub** er en stor samling programmer, mange direkte fra producenterne og nyere end dem fra Debian. Slå **Vis programmer fra Flathub** til for at se dem blandt de andre, med *Flathub* og deres størrelse på kortet. Så længe du ikke gør det og ikke installerer et derfra, hentes der intet.

- Kontakten er under **Softwarekilder**, som vises, når **Avanceret** er slået til.
- Når både Debian og Flathub har en app, står den der kun én gang. Åbn den, og vælg under **Hvilken version**. Den fra Debian er valgt på forhånd og er ofte mindre; den fra Flathub er ofte nyere. De to deler ikke indstillinger.
- Det første program har også dele med, som programmer fra Flathub deler, ofte 1 GB. Butik siger på forhånd, hvor meget det er, og om der er plads.
- Åbn et program for at se, om Flathub har kontrolleret, hvem der har lavet det, og hvad det må bruge, såsom dine filer eller internettet.
- Programmerne er kun til dig, ikke til andre personer på denne Pi, og kræver ingen adgangskode.
- Når du fjerner et, bliver indstillingerne, medmindre du vælger andet. Delte dele, som intet andet program har brug for, kan også fjernes.

## 3D-print med OrcaSlicer
**OrcaSlicer** laver en 3D-model om til en fil, som din printer forstår. Det kommer fra Flathub, så du finder det først, når **Vis programmer fra Flathub** er slået til; så er det også blandt de anbefalede programmer. Knappernes navne står her på engelsk.

1. Første gang spørger det om SSL-certifikater: vælg **Yes**. Vælg derefter din region, din printer (for eksempel *Bambu Lab*) og dit filament. Du har ikke brug for *Bambu Network plug-in*.
2. Dobbeltklik i Filer på en STL-, 3MF- eller STEP-fil, og klik på **Slice plate**.
3. Klik på pilen ved siden af **Print plate**, vælg **Export plate sliced file**, og klik på knappen. Gem filen på et USB-stik. Sæt det i printeren, og vælg filen på dens skærm.

- En printer fra Bambu Lab læser et stik med FAT32 eller exFAT. Med programmet Drev kan du formatere et stik sådan.
- Man kan ikke sende direkte fra en Pi til en printer fra Bambu Lab: Bambu Lab kræver Bambu Connect til det, og det findes endnu ikke til Linux (januar 2027). Brug stikket, eller åbn filen på en computer med Bambu Studio.

## Opdateringer
<!-- pages: updates -->
Alt, der kan opdateres, står her: dine programmer, systemet, Lychee Desktop og **bootloaderen** (programmet, der starter Pi'en).

![Siden Opdateringer](images/updates.png)

- **Opdater alt** installerer alt.
- **Installer opdateringer automatisk** gør det hver dag i baggrunden. Bootloaderen opdateres kun med *Opdater alt*.
- Somme tider beder Butik dig **genstarte Pi'en** for at afslutte.
- Glemmer Pi'en ændringer ved hver genstart (Indstillinger → Start og hastighed), venter opdateringerne, til du slår det fra.

## Alle pakker
<!-- pages: packages -->
Til dem, der vil: slå **Avanceret** til nederst til venstre for at søge i alle pakker, også dem der ikke er programmer, som biblioteker og terminalværktøjer. Det behøves ikke til daglig.

## Softwarekilder
<!-- pages: sources -->
Også under **Avanceret**: **Softwarekilder** viser, hvor software og opdateringer kommer fra. Ved dem, Lychee har brug for, står der **Påkrævet**; de andre kan du slå fra.

**Valgmuligheder**, ved Debian og Raspberry Pi, slår dele af de kilder til eller fra: ekstra software, opdateringer ind imellem, testopdateringer og kildekode. Ved hver står der, hvad den er til. Med **Kildekode** slået til henter `apt source navn` i Terminal kildekoden til en pakke. Det, enhver Pi har brug for, er altid slået til.

Nogle producenter har deres egen kilde, så deres program også får opdateringer:

1. Find på producentens websted, hvordan det installeres på **Debian**, og kopiér linjerne til terminalen.
2. Vælg **Tilføj en kilde…**, indsæt dem, og klik på **Kontrollér**. Butik læser dem kun og kører intet.
3. Butik viser, hvis kilde det er, og hvor mange pakker den har. Skriv din adgangskode, og klik på **Tilføj**. Installér derefter programmet ved navn.

- Den, der driver en kilde, kan ændre alt på din Pi, også ved hver senere opdatering. Tilføj kun kilder fra producenter, du stoler på.
- **Fjern** tager en kilde væk, som du har tilføjet her. Det, du har installeret fra den, bliver, men får ikke flere opdateringer.

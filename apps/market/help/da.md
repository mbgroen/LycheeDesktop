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

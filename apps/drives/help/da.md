# Hjælp til Drev

## Hvad du ser
<!-- pages: drives -->
Til venstre står Pi'ens drev. **Tilsluttede drev** er de USB-drev, stik og hukommelseskort, du kan tage ud eller formatere. **I denne Pi** står de drev, der er indbygget eller bruges af systemet. Et indbygget drev, som systemet ikke bruger, kan også åbnes, omdøbes og formateres; du kan blive bedt om adgangskoden, og det kan ikke skubbes ud. Et drev, systemet bruger, kan du kun se på.

Til højre, øverst, ser du den ledige plads med knapperne **Åbn**, **Omdøb…**, **Skub ud**, **Kontrollér** og **Formater…**. Har et drev mere end én del, har hver del sin egen linje. **Detaljer** viser det tekniske: model, enhed, filsystem, mappe og hvordan disken er delt.

- **Åbn** viser filerne.
- **Skub ud** skriver de sidste filer, så du trygt kan tage drevet ud. Gør altid det først.
- **Tilslut igen** henter et drev tilbage, som du har skubbet ud, og som stadig sidder i Pi'en.
- Et krypteret drev åbnes med adgangskoden: Vælg **Åbn…**.

## Ændre navnet
**Omdøb…** giver et drev et andet navn. Filerne bliver liggende. Drevet lukkes et øjeblik, så luk først filer, der er åbne på det.

Et navn kan have 11 tegn med FAT32 og exFAT, og 16 med ext4; med FAT32 står det altid med store bogstaver.

## Kontrollere og reparere
**Kontrollér** leder efter fejl på et drev, for eksempel når filer ikke længere kan åbnes, eller når drevet er taget ud uden at blive skubbet ud. Intet på drevet ændres. Det lukkes et øjeblik, så luk først filer, der er åbne på det. Et stort drev kan tage mange minutter.

Er der fejl, kan du vælge **Reparer…**. Det ændrer drevet, og beskadigede filer kan gå tabt: Kopiér først dine filer til et andet drev, hvis du stadig kan åbne dem.

- **exFAT**, **FAT32** og **ext4** kan kontrolleres og repareres.
- **NTFS** hører til Windows: Kun Windows kan kontrollere det ordentligt.

## Formatere
**Formater…** gør et drev tomt og klar til brug. **Det sletter alt på hele drevet** og kan ikke fortrydes, så se først på mærket, størrelsen og navnene.

- **exFAT** virker på Windows, Mac og Linux: det bedste valg til de fleste drev.
- **FAT32** virker også på gamle enheder, men ikke med filer over 4 GB.
- **ext4** er kun til Linux: bedst til et drev, der bliver siddende i denne Pi.

## Et drev med adgangskode
Slå **Kryptér med en adgangskode** til, når du formaterer. Det, du gemmer på drevet, kan så ikke læses uden adgangskoden, heller ikke hvis du mister det. **Glemmer du adgangskoden, er dine filer tabt**: Ingen kan genskabe den.

Når du tilslutter drevet, vælger du **Åbn…** og skriver adgangskoden. **Lås** lukker det igen, ligesom når du skubber det ud.

- Sådan et drev bruger ext4 og åbnes kun på Linux, som denne Pi, ikke på Windows eller en Mac.
- Det kræver op til 1 GB hukommelse at åbne det. På en Pi med lidt hukommelse lykkes det måske ikke med et drev, der er lavet på en større Pi.

## Skrive et image på et kort
**Skriv et image…** lægger et image på et kort eller en USB-nøgle, for eksempel et system til en Raspberry Pi, som du har hentet. **Det sletter alt på hele drevet**. Drev ser først, om filen er i orden og passer, og spørger først derefter. Du skriver din adgangskode, og efter skrivningen læses og sammenlignes alt igen.

Stopper du halvvejs, kan drevet ikke bruges, før du skriver et image igen eller formaterer det.

- Det virker med .img og .iso, også pakket som .xz, .zst, .gz, .bz2 eller .zip.
- Vil du på forhånd indstille navn, adgangskode eller wi-fi? Det kan Raspberry Pi Imager.

## Dele et drev i partitioner
En partition er en del af et drev, der virker som et selvstændigt drev. Vælg et drev: figuren viser alle dets partitioner og den tomme plads, fra begyndelsen til slutningen. Klik på en blok; under den står, hvad du kan gøre med den. Det, der gælder for hele drevet, står under **Hele drevet**.

- **Ny partition…** opretter en i tom plads. De andre forbliver, som de er.
- **Fjern…** sletter én partition med alt på den, efter et spørgsmål.
- **Skift størrelse…** gør en ext4-partition større eller mindre; dine filer bliver. Større kan den kun blive, når der er tom plads lige bagved. Kopiér først vigtige filer til et andet drev.

Pi'en kan ikke ændre størrelsen på exFAT, FAT32, NTFS og krypterede partitioner. Kopiér så filerne, fjern partitionen, og opret en ny.

## Et drevs tilstand
Mange diske holder øje med sig selv (SMART). Når en disk melder noget, ser du det under **Detaljer** ved **Tilstand**. Melder den, at den snart kan svigte, står det øverst: kopiér straks dine filer til en anden disk, for eksempel med appen Sikkerhedskopi. USB-stik, hukommelseskort og nogle USB-kabinetter melder intet; så er linjen der ikke.

## Når du tilslutter et drev
En meddelelse, åbn mappen med det samme eller ingenting: Det vælger du i Indstillinger på siden **Standardprogrammer**. Knappen **Når du tilslutter et drev…** nederst til venstre fører dig dertil.

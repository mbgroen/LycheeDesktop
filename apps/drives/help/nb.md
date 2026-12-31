# Hjelp til Disker

## Hva du ser
<!-- pages: drives -->
Til venstre står diskene i denne Pi-en. **Tilkoblede disker** er USB-disker, pinner og minnekort som du kan ta ut eller formatere. **I denne Pi-en** står diskene som er innebygd eller brukes av systemet. En innebygd disk som systemet ikke bruker, kan også åpnes, få nytt navn og formateres; du kan bli bedt om passordet, og den kan ikke løses ut. En disk systemet bruker, kan du bare se på.

Til høyre, øverst, ser du ledig plass, med knappene **Åpne**, **Gi nytt navn…**, **Løs ut**, **Kontroller** og **Formater…**. Har disken mer enn én del, får hver del sin egen linje. **Detaljer** viser det tekniske: modell, enhet, filsystem, mappe og hvordan disken er delt.

- **Åpne** viser filene.
- **Løs ut** skriver de siste filene, så du trygt kan ta ut disken. Gjør alltid dette først.
- **Koble til igjen** henter tilbake en disk som du har løst ut, og som fortsatt sitter i Pi-en.
- En kryptert disk åpnes med passordet: Velg **Åpne…**.

## Endre navnet
**Gi nytt navn…** gir en disk et annet navn. Filene blir værende. Disken lukkes et øyeblikk, så lukk først filer som er åpne på den.

Et navn kan ha 11 tegn med FAT32 og exFAT, og 16 med ext4; med FAT32 er det alltid med store bokstaver.

## Kontrollere og reparere
**Kontroller** leter etter feil på en disk, for eksempel når filer ikke lenger kan åpnes, eller når disken er tatt ut uten å løses ut. Ingenting på disken endres. Den lukkes et øyeblikk, så lukk først filer som er åpne på den. En stor disk kan ta mange minutter.

Er det feil, kan du velge **Reparer…**. Det endrer disken, og skadede filer kan gå tapt: Kopier først filene dine til en annen disk, hvis du fortsatt kan åpne dem.

- **exFAT**, **FAT32** og **ext4** kan kontrolleres og repareres.
- **NTFS** hører til Windows: Bare Windows kan kontrollere det ordentlig.

## Formatere
**Formater…** gjør en disk tom og klar til bruk. **Dette sletter alt på hele disken** og kan ikke angres, så se først på merket, størrelsen og navnene.

- **exFAT** virker på Windows, Mac og Linux: det beste valget for de fleste disker.
- **FAT32** virker også på gamle enheter, men ikke med filer over 4 GB.
- **ext4** er bare for Linux: best for en disk som blir stående i denne Pi-en.

## En disk med passord
Slå på **Krypter med et passord** når du formaterer. Da kan ingen lese det du lagrer på disken, uten passordet, heller ikke om du mister den. **Glemmer du passordet, er filene dine tapt**: Ingen kan gjenopprette det.

Når du kobler til disken, velger du **Åpne…** og skriver passordet. **Lås** lukker den igjen, akkurat som når du løser den ut.

- En slik disk bruker ext4 og åpnes bare på Linux, som denne Pi-en, ikke på Windows eller en Mac.
- Å åpne den krever opptil 1 GB minne. På en Pi med lite minne går det kanskje ikke med en disk som er laget på en større Pi.

## Skrive et avbilde til et kort
**Skriv et avbilde…** legger et avbilde på et kort eller en minnepinne, for eksempel et system for en Raspberry Pi som du har lastet ned. **Dette sletter alt på hele disken**. Disker ser først om filen er i orden og får plass, og spør først da. Du skriver passordet ditt, og etter skrivingen leses alt på nytt og sammenlignes.

Stopper du halvveis, kan ikke disken brukes før du skriver et avbilde på nytt eller formaterer den.

- Det virker med .img og .iso, også pakket som .xz, .zst, .gz, .bz2 eller .zip.
- Vil du stille inn navn, passord eller wifi på forhånd? Det kan Raspberry Pi Imager.

## Dele en disk i partisjoner
En partisjon er en del av en disk som virker som en egen disk. Velg en disk: figuren viser alle partisjonene og den tomme plassen, fra begynnelsen til slutten. Klikk på en blokk; under den står det du kan gjøre med den. Det som gjelder hele disken, står under **Hele disken**.

- **Ny partisjon…** oppretter en i tom plass. De andre blir som de er.
- **Fjern…** sletter én partisjon med alt på den, etter et spørsmål.
- **Endre størrelse…** gjør en ext4-partisjon større eller mindre; filene dine blir værende. Større kan den bare bli når det er tom plass rett bak. Kopier viktige filer til en annen disk først.

Pi-en kan ikke endre størrelsen på exFAT, FAT32, NTFS og krypterte partisjoner. Kopier da filene, fjern partisjonen og opprett en ny.

## Helsen til en disk
Mange disker passer på seg selv (SMART). Når en disk melder noe, ser du det under **Detaljer** ved **Helse**. Melder den at den snart kan svikte, står det øverst: kopier filene til en annen disk med en gang, for eksempel med appen Sikkerhetskopi. Minnepinner, minnekort og noen USB-kabinetter melder ingenting; da finnes ikke linjen.

## Når du kobler til en disk
Et varsel, åpne mappen med en gang, eller ingenting: Det velger du i Innstillinger, på siden **Standardapper**. Knappen **Når du kobler til en disk…** nederst til venstre tar deg dit.

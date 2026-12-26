# Hjelp til Sikkerhetskopi

## Mine filer
<!-- pages: home -->
Dette er dokumentene, bildene, musikken og appinnstillingene dine (hjemmemappen din). Koble til en USB-pinne eller -disk, klikk på den under **Trinn 1: velg en disk** og så på **Ta sikkerhetskopi nå**. Kopien havner i mappen *Lychee backup*; resten på disken blir stående. Med **Velg en annen disk…** velger du en annen disk.

- Filer du har fjernet, fjernes også fra kopien. Midlertidige filer og papirkurven hoppes over.
- **Gjenopprett…** henter filer tilbake. Nyere filer på datamaskinen beholdes, og ingenting fjernes.
- **Løs ut** disken før du tar den ut.
- Du kan også velge en annen, innebygd disk. Merk: blir datamaskinen ødelagt eller stjålet, går også den kopien tapt.

## Hele datamaskinen
<!-- pages: system -->
Kopierer alt til en annen disk som datamaskinen kan starte fra: systemet, appene dine og alles filer. Bruk det for å gå over til en større eller raskere disk, eller for å ha en i reserve.

- Velg disken. Merke, størrelse og innhold hjelper deg å velge riktig. **Alt på den slettes**, så du blir spurt om passordet ditt.
- En disk som er for liten, eller som systemet bruker, kan ikke velges.
- Du kan jobbe videre mens den kopierer. Stopper du, kan disken ikke brukes til å starte fra.
- *Raspberry Pi*: kopien kan ligge på en SSD, en USB-disk eller et minnekort. I Innstillinger → Oppstart og hastighet velger du hva den prøver først.
- *PC eller bærbar*: velg disken i startmenyen til selve datamaskinen, ofte med F12, F11, F8 eller Esc. Kopien endrer ikke oppstartsrekkefølgen til datamaskinen.
- Den gamle og den nye disken kan være tilkoblet samtidig.

## Én datamaskin eller to
- **Denne datamaskinen**: kopien er helt lik, også navnet, SSH-nøklene og VPN-tilkoblingene. Det er riktig når du bytter disk eller vil ha en i reserve. Ikke bruk begge samtidig.
- **En til**: kopien får en ny identitet på nettverket og nye SSH-nøkler. VPN-tilkoblinger beholdes, men starter ikke av seg selv, for en nøkkel virker ofte bare for én datamaskin om gangen. Gi den andre datamaskinen et annet navn i Innstillinger → Wi-Fi og nettverk.

Brannmuren er lik i begge. Glemmer datamaskinen endringer ved hver omstart (Innstillinger → Oppstart og hastighet), slå det av før du kopierer.

## Hva som ikke kan kopieres
Dette sjekkes før noe slettes. På en PC kan et system ikke kopieres når det

- starter med en gammel BIOS i stedet for UEFI;
- er på en kryptert disk, eller en disk delt inn med LVM eller RAID;
- deler disken med andre partisjoner, som Windows, eller har hjemmemappene på en egen partisjon.

Vekselminne (swap) blir en fil i kopien. Systemet på USB-pinnen eller DVD-en til installasjonsprogrammet kan heller ikke kopieres: installer det først.

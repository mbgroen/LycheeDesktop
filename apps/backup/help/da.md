# Hjælp til Sikkerhedskopi

## Mine filer
<!-- pages: home -->
Det er dine dokumenter, billeder, musik og dine apps' indstillinger (din hjemmemappe). Tilslut et USB-stik eller -drev, klik på det under **Trin 1: vælg et drev**, og klik på **Lav sikkerhedskopi nu**. Kopien havner i mappen *Lychee backup*; resten på drevet bliver. Med **Vælg et andet drev…** vælger du et andet drev.

- Filer, du har fjernet, fjernes også fra kopien. Midlertidige filer og papirkurven springes over.
- **Gendan…** henter filer tilbage. Nyere filer på computeren beholdes, og intet fjernes.
- Klik på **Skub ud**, før du tager drevet ud.
- Du kan også vælge et andet, indbygget drev. Bemærk: går computeren i stykker eller bliver stjålet, går den kopi også tabt.

## Hele computeren
<!-- pages: system -->
Kopierer alt til en anden disk, som computeren kan starte fra: systemet, dine programmer og alles filer. Brug det til at skifte til en større eller hurtigere disk eller for at have en i reserve.

- Vælg disken. Mærke, størrelse og indhold hjælper dig med at vælge den rigtige. **Alt på den slettes**, så du bliver spurgt om din adgangskode.
- En disk, der er for lille, eller som systemet bruger, kan ikke vælges.
- Du kan arbejde videre imens. Stopper du, kan der ikke startes fra disken.
- *Raspberry Pi*: kopien kan ligge på en SSD, et USB-drev eller et hukommelseskort. I Indstillinger → Start og hastighed vælger du, hvad den prøver først.
- *Pc eller bærbar*: vælg disken i computerens egen startmenu, ofte med F12, F11, F8 eller Esc. Kopien ændrer intet i computerens startrækkefølge.
- Den gamle og den nye disk må gerne være tilsluttet samtidig.

## Én computer eller to
- **Denne computer**: kopien er helt ens, også navnet, SSH-nøglerne og VPN-forbindelserne. Det er rigtigt, når du skifter disk eller vil have en i reserve. Brug ikke begge samtidig.
- **En anden**: kopien får en ny identitet på netværket og nye SSH-nøgler. VPN-forbindelser beholdes, men starter ikke af sig selv, for en nøgle virker ofte kun for én computer ad gangen. Giv den anden computer et andet navn i Indstillinger → Wi-Fi og netværk.

Firewallen er ens i begge. Glemmer computeren ændringer ved hver genstart (Indstillinger → Start og hastighed), så slå det fra, før du kopierer.

## Hvad der ikke kan kopieres
Det kontrolleres, før noget slettes. På en pc kan et system ikke kopieres, når det

- starter med en gammel BIOS i stedet for UEFI;
- er på en krypteret disk eller en disk inddelt med LVM eller RAID;
- deler disken med andre partitioner, som Windows, eller har hjemmemapperne på en partition for sig.

Swapplads bliver en fil i kopien. Systemet på installationens USB-stik eller dvd kan heller ikke kopieres: installer det først.

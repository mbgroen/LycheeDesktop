# Testen op de Pi

Lychee Desktop kun je op twee manieren testen op een Pi met Raspberry Pi OS:

- als **eigen bureaublad** op het hele scherm, gekozen bij het inloggen;
- als **testvenster** binnen het gewone bureaublad: een tweede labwc met de Lychee Shell erin. Handig om snel iets te bekijken.

Het gewone Raspberry Pi-bureaublad blijft er altijd naast staan.

## Eenmalig

1. Zorg dat je via SSH zonder wachtwoord op de Pi komt:
   ```bash
   ssh-copy-id -i ~/.ssh/rsa_michiel.pub michiel@pi5.lan
   ```
2. Andere Pi, gebruiker of sleutel? Kopieer `tools/pi.env.example` naar `tools/pi.env` en pas het aan.
3. Maak de Pi klaar (trixie-backports, Quickshell, grim, wtype, notify-send, het lettertype Inter):
   ```bash
   tools/pi-voorbereiden.sh
   ```

## Lychee Desktop als eigen bureaublad

```bash
tools/inlogsessie.sh installeer   # Lychee Desktop toevoegen als bureaublad (eenmalig, en na wijzigingen in session/)
tools/inlogsessie.sh lycheeos     # voortaan opstarten in Lychee Desktop
tools/inlogsessie.sh pi           # voortaan weer in het gewone Raspberry Pi-bureaublad
tools/inlogsessie.sh status       # welk bureaublad is gekozen
```

De keuze werkt vanaf de volgende keer opstarten, ook als de Pi automatisch inlogt.

Op de Pi zelf wissel je met een knop. Alle apps gaan dicht, het inlogsysteem herstart en je komt meteen in het andere bureaublad (met automatisch inloggen zonder wachtwoord):

- **In Lychee Desktop:** snelpaneel rechtsboven → **Pi-bureaublad**. Of typ "wissel" in Kompas.
- **In het Raspberry Pi-bureaublad:** menu → Voorkeuren → **Wissel naar Lychee Desktop**.
- **In een terminal:** `lycheeos-wissel lycheeos` of `lycheeos-wissel pi`.

Waarom een herstart van het inlogsysteem: het inlogscherm van Raspberry Pi OS (pi-greeter) start altijd het standaardbureaublad van lightdm (`user-session`) en negeert de keuze per gebruiker. Lightdm leest die instelling alleen bij het starten. Wat de wisselknop deed, staat in `~/.cache/lycheeos-wissel.log` op de Pi.

Wijzigingen aan de shell zet je met `tools/naar-pi.sh` op de Pi; de shell herlaadt ze meteen, ook in de echte sessie.

## Elke keer (testvenster)

| Wat | Commando |
|---|---|
| Testvenster starten (zet ook de nieuwste bestanden op de Pi) | `tools/testvenster.sh start` |
| Alleen bestanden bijwerken (Quickshell herlaadt vanzelf) | `tools/naar-pi.sh` |
| Ander kleurthema | `tools/thema.sh Kiwi` |
| Schermafbeelding van het testvenster (komt in `shots/`) | `tools/schermafbeelding.sh` |
| Meldingen van de shell bekijken | `tools/testvenster.sh log` |
| Testvenster sluiten | `tools/testvenster.sh stop` |

Je ziet het testvenster op het scherm van de Pi, of via VNC.

## Kompas

Kompas opent met een klik op het zoekveld in de plank of op het Lychee-logo, of met **Super+Spatie** of **Alt+Spatie**. Alleen de Super-toets (Windows- of Command-toets) indrukken en loslaten werkt ook, maar in het testvenster alleen als het gewone bureaublad die toets niet zelf gebruikt. Via VNC vanaf een Mac hangt het van de VNC-app af of de Command-toets doorkomt.

Typ om te zoeken, kies met de pijltjes en open met Enter. Een som zoals `12*7` rekent Kompas uit; Enter kopieert de uitkomst.

## Snelpaneel en meldingen

Klik rechtsboven op de pil met temperatuur, wifi, geluid en de bel. Daar vind je Wi-Fi (met de lijst van netwerken achter het pijltje), Niet storen, het volume, hoe de Pi het maakt en je meldingen.

Het testvenster heeft een eigen D-Bus. Daardoor komen meldingen van apps in het testvenster bij Lychee Shell binnen, en niet bij het gewone bureaublad. Een testmelding sturen vanaf de Pi:

```bash
DBUS_SESSION_BUS_ADDRESS=$(cat ~/lycheeos/.dbus) notify-send "Hallo" "Een testmelding"
```

Let op: Wi-Fi uitzetten of een ander netwerk kiezen in het testvenster verandert echt de verbinding van de Pi. Werk je via SSH of VNC over wifi, dan ben je de verbinding kwijt.

## Wat staat waar op de Pi

Alles van Lychee Desktop staat in `~/lycheeos` (interne namen zoals `lycheeos` veranderen mee bij de pakketten in fase 0b). Weghalen: `tools/testvenster.sh stop` en daarna `rm -rf ~/lycheeos` op de Pi.

## Pi-gezondheid

De bovenbalk en het snelpaneel laten zien of de Pi genoeg stroom krijgt en niet te warm wordt. Gaat er iets mis, dan verschijnt er een waarschuwingsdriehoek in de bovenbalk en een melding met advies. In het snelpaneel zie je ook de kloksnelheid, de ventilator en (op de Pi 5) het verbruik en de spanning van de voeding.

Een probleem nadoen zonder slechte voeding:

```bash
qs -p ~/lycheeos/shell ipc call gezondheid simuleer 0x50005   # te weinig stroom, nu
qs -p ~/lycheeos/shell ipc call gezondheid simuleer 0x10000   # eerder even te weinig stroom
qs -p ~/lycheeos/shell ipc call gezondheid echt               # terug naar de echte waarden
```

## Op afstand

In het snelpaneel opent de tegel **Op afstand** een lijstje met schakelaars voor SSH, VNC en Raspberry Pi Connect. Daaronder staan de naam van de Pi, het IP-adres en je gebruikersnaam (klik erop om te kopiëren), met een QR-code om vanaf je telefoon of tablet te verbinden.

- SSH en VNC worden aan- en uitgezet met `raspi-config`, via het hulpscript `lycheeos-toegang` (sudo zonder wachtwoord, alleen voor deze vier keuzes). Installeren of bijwerken: `tools/inlogsessie.sh installeer`.
- Bij uitzetten vraagt het paneel eerst of het zeker is: wie op dat moment via SSH of VNC verbonden is, wordt losgekoppeld. **Let op:** zet VNC niet uit als je via VNC test.
- Raspberry Pi Connect wordt aangezet met `rpi-connect on`. Ben je nog niet aangemeld, dan opent "Aanmelden in de browser…" de aanmeldpagina.
- De QR-code wordt gemaakt met `qrencode` (staat in `tools/pi-voorbereiden.sh`).

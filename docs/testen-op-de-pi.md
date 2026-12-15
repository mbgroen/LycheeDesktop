# Testen op de Pi

Tijdens fase 0a draait LycheeOS als **testvenster** binnen het gewone bureaublad van Raspberry Pi OS: een tweede labwc met de Lychee Shell erin. Je gewone bureaublad blijft gewoon werken.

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

## Elke keer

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

Kompas opent met een klik op het zoekveld in de plank of op het LycheeOS-logo, of met **Super+Spatie** of **Alt+Spatie**. Alleen de Super-toets indrukken en loslaten werkt ook, maar alleen als het gewone bureaublad die toets niet zelf gebruikt.

Typ om te zoeken, kies met de pijltjes en open met Enter. Een som zoals `12*7` rekent Kompas uit; Enter kopieert de uitkomst.

## Snelpaneel en meldingen

Klik rechtsboven op de pil met temperatuur, wifi, geluid en de bel. Daar vind je Wi-Fi (met de lijst van netwerken achter het pijltje), Niet storen, het volume, hoe de Pi het maakt en je meldingen.

Het testvenster heeft een eigen D-Bus. Daardoor komen meldingen van apps in het testvenster bij Lychee Shell binnen, en niet bij het gewone bureaublad. Een testmelding sturen vanaf de Pi:

```bash
DBUS_SESSION_BUS_ADDRESS=$(cat ~/lycheeos/.dbus) notify-send "Hallo" "Een testmelding"
```

Let op: Wi-Fi uitzetten of een ander netwerk kiezen in het testvenster verandert echt de verbinding van de Pi. Werk je via SSH of VNC over wifi, dan ben je de verbinding kwijt.

## Wat staat waar op de Pi

Alles van LycheeOS staat in `~/lycheeos`. Weghalen: `tools/testvenster.sh stop` en daarna `rm -rf ~/lycheeos` op de Pi.

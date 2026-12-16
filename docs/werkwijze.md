# Werkwijze

Hoe we Lychee Desktop stap voor stap bouwen, met kleine wijzigingen die je kunt bekijken, testen en terugdraaien.

## Wie doet wat

- **Claude** schrijft de code, maakt branches en pull requests, en zet wijzigingen op de test-Pi.
- **Jij** test op de Pi, bekijkt de pull request en beslist: samenvoegen (merge), aanpassen of weggooien.

## Branches

```
main       ●───────────────●───────────────●      stabiel: werkt altijd
            \             /               /
develop      ●───●───●───●───●───●───●───●        ontwikkeling: staat op de test-Pi
                  \     /       \     /
feature/…          ●───●         ●───●            één onderwerp per branch
```

| Branch | Doel | Regels |
|---|---|---|
| `main` | De stabiele versie. Alles hierin werkt. | Alleen via een pull request vanuit `develop`, als een hele stap af en getest is. |
| `develop` | Waar het werk samenkomt. Dit draait op de test-Pi. | Alleen via pull requests vanuit `feature/…` of `fix/…`. |
| `feature/<onderwerp>` | Eén nieuw onderdeel, bijvoorbeeld `feature/bovenbalk`. | Klein houden: liever drie kleine dan één grote. |
| `fix/<onderwerp>` | Een fout herstellen, bijvoorbeeld `fix/klok-tijdzone`. | |

## Een wijziging, van begin tot eind

1. Claude maakt een branch vanaf `develop`, bijvoorbeeld `feature/bovenbalk`.
2. Claude schrijft de code, zet hem op de test-Pi en haalt een schermafbeelding terug.
3. Claude opent een **pull request** naar `develop` met uitleg en een schermafbeelding.
4. Jij kijkt op de Pi en in de pull request.
5. Goed? Dan **merge** je (squash) en wordt de branch verwijderd. Niet goed? Je zegt wat er anders moet.
6. Is een fase af (bijvoorbeeld de hele shell), dan gaat `develop` via een pull request naar `main`, met een versienummer.

## Commits

Korte, duidelijke berichten in het Nederlands, die beginnen met wat er veranderd is:

```
Bovenbalk: klok en datum toegevoegd
Thema's: Kiwi-kleuren lichter gemaakt
```

## Versies

`0.x` tijdens de ontwikkeling. Elke merge naar `main` krijgt een tag, bijvoorbeeld `v0.1.0`.

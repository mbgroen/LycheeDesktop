# Hjælp til Pi Lab

## Benene
<!-- pages: pins -->
Pi'en har 40 ben til lysdioder, knapper og sensorer. Pi Lab viser dem alle. Klik på et ben for at se, hvad det gør.

![Pi Lab med benoversigten](images/pins.png)

For et GPIO-ben vælger du:

- **Indgang**: mål noget, fx en knap.
- **Udgang**: tænd og sluk noget, fx en lysdiode.
- **PWM**: dæmp en lysdiode, eller styr en motors fart.

Med Indgang eller Udgang ser du et Python-eksempel, som du kan **kopiere** eller åbne i editoren. **Fortryd** sætter alle ben, Pi Lab har ændret, tilbage.

Med tastaturet går du med **Tab** til benene og vælger et med **piletasterne**.

## Sikkerhed
Benene arbejder på **3,3 volt**. Forbind aldrig 5 volt til et GPIO-ben, og sæt altid en modstand foran en lysdiode. Er du i tvivl, så sluk Pi'en, før du flytter ledninger.

## Grænseflader
<!-- pages: interfaces -->
Slå **I²C**, **SPI**, **seriel** og **1-Wire** til eller fra: Pi'ens måder at tale med sensorer og andre dele på. Somme tider kræves genstart. Til højre ser du, hvad der er tilsluttet: sensorer, kamera, HAT (udvidelseskort) eller PCIe-enhed.

## De første projekter
<!-- pages: projects -->
Små projekter at begynde med, fra en blinkende lysdiode til en temperatursensor. Hvert fortæller, hvad du skal bruge, og hvordan du tilslutter. **Vis på benoversigten** markerer benene, og du kan åbne koden i editoren.

![De første projekter](images/projects.png)

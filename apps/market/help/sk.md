# Pomocník Obchodu

## Hľadanie a inštalácia aplikácií
<!-- pages: picks all internet office graphics media education programming games tools -->
Obchod je miesto, kde získate softvér pre svoje Pi. **Odporúčané** je krátky zoznam dobrých aplikácií; skupiny vľavo ukážu ostatné a *Hľadať aplikácie…* nájde aplikáciu podľa názvu alebo podľa toho, čo robí.

![Obchod s odporúčanými aplikáciami](images/recommended.png)

Kliknutím na aplikáciu si o nej prečítate, potom ju dáte **Inštalovať**. **Otvoriť** spustí nainštalovanú aplikáciu. Na inštaláciu treba internet.

Navrchu **Odporúčaných** je **Aplikácia týždňa**: každý týždeň iná. Tlačidlo na karte aplikáciu rovno nainštaluje alebo otvorí.

Hneď môžete vybrať ďalšiu aplikáciu: Obchod robí všetko jedno po druhom. Aplikácia, ktorá ešte nie je na rade, ukazuje **Čaká**; kliknutím ju zasa vyberiete. Riadok dole hovorí, čo práve prebieha a koľko ich čaká; kliknutie otvorí zoznam hore na stránke **Nainštalované**. Obchod môžete zavrieť: práca pokračuje, a keď bude všetko hotové, príde oznámenie. Ak sa niečo nepodarí, ostatné pokračuje a dôvod je pri danej aplikácii. Do radu ide aj odstraňovanie a aktualizácie; balík zo súboru sa pýta na vaše heslo a môže sa začať, keď bude rad hotový.

## Odstránenie aplikácie
<!-- pages: installed lychee -->
Pod **Nainštalované** sú aplikácie, ktoré ste pridali cez Obchod, aj tie zo súboru. Otvorte niektorú a kliknite na **Odstrániť**, potom potvrďte cez **Naozaj odstrániť?**. Pri každej je uvedené, odkiaľ pochádza: zo zdroja softvéru, ako Debian či Raspberry Pi, alebo zo súboru.

Pod **Od Lychee** sú aplikácie samotného Lychee Desktop, bez ktorých sa zaobídete: Fotky, Hudba, Camera Studio, Pi Lab a Pit Crew. Ak ste niektorú odstránili alebo ju vypli pri prvom nastavení, nainštalujte ju znova tu. Potrebujete na to pripojenie na internet. Vaše súbory zostanú.

## Inštalácia balíka zo súboru
<!-- pages: file -->
Niektorí tvorcovia ponúkajú aplikáciu ako súbor s koncovkou **.deb**. Dvakrát naň kliknite v Súboroch alebo v Obchode zvoľte **Zo súboru** a potom **Vybrať súbor…**.

Obchod najprv ukáže, čo v ňom je: názov, verziu, kto ho vytvoril a čo sa ešte nainštaluje či odstráni. Potom zadajte heslo a kliknite na **Inštalovať**.

- Balík môže na vašom Pi zmeniť všetko a Debian ani Lychee ho neskontrolovali. Inštalujte balíky len od tvorcov, ktorým dôverujete.
- Na webe si vyberte súbor pre **arm64**. Súbor pre **amd64** je pre bežný PC.
- Odstránenie: otvorte ho pod **Nainštalované** alebo súbor vyberte znova. Aj balík bez položky v ponuke je tam, pod vlastným názvom.

## Aplikácie z Flathubu
**Flathub** je veľká zbierka aplikácií, mnohé sú priamo od tvorcov a novšie ako tie z Debianu. Zapnite **Zobraziť aplikácie z Flathubu** a uvidíte ich medzi ostatnými, s nápisom *Flathub* a veľkosťou na karte. Kým to neurobíte a žiadnu nenainštalujete, nič sa odtiaľ nesťahuje.

- Prepínač je na stránke **Zdroje softvéru**, ktorá sa ukáže, keď je zapnuté **Rozšírené**.
- Keď aplikáciu má Debian aj Flathub, je v zozname len raz. Otvorte ju a vyberte v časti **Ktorá verzia**. Tá z Debianu je vybraná vopred a býva menšia; tá z Flathubu býva novšia. Obe nezdieľajú nastavenia.
- Prvá aplikácia prinesie aj časti, ktoré aplikácie z Flathubu zdieľajú, často 1 GB. Obchod vopred povie, koľko to je a či je na to miesto.
- Otvorte aplikáciu a uvidíte, či Flathub overil, kto ju vytvoril, a čo smie používať, napríklad vaše súbory alebo internet.
- Aplikácie sú len pre vás, nie pre ostatných ľudí na tomto Pi, a nepotrebujú heslo.
- Keď niektorú odstránite, jej nastavenia zostanú, ak nezvolíte inak. Zdieľané časti, ktoré žiadna iná aplikácia nepotrebuje, možno odstrániť tiež.

## 3D tlač s OrcaSlicerom
**OrcaSlicer** urobí z 3D modelu súbor, ktorému vaša tlačiareň rozumie. Pochádza z Flathubu, takže ho nájdete, až keď je zapnuté **Zobraziť aplikácie z Flathubu**; potom je aj medzi odporúčanými aplikáciami. Názvy tlačidiel sú tu po anglicky.

1. Prvýkrát sa opýta na certifikáty SSL: zvoľte **Yes**. Potom zvoľte oblasť, tlačiareň (napríklad *Bambu Lab*) a filament. *Bambu Network plug-in* nepotrebujete.
2. V Súboroch dvakrát kliknite na súbor STL, 3MF alebo STEP a kliknite na **Slice plate**.
3. Kliknite na šípku vedľa **Print plate**, zvoľte **Export plate sliced file** a kliknite na tlačidlo. Uložte súbor na USB kľúč. Zasuňte ho do tlačiarne a vyberte súbor na jej obrazovke.

- Tlačiareň Bambu Lab číta USB kľúč s FAT32 alebo exFAT. Aplikáciou Disky ho tak môžete naformátovať.
- Posielať priamo z Pi do tlačiarne Bambu Lab sa nedá: Bambu Lab na to vyžaduje Bambu Connect, ktorý pre Linux zatiaľ nie je (január 2027). Použite USB kľúč, alebo otvorte súbor na počítači s Bambu Studiom.

## Aktualizácie
<!-- pages: updates -->
Všetko, čo sa dá aktualizovať, je na jednom mieste: aplikácie, systém, Lychee Desktop a **zavádzač** (vlastný spúšťací program Pi).

![Stránka Aktualizácie](images/updates.png)

- **Aktualizovať všetko** nainštaluje všetko.
- **Inštalovať aktualizácie automaticky** to robí každý deň na pozadí. Zavádzač sa aktualizuje, len keď zvolíte *Aktualizovať všetko*.
- Niekedy vás Obchod požiada o **reštart Pi**, aby sa to dokončilo.
- Ak Pi pri každom reštarte zabúda zmeny (Nastavenia → Spustenie a rýchlosť), aktualizácie počkajú, kým to vypnete.

## Všetky balíky
<!-- pages: packages -->
Pre tých, čo to chcú: zapnite vľavo dole **Rozšírené** a hľadajte vo všetkých balíkoch, aj v tých, čo nie sú aplikácie, napríklad knižniciach a nástrojoch pre terminál. Na bežné používanie to nepotrebujete.

## Zdroje softvéru
<!-- pages: sources -->
Tiež pod **Rozšírené** ukážu **Zdroje softvéru**, odkiaľ softvér a aktualizácie pochádzajú. Tie, ktoré Lychee potrebuje, majú označenie **Povinné**; ostatné môžete vypnúť.

**Možnosti** pri Debiane a Raspberry Pi zapínajú a vypínajú časti týchto zdrojov: doplnkový softvér, priebežné aktualizácie, testovacie aktualizácie a zdrojový kód. Pri každej je napísané, na čo slúži. Keď je zapnutý **Zdrojový kód**, príkaz `apt source názov` v Termináli stiahne zdrojový kód balíka. Čo potrebuje každé Pi, je vždy zapnuté.

Niektorí tvorcovia majú vlastný zdroj, aby ich aplikácia dostávala aj aktualizácie:

1. Na webe tvorcu si pozrite, ako ju inštalovať na **Debian**, a skopírujte riadky pre terminál.
2. Zvoľte **Pridať zdroj…**, vložte ich a kliknite na **Skontrolovať**. Obchod ich iba prečíta, nič nespustí.
3. Obchod ukáže, čí zdroj to je a koľko má balíkov. Zadajte heslo a kliknite na **Pridať**. Potom aplikáciu nainštalujte podľa názvu.

- Kto spravuje zdroj, môže na vašom Pi zmeniť všetko, aj pri každej neskoršej aktualizácii. Pridávajte len zdroje tvorcov, ktorým dôverujete.
- **Odstrániť** zruší zdroj, ktorý ste tu pridali. Čo ste z neho nainštalovali, ostane, ale už sa nebude aktualizovať.

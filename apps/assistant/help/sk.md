# Pomocník pre Pit Crew

## Ako sa opýtať
<!-- pages: chat -->
Napíšte otázku dole a stlačte Enter; Shift+Enter začne nový riadok. Odpoveď sa objavuje, kým sa píše, a **Zastaviť** ju preruší. Vľavo sú vaše rozhovory. **Nový rozhovor** (Ctrl+N) začne prázdny; kôš rozhovor vymaže, ale súbory vo vašom priečinku zostanú.

## Pridanie súborov a obrázkov
<!-- pages: chat -->
Kliknite na sponku, presuňte súbory na rozhovor alebo prilepte skopírovaný obrázok. Uvidíte ich nad otázkou a krížikom ich zase odoberiete. Pit Crew dostane len kópiu týchto súborov, nie priečinok, v ktorom sú, a nemôže ich zmeniť. Čo pridáte, ide k poskytovateľovi modelu. Keď rozhovor odstránite, zmiznú aj kópie.

## Ako niečo povoliť
<!-- pages: chat -->
Pit Crew môže vo vašom priečinku vytvárať a meniť súbory a spúšťať tam príkazy. Najprv sa opýta a ukáže presne, čo chce urobiť.

- **Povoliť**: len tentoraz.
- **Vždy povoliť v tomto rozhovore**: tu sa na to už nepýta, kým nekliknete na **Znova sa pýtať**.
- **Odmietnuť**: nestane sa to.

Ak máte pochybnosti, odmietnite a opýtajte sa Pit Crew, na čo to je.

## Možnosti rozhovoru
<!-- pages: options -->
Cez **Možnosti** vyberiete, čo platí pre tento rozhovor. Nový rozhovor sa začína zase so štandardnými voľbami.

- **Model**: model tohto rozhovoru. Nie každý model si vie prezerať obrázky.
- **Internet**: **Vypnuté**: nič v rozhovore ho nemôže používať. **Len rozšírenia**: štandardná voľba; Pit Crew sám nemá internet. **Zapnuté**: môžu ho používať aj príkazy a mohli by odoslať to, čo Pit Crew môže čítať. Preto si dobre pozrite, o čo žiada.
- **Premýšľanie**: dlhšie pomáha pri ťažkých otázkach, ale trvá dlhšie a môže stáť viac.
- **Rozšírenia**: ktoré sa zúčastňujú.

Po zmene sa Pit Crew znova pýta na to, čo bolo vždy povolené.

## Ako získať kľúč
<!-- pages: setup -->
Vyberte poskytovateľa a kliknite na **Vytvoriť kľúč…**. Na webe si vytvoríte účet a kľúč. Kľúč skopírujte, vložte do Pit Crew a kliknite na **Skontrolovať a uložiť**. Kľúč nikdy nedávajte nikomu inému.

- **OpenRouter** je zadarmo: stačí účet. Máte asi 50 otázok denne a jedna úloha ich môže spotrebovať niekoľko. Poskytovateľ môže toto číslo zmeniť.
- **Anthropic** a **OpenAI** účtujú peniaze za to, čo spotrebujete. Predplatné ich vlastnej aplikácie sa sem nepočíta.

Bezplatný model je niekedy vyťažený alebo pomalý; vtedy vyberte iný. Niektoré fungujú len vtedy, keď v nastaveniach súkromia na webe OpenRouter povolíte, aby sa vaše otázky používali na ich zlepšovanie.

## Čo môže vidieť
<!-- pages: setup -->
Pit Crew vidí len súbory v priečinku, ktorý vyberiete, a tie, ktoré pridáte k otázke, nie vaše ostatné súbory. Sám nemá internet, ak ho pre niektorý rozhovor nezapnete. Čo prečíta, posiela sa poskytovateľovi. Heslá a súkromné veci iných ľudí preto do toho priečinka nedávajte a uchovajte si kópiu súborov, o ktoré nesmiete prísť.

## Pridanie rozšírenia
<!-- pages: extensions -->
Vďaka rozšíreniu vie Pit Crew niečo nové. Kliknite na **Pridať rozšírenie** a vložte to, čo jeho web uvádza pre iných asistentov: príkaz, webovú adresu alebo kus nastavení. Vyplňte kľúč, ak ho potrebuje, vyberte, čo smie robiť, a kliknite na **Skontrolovať a pridať**. Pit Crew ho raz spustí a ukáže, čo vie. Ak sa to nepodarí, nič sa neuloží.

Prepínačom ho zapnete a vypnete. Kliknutím na rozšírenie ho zmeníte alebo odstránite. Niektoré potrebujú najprv program: pre príkaz, ktorý sa začína na `npx`, nainštalujte balík `npm`.

## Pridanie súboru rozšírenia
<!-- pages: extensions -->
Niektoré rozšírenia sú súbor, ktorý sa končí na `.mcpb`. Dvakrát naň kliknite v Súboroch, alebo kliknite na **Pridať rozšírenie** a potom na **Vybrať súbor…**. Uvidíte, kto sa uvádza ako autor a čo rozšírenie vie; nikto to neoveril. Vyplňte nastavenia a kliknite na **Skontrolovať a pridať**. Novší súbor rovnakého rozšírenia nahradí starý a zachová vaše nastavenia.

Potom je to samostatné rozšírenie v zozname. Kliknutím na **Nastavenia** vedľa neho môžete neskôr zmeniť jeho nastavenia alebo ho odobrať. Samotný súbor už nepotrebujete.

Ak potrebuje Node, Pit Crew ho nainštaluje jedným kliknutím. Niektoré súbory sú len pre Mac alebo Windows; to vám Pit Crew povie. Keď nastavenie chce skrytý súbor, napríklad kľúč pre SSH, napíšte, kde je, napríklad `~/.ssh/id_ed25519`: rozšírenie potom smie čítať len tento súbor.

## Čo rozšírenie smie
<!-- pages: extensions -->
Rozšírenie je program niekoho iného, preto je oddelené. Vidí len priečinky, ktoré vyberiete, a sieť používa, len keď to povolíte. Jeho kľúče sú vo zväzku kľúčov. Pit Crew sa opýta, skôr než rozšírenie použije; **Vždy povoliť v tomto rozhovore** potom platí pre jednu vec, ktorú rozšírenie vie, nie pre všetky.

Rozšírenie s webovou adresou beží na počítači niekoho iného a čo sa Pit Crew pýta, ide tam. Pridávajte preto len rozšírenie, ktorému dôverujete.

## V termináli
<!-- pages: terminal -->
Pit Crew funguje aj v termináli a z iného počítača cez SSH: napíšte `pitcrew`. Rozhovory, model a rozšírenia sú rovnaké ako v okne. `pitcrew -c` pokračuje v poslednom rozhovore a `pitcrew "vaša otázka"` sa hneď na niečo opýta. Dole sú klávesy, ktoré môžete použiť. Na samotnom Pi prilepíte pomocou **Ctrl+V** alebo pravým tlačidlom myši; cez SSH klávesmi vlastného terminálového programu. Klávesom **F6** vyberiete možnosti rozhovoru a klávesmi **Ctrl+O** pridáte súbor.

Keď Pit Crew žiada o povolenie, stlačte **1** na povolenie, **2** na trvalé povolenie v tomto rozhovore alebo **3** na odmietnutie. Cez SSH môže byť zväzok kľúčov zamknutý: vtedy zadajte jeho heslo, zvyčajne to, ktorým sa prihlasujete. Rozšírenia sa pridávajú v okne.

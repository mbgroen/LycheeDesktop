# Nápověda Obchodu

## Hledání a instalace aplikací
<!-- pages: picks all internet office graphics media education programming games tools -->
Obchod slouží k získání programů. **Doporučené** je krátký seznam dobrých aplikací; skupiny vlevo ukazují ostatní a *Hledat aplikace…* najde aplikaci podle názvu nebo účelu.

![Obchod s doporučenými aplikacemi](images/recommended.png)

Kliknutím na aplikaci se o ní dozvíte víc, pak dejte **Instalovat**. **Otevřít** spustí nainstalovanou aplikaci. K instalaci je třeba internet.

Nahoře v **Doporučených** je **Aplikace týdne**: každý týden jiná. Tlačítkem na kartě aplikaci nainstalujete nebo otevřete hned.

Hned můžete vybrat další aplikaci: Obchod dělá všechno jedno po druhém. Aplikace, která ještě není na řadě, ukazuje **Čeká**; kliknutím ji zase vyjmete. Řádek dole říká, co právě probíhá a kolik jich čeká; kliknutí otevře seznam nahoře na stránce **Nainstalované**. Obchod můžete zavřít: práce pokračuje, a až bude vše hotové, přijde oznámení. Když se něco nepodaří, zbytek pokračuje a důvod je u dané aplikace. Do fronty jde i odebírání a aktualizace; balíček ze souboru se ptá na vaše heslo a může začít, až bude fronta hotová.

## Odebrání aplikace
<!-- pages: installed lychee -->
V **Nainstalované** jsou aplikace přidané přes Obchod, i ty ze souboru. Otevřete jednu, klikněte na **Odebrat** a potvrďte **Opravdu odebrat?**. U každé je uvedeno, odkud pochází: ze zdroje softwaru, jako je Debian nebo Raspberry Pi, nebo ze souboru.

V **Od Lychee** jsou aplikace samotného Lychee Desktop, bez kterých se obejdete: Fotky, Hudba, Camera Studio, Pi Lab a Pit Crew. Pokud jste některou odebrali nebo ji vypnuli při prvním nastavení, nainstalujte ji znovu zde. Potřebujete k tomu připojení k internetu. Vaše soubory zůstanou.

## Instalace balíčku ze souboru
<!-- pages: file -->
Někteří autoři nabízejí svou aplikaci jako soubor, který končí na **.deb**. Dvakrát na něj klikněte v Souborech, nebo v Obchodu zvolte **Ze souboru** a pak **Vybrat soubor…**.

Obchod nejdřív ukáže, co v něm je: název, verzi, autora a co dalšího se nainstaluje nebo odebere. Pak napište své heslo a klikněte na **Instalovat**.

- Balíček může na vašem Pi změnit cokoli a Debian ani Lychee ho nezkontrolovaly. Instalujte jen balíčky od autorů, kterým důvěřujete.
- Na webu vyberte soubor pro **arm64**. Soubor pro **amd64** je pro běžné PC.
- Odebrání: otevřete ho v části **Nainstalované**, nebo vyberte soubor znovu. Balíček, který není v nabídce, je tam také, pod svým vlastním názvem.

## Aplikace z Flathubu
**Flathub** je velká sbírka aplikací, mnohé jsou přímo od výrobců a novější než ty z Debianu. Zapněte **Zobrazit aplikace z Flathubu** a uvidíte je mezi ostatními, s nápisem *Flathub* a velikostí na kartě. Dokud to neuděláte a žádnou nenainstalujete, nic se odtud nestahuje.

- Přepínač je na stránce **Zdroje softwaru**, která se ukáže, když je zapnuto **Pokročilé**.
- Když aplikaci má Debian i Flathub, je v seznamu jen jednou. Otevřete ji a vyberte v části **Která verze**. Ta z Debianu je předvybraná a bývá menší; ta z Flathubu bývá novější. Obě nesdílejí nastavení.
- První aplikace přinese i části, které aplikace z Flathubu sdílejí, často 1 GB. Obchod předem řekne, kolik to je a zda je na to místo.
- Otevřete aplikaci a uvidíte, zda Flathub ověřil, kdo ji vytvořil, a co smí používat, například vaše soubory nebo internet.
- Aplikace jsou jen pro vás, ne pro ostatní lidi na tomto Pi, a nepotřebují heslo.
- Když nějakou odeberete, její nastavení zůstane, pokud nezvolíte jinak. Sdílené části, které žádná jiná aplikace nepotřebuje, lze odebrat také.

## 3D tisk s OrcaSlicerem
**OrcaSlicer** udělá z 3D modelu soubor, kterému vaše tiskárna rozumí. Pochází z Flathubu, takže ho najdete, až když je zapnuto **Zobrazit aplikace z Flathubu**; pak je i mezi doporučenými aplikacemi. Názvy tlačítek jsou zde anglicky.

1. Poprvé se zeptá na certifikáty SSL: zvolte **Yes**. Pak zvolte oblast, tiskárnu (například *Bambu Lab*) a filament. *Bambu Network plug-in* nepotřebujete.
2. V Souborech dvakrát klikněte na soubor STL, 3MF nebo STEP a klikněte na **Slice plate**.
3. Klikněte na šipku vedle **Print plate**, zvolte **Export plate sliced file** a klikněte na tlačítko. Uložte soubor na USB disk. Zasuňte ho do tiskárny a vyberte soubor na její obrazovce.

- Tiskárna Bambu Lab čte USB disk s FAT32 nebo exFAT. Aplikací Disky ho tak můžete naformátovat.
- Posílat přímo z Pi do tiskárny Bambu Lab nejde: Bambu Lab k tomu vyžaduje Bambu Connect, který pro Linux zatím není (leden 2027). Použijte USB disk, nebo otevřete soubor na počítači s Bambu Studiem.

## Aktualizace
<!-- pages: updates -->
Tady je vše, co lze aktualizovat: vaše aplikace, systém, Lychee Desktop a **zavaděč** (spouštěcí program Pi).

![Stránka Aktualizace](images/updates.png)

- **Aktualizovat vše** nainstaluje všechno.
- **Instalovat aktualizace automaticky** to dělá denně na pozadí. Zavaděč se aktualizuje jen volbou *Aktualizovat vše*.
- Někdy Obchod požádá o **restartování Pi** pro dokončení.
- Pokud Pi při každém restartu zapomíná změny (Nastavení → Spouštění a rychlost), aktualizace čekají, až to vypnete.

## Všechny balíčky
<!-- pages: packages -->
Kdo chce, zapne vlevo dole **Pokročilé** a hledá ve všech balíčcích, i těch, které nejsou aplikace, například knihovnách a nástrojích terminálu. Pro běžné používání to není potřeba.

## Zdroje softwaru
<!-- pages: sources -->
Také pod **Pokročilé**: **Zdroje softwaru** ukazují, odkud pochází software a aktualizace. U těch, které Lychee potřebuje, je **Vyžadováno**; ostatní můžete vypnout.

**Možnosti** u Debianu a Raspberry Pi zapínají nebo vypínají části těchto zdrojů: doplňkový software, průběžné aktualizace, testovací aktualizace a zdrojový kód. U každé je uvedeno, k čemu je. Se zapnutým **Zdrojovým kódem** stáhne `apt source název` v Terminálu zdrojový kód balíčku. Co potřebuje každé Pi, je vždy zapnuté.

Někteří výrobci mají vlastní zdroj, aby i jejich aplikace dostávala aktualizace:

1. Najděte na webu výrobce, jak se aplikace instaluje v **Debianu**, a zkopírujte řádky pro terminál.
2. Zvolte **Přidat zdroj…**, vložte je a klikněte na **Zkontrolovat**. Obchod je jen přečte a nic nespustí.
3. Obchod ukáže, čí zdroj to je a kolik má balíčků. Napište heslo a klikněte na **Přidat**. Potom aplikaci nainstalujte podle názvu.

- Kdo zdroj spravuje, může na vašem Pi změnit cokoli, i při každé další aktualizaci. Přidávejte jen zdroje výrobců, kterým důvěřujete.
- **Odebrat** odstraní zdroj, který jste tu přidali. Co jste z něj nainstalovali, zůstane, ale už nedostane aktualizace.

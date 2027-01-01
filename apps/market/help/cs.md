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

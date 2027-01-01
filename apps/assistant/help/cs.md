# Nápověda k Pit Crew

## Jak se zeptat
<!-- pages: chat -->
Napište otázku dole a stiskněte Enter; Shift+Enter začne nový řádek. Odpověď se objevuje, zatímco se píše, a **Zastavit** ji přeruší. Vlevo jsou vaše rozhovory. **Nový rozhovor** (Ctrl+N) začne prázdný; koš rozhovor smaže, ale soubory ve vaší složce zůstanou.

## Jak něco povolit
<!-- pages: chat -->
Pit Crew může ve vaší složce vytvářet a měnit soubory a spouštět tam příkazy. Nejdříve se zeptá a ukáže přesně, co chce udělat.

- **Povolit**: jen tentokrát.
- **Vždy povolit v tomto rozhovoru**: zde se na to už neptá, dokud nekliknete na **Znovu se ptát**.
- **Odmítnout**: nestane se to.

V případě pochybností odmítněte a zeptejte se Pit Crew, k čemu to je.

## Jak získat klíč
<!-- pages: setup -->
Vyberte poskytovatele a klikněte na **Vytvořit klíč…**. Na webu si vytvoříte účet a klíč. Klíč zkopírujte, vložte do Pit Crew a klikněte na **Zkontrolovat a uložit**. Klíč nikdy nedávejte nikomu jinému.

- **OpenRouter** je zdarma: stačí účet. Máte asi 50 otázek denně a jeden úkol jich může spotřebovat několik. Poskytovatel může toto číslo změnit.
- **Anthropic** a **OpenAI** účtují peníze za to, co spotřebujete. Předplatné jejich vlastní aplikace se sem nepočítá.

Model zdarma je někdy vytížený nebo pomalý; pak vyberte jiný. Některé fungují jen tehdy, když v nastavení soukromí na webu OpenRouter povolíte, aby se vaše otázky používaly k jejich zlepšování.

## Co může vidět
<!-- pages: setup -->
Pit Crew vidí jen soubory ve složce, kterou vyberete, ne vaše ostatní soubory, a sám nemá internet. Co přečte, posílá se poskytovateli. Hesla a soukromé věci jiných lidí proto do té složky nedávejte a uchovejte si kopii souborů, o které nesmíte přijít.

## Přidání rozšíření
<!-- pages: extensions -->
Díky rozšíření umí Pit Crew něco nového. Klikněte na **Přidat rozšíření** a vložte to, co jeho web uvádí pro jiné asistenty: příkaz, webovou adresu nebo kus nastavení. Vyplňte klíč, pokud ho potřebuje, vyberte, co smí dělat, a klikněte na **Zkontrolovat a přidat**. Pit Crew ho jednou spustí a ukáže, co umí. Když se to nepovede, nic se neuloží.

Přepínačem ho zapnete a vypnete. Kliknutím na rozšíření ho změníte nebo odeberete. Některá potřebují nejdřív program: pro příkaz, který začíná na `npx`, nainstalujte balíček `npm`.

## Přidání souboru rozšíření
<!-- pages: extensions -->
Některá rozšíření jsou soubor, který končí na `.mcpb`. Dvakrát na něj klikněte v Souborech, nebo klikněte na **Přidat rozšíření** a pak na **Vybrat soubor…**. Uvidíte, kdo se uvádí jako autor a co rozšíření umí; nikdo to neověřil. Vyplňte nastavení a klikněte na **Zkontrolovat a přidat**. Novější soubor stejného rozšíření nahradí starý a zachová vaše nastavení.

Pokud potřebuje Node, Pit Crew ho nainstaluje jedním kliknutím. Některé soubory jsou jen pro Mac nebo Windows; to vám Pit Crew řekne. Když nastavení chce skrytý soubor, třeba klíč pro SSH, napište, kde je, například `~/.ssh/id_ed25519`: rozšíření pak smí číst jen tento soubor.

## Co rozšíření smí
<!-- pages: extensions -->
Rozšíření je program někoho jiného, proto je oddělené. Vidí jen složky, které vyberete, a síť používá, jen když to povolíte. Jeho klíče jsou v klíčence. Pit Crew se zeptá, než rozšíření použije; **Vždy povolit v tomto rozhovoru** pak platí pro jednu věc, kterou rozšíření umí, ne pro všechny.

Rozšíření s webovou adresou běží na počítači někoho jiného a na co se Pit Crew ptá, jde tam. Přidávejte proto jen rozšíření, kterému důvěřujete.

## V terminálu
<!-- pages: terminal -->
Pit Crew funguje i v terminálu a z jiného počítače přes SSH: napište `pitcrew`. Rozhovory, model a rozšíření jsou stejné jako v okně. `pitcrew -c` pokračuje v posledním rozhovoru a `pitcrew "vaše otázka"` se hned na něco zeptá. Dole jsou klávesy, které můžete použít. Na samotném Pi vkládáte pomocí **Ctrl+V** nebo pravým tlačítkem myši; přes SSH klávesami vlastního terminálového programu.

Když Pit Crew žádá o povolení, stiskněte **1** pro povolení, **2** pro trvalé povolení v tomto rozhovoru nebo **3** pro odmítnutí. Přes SSH může být klíčenka zamčená: pak zadejte její heslo, obvykle to, kterým se přihlašujete. Rozšíření se přidávají v okně.

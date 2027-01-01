# Nápověda Nastavení

## Orientace
Nastavení začíná přehledem: tento Pi, co vyžaduje pozornost (třeba aktualizace nebo téměř plný disk) a jak jsou teď nastaveny síť, zvuk a vzhled. Kliknutím na řádek nastavení změníte.

![Přehled Nastavení](images/overview.png)

- **Napište, co hledáte**, do *Hledat v nastavení*, například „wifi“ nebo „heslo“. Enter otevře první výsledek. Vyhledávací pole je nad seznamem na každé stránce.
- Tyto stránky najde i Compass (**Super+Mezerník**): napište slovo tam a stránku hned otevřete.
- Kliknutím stránku otevřete. Všechny skupiny zůstanou vlevo a otevřená ukazuje své stránky.
- **Přehled** nahoře v seznamu vás vrátí na začátek.

Klávesnicí: šipky vybírají stránku, Enter otevírá, **Alt+Vlevo** jde zpět, **Ctrl+F** hledá a **F1** otevře nápovědu. Tlačítko **?** otevře nápovědu k aktuální stránce.

## Vzhled
<!-- pages: appearance -->
- **Světlý nebo tmavý**: *Automaticky* je tmavý od západu do východu slunce. Místem je město vašeho časového pásma; pásmo bez města je tmavé od 20:00 do 7:00.
- **Motiv**: barví horní lištu, Dock, okna a aplikace s ladícím pozadím.
- **Velikost textu** a **Pozadí**: krajina motivu nebo vlastní obrázek ze složky Obrázky.
- **Dock**: *Vrátit standardní aplikace* zruší úpravy. Aplikaci přidáte nebo odeberete pravým klikem v Docku.
- **Koš**: zvolte, zda se ukazuje v Docku nebo na ploše. V Souborech je vždy.

![Stránka Vzhled](images/appearance.png)

## Vlastní motivy
**Změnit barvy…** (stránka Vzhled) vytvoří motiv ze současného:

1. Začněte s **Barva motivu**: nastavte *Barva*, *Sytost* a *Světlost*, nebo napište kód jako `#B8304F`. Ostatní barvy se přizpůsobí.
2. Ještě to není ono? Klikněte na jiný bod a změňte i tu barvu. Pak se už nepřizpůsobí. *Den* a *Noc* ukazují obě krajiny.
3. Napište název a zvolte **Uložit jako můj motiv**. Objeví se vedle vestavěných a hned se použije. Pro změnu zvolte znovu *Změnit barvy…* a název ponechte.

![Změna barev motivu](images/theme-editor.png)

K čemu barvy slouží:

- **Barva motivu**: tlačítka a vybrané položky. Bílý text na ní musí být čitelný.
- **Tmavý odstín** a **Světlý odstín**: barevný text a jemné pozadí.
- **Obloha**, **Slunce** a **Kopce**: krajina ve dne. V noci, v tmavém režimu, má vlastní barvy a měsíc.

Křížek na obrázku vlastního motivu ho odstraní.

**Sdílení motivu**: *Uložit motiv do souboru* vytvoří soubor pro někoho. **Přidat motiv** takový přidá. Obsahuje jen název a barvy, takže je bezpečné ho vyzkoušet.

## Obrazovky
<!-- pages: screens -->
Zvolte **rozlišení**, **velikost textu a tlačítek** a **otočení** každé obrazovky. Se dvěma obrazovkami je přetáhněte, jak stojí, zvolte **Hlavní obrazovka** (horní lišta a Dock) nebo **Zrcadlit obrazovky**, třeba pro projektor.

Připojená obrazovka funguje hned, vedle ostatních a s vhodnou velikostí textu (★). Nastavení se pamatuje **pro tyto obrazovky**: doma, v práci a s projektorem se může lišit. Po změně se zeptá, zda je obraz v pořádku; bez odpovědi se po 15 sekundách vrátí.

**Super+P** nebo klávesa obrazovky přepíná: obrazovky vedle sebe, totéž všude, jen druhá, jen vlastní. **Uspořádat automaticky** začne znovu.

Na Raspberry Pi 4 je díky volbě **4K při 60 snímcích za sekundu** obraz na 4K obrazovce na prvním konektoru HDMI plynulejší.

## Wi-Fi a síť
<!-- pages: network -->
V části **Sítě Wi-Fi v okolí** vyberete síť: klikněte na ni a napište heslo. Zámek znamená, že je potřeba heslo; heslo *známé* sítě Pi už má. **Rychlý panel** vpravo nahoře ukazuje stejné sítě. Dále tu najdete:

- **název** Pi a **síťovou adresu** s kódem k naskenování telefonem;
- známé sítě Wi-Fi: používá se první dostupná ze seznamu; lze je zapomenout nebo se připojit ke **skryté síti**;
- **Země Wi-Fi**;
- **Wi-Fi šetří energii**: vypněte to, když Wi-Fi vypadává;
- **Pevná adresa** pro Pi jako server. Se špatnou adresou se k němu dostanete jen s obrazovkou a klávesnicí.
- **vlastní adresa** pro kabel vedoucí přímo k jinému počítači a **proxy server**, když ho vyžaduje škola nebo firma.

## VPN
<!-- pages: vpn -->
S VPN jde Pi na internet přes server poskytovatele nebo do sítě v práci či doma. Vždy jen jedna.

Stáhněte soubor od poskytovatele (WireGuard, `.conf`, nebo OpenVPN, `.ovpn`) a klikněte na **Vybrat soubor…**. Samostatné soubory certifikátů uložte do stejné složky. Po přidání klikněte na **Připojit**; štít v horní liště ukazuje, že je zapnutá. U WireGuard lze vše vyplnit i **Ručně…**.

- Příkazy v souboru se nikdy nespouštějí; Nastavení ukáže, které se vynechávají.
- Klíče a heslo se ukládají tak, že je čte jen systém. Soubor pak můžete smazat.
- Když jde veškerý provoz přes VPN, nic ji neobejde, dokud je připojena. Po výpadku jde provoz zase běžnou cestou.
- U OpenVPN volíte, zda jde přes ni vše, nebo jen provoz do sítě VPN.
- Co je zapnuto ve **Vzdáleném přístupu**, je dostupné i přes VPN. Zbytek zastaví firewall.

## Online účty
<!-- pages: accounts -->
Přihlaste se jednou a **Pošta** i **Kalendář** budou účet používat. Druh zvolte v části **Přidat účet**:

- **Google**: přihlásíte se v prohlížeči. Nastavení vaše heslo nikdy neuvidí.
- **iCloud**: pošta i kalendář najednou, s heslem pro aplikaci. Vytvořte ho na account.apple.com v části Přihlášení a zabezpečení. Heslo účtu Apple nefunguje.
- **Nextcloud**: kalendáře, s heslem aplikace z Nastavení → Zabezpečení ve vašem Nextcloudu.
- **Jiná pošta** a **Jiný kalendář**: každý poskytovatel s IMAP nebo CalDAV. Poštovní servery se najdou samy; k tomu jde do seznamu Thunderbirdu jen část za @. Nenašly se? Použijte **Servery ručně…**.

Heslo se nejdřív vyzkouší, a jen přes zabezpečené připojení. Je v klíčence tohoto Pi, ne v souboru. U účtu s obojím můžete zvolit **Používat v Poště** a **Používat v Kalendáři**.

Změnili jste heslo? Klikněte na **Nové heslo…**. Odebrání účtu ho odstraní z tohoto Pi; pošta a schůzky zůstanou u poskytovatele.

Microsoft (Outlook, Hotmail) tu není: Microsoft chce přihlášení, které Pošta nemá. Tuto poštu čtěte v prohlížeči. Kontakty a soubory účtu se nepoužívají.

## Pošta: nepřečtené zprávy a nastavení
**Ještě nepřečtená** zpráva má tučné písmo a vpředu barevný proužek. Zpráva se počítá jako přečtená, jakmile ji otevřete. Chcete-li si ji nechat na později, klikněte na ni pravým tlačítkem a zvolte **Označit jako nepřečtené**.

Nastavení je přímo v Poště: klikněte na tlačítko se třemi čárkami a pak na **Předvolby**.

- **Automaticky vybírat další zprávu** je zde vypnuté. Když je zapnuté, Pošta sama otevře nejnovější zprávu a ta se pak počítá jako přečtená.
- **Zobrazovat náhled konverzace** ukazuje v seznamu první slova každé zprávy.
- **Sledovat novou poštu při zavřené aplikaci** hlásí novou poštu i při zavřeném okně. Pošta pak běží dál a zabírá trochu paměti.
- **Účty** ve stejné nabídce obsahují váš podpis a to, kolik staré pošty se stahuje.

**Nezobrazují se ve zprávě obrázky?** Je to záměr: jejich načtením se odesílatel dozví, že zprávu čtete. Pokud mu důvěřujete, klikněte na **Zobrazit**.

## Přístup zvenčí
<!-- pages: access -->
- **SSH** a **VNC**: používejte Pi z jiného počítače, v terminálu nebo s celou plochou.
- **Sdílet složky**: otevřete složku na Macu nebo PC. Nejprve zvolte **Heslo pro sdílení** (jiné než přihlašovací), pak **Vybrat složku…** a zda ostatní smějí jen číst, nebo i měnit.

Na Macu je Pi ve Finderu v *Síti*; ve Windows napište `\\` a název Pi do adresního řádku Průzkumníka.

**VNC se už nepřipojí, nebo aplikace VNC hlásí jiné Pi?** Aplikace si možná ještě pamatuje Pi z doby před novou instalací nebo novým názvem. Odeberte tam Pi ze seznamu a připojte se k názvu na stránce **Síť**. Pokud jste nic nezměnili, varování nepřijímejte.

**Kopírování a vkládání přes VNC** funguje oběma směry, pokud vaše aplikace VNC sdílí svou schránku. Pokud nic nepřijde, hledejte v nastavení té aplikace *schránka* nebo *clipboard*. Některé starší aplikace předávají jen západoevropská písmena a žádné emoji.

![Stránka Vzdálený přístup](images/access.png)

## Brána firewall
<!-- pages: firewall -->
Na stránce *Přístup zvenčí*.

**Firewall** brání jiným počítačům v připojení. Co zapnete ve **Vzdáleném přístupu** (SSH, VNC, sdílené složky), zůstává dostupné, stejně jako tiskárny a reproduktory. Server nainstalovaný vámi dostupný není, dokud je firewall zapnutý. Máte vlastní firewall? Zůstane, jak je, a přepínač nefunguje.

## Zvuk
<!-- pages: sound -->
Zvolte výstup zvuku a mikrofon, nastavte hlasitost, vyvážení vlevo–vpravo a hlasitost každé hrající aplikace. **Zvuk upozornění** zazní při oznámení.

![Stránka Zvuk](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Přidání zařízení**: přepněte ho do režimu párování (viz návod) a klikněte vedle na **Spárovat**. Chce-li kód, dotaz se objeví vpravo nahoře.

Přidané zařízení lze připojit, odpojit, přejmenovat nebo **Zapomenout zařízení**. Pro další použití ho znovu spárujte.

## Myš a klávesnice
<!-- pages: input -->
Nastavte rychlost ukazatele a dvojkliku, přirozené posouvání (jako v telefonu) a prohození tlačítek pro leváky. U klávesnice: kdy a jak rychle se klávesa opakuje. **Rozložení klávesnice** je v *Jazyk a čas*.

Je-li **touchpad**, má vlastní rychlost a posouvání: klepnutím kliknout (dva prsty: pravý klik), klepnout a táhnout, jak kliknout pravým stiskem, ignorovat při psaní a vypnout s myší. Posouvejte dvěma prsty. Zvětšování sevřením funguje v aplikacích, které to umějí, například v prohlížeči; přepínání oken třemi nebo čtyřmi prsty nelze.

**Klávesy jasu, zvuku a médií** na klávesnici fungují samy a krátce ukážou změnu. Klávesy médií ovládají, co hraje, jako Hudbu nebo video v prohlížeči. Klávesa režimu letadlo vypíná a zapíná Wi-Fi a Bluetooth.

**Kopírování a vkládání** funguje všude stejně: vyberte text a stiskněte **Ctrl+C** pro kopírování, **Ctrl+X** pro vyjmutí a **Ctrl+V** pro vložení, nebo klikněte pravým tlačítkem a otevře se nabídka (na klávesnici: klávesa Menu nebo Shift+F10). V terminálu je to **Ctrl+Shift+C** a **Ctrl+Shift+V**. Co jste zkopírovali, zůstane i po zavření programu, ze kterého to pochází, dokud nezkopírujete něco jiného nebo se neodhlásíte. Heslo nelze z jeho pole zkopírovat a to, co kopíruje správce hesel, se neuchovává.

## Klávesové zkratky
<!-- pages: shortcuts -->
Na stránce *Myš a klávesnice*.

Klikněte na zkratku a stiskněte nové klávesy. **Esc** ruší a **Backspace** vypíná. Použijte Super, Ctrl nebo Alt s jinou klávesou. V **Spustit aplikaci** dáte aplikaci vlastní zkratku.

Užitečné: **Super+Mezerník** otevře Kompas, **Super+D** ukáže plochu, **Super+L** zamkne obrazovku.

## Tiskárny
<!-- pages: printers -->
Tiskárny v síti nebo na USB se najdou samy. Klikněte na **Přidat tiskárnu…** a pak na **Přidat** u své. Zde také vytisknete **Zkušební stránku**, zvolíte **Nastavit jako výchozí**, uvidíte inkoust a zrušíte tisk.

Není v seznamu? Zkontrolujte, zda je tiskárna zapnutá a připojená přes USB nebo do stejné sítě.

## Výchozí aplikace
<!-- pages: defaults -->
Zvolte aplikaci pro weby, poštu, hudbu, video, obrázky a text. V **Jeden typ souboru** vyberete jinou pro konkrétní typ. Soubory RTF se otevírají v LibreOffice Writer, pokud je nainstalovaný, jinak v aplikaci **Textový editor**.

Níže zvolíte, co se stane po připojení disku: oznámení, otevření v Souborech, nebo nic. Samotné disky najdete v aplikaci **Disky**: otevření, vysunutí, přejmenování a formátování.

## Oznámení
<!-- pages: notifications -->
- **Nerušit**: bez vyskakovacích oken a zvuku. Zprávy čekají v rychlém panelu vpravo nahoře.
- **Zobrazovat na zamčené obrazovce**: kdo vidí obrazovku, přečte aplikaci a název.
- **Aplikace**: vypněte oznámení aplikace. Aplikace se zde objeví po prvním oznámení.
- **Čísla v Docku**: ikona ukazuje, kolik nových oznámení aplikace má, dokud neotevřete aplikaci nebo rychlý panel. Pošta ukazuje nepřečtené e-maily podle svého posledního načtení. Čísla chybí při režimu *Nerušit* a u aplikace, která je zde vypnutá.

## Osoby
<!-- pages: users -->
Přidávejte a odebírejte osoby, měňte jména a hesla a zařazujte je do **skupin**, které dávají další práva. Před změnami správce klikne na **Odemknout pro úpravy** a zadá heslo. *Správce* může měnit vše; *běžný uživatel* Pi používá bez změny nastavení.

## Přihlášení
<!-- pages: system -->
Na stránce *Osoby*.

Změňte své **heslo** a zvolte, zda se na něj Pi ptá při startu. *Přesto chtít heslo* nastartuje sám, ale na zamčené obrazovce.

Chce Pi na chvíli použít někdo jiný? Zamkněte obrazovku a vpravo dole zvolte **Přepnout osobu**. Vaše programy zůstanou otevřené a nikdo jiný se k nim nedostane; hudba hraje dál, dokud se nepřihlásí někdo jiný. Na přihlašovací obrazovce zvolte své jméno a pokračujte tam, kde jste skončili. Před restartem nebo vypnutím Pi řekne, kdo je stále přihlášen.

Používáte **VNC**? Připojení skončí, když se přihlásí druhá osoba. Připojte se znovu s uživatelským jménem a heslem toho, kdo je na obrazovce.

## Napájení a zamykání
<!-- pages: power -->
Zvolte, po jaké době se obrazovka vypne, kdy je třeba heslo a co dělá **Tlačítko napájení**. Podržením několik sekund Pi vždy vypnete. **Super+L** zamkne hned.

Pi bez obrazovky používané přes VNC nemá co vypínat: obrazovka zůstává zapnutá, ale v zvoleném čase se zamkne.

S volbou **Po vypnutí úplně bez proudu** Pi po vypnutí nespotřebuje téměř žádnou energii. Nepoužívejte ji s přídavnou deskou, která potřebuje proud pořád.

## Přístupnost
<!-- pages: accessibility -->
Usnadňuje vidění, slyšení a psaní.

- **Zrak**: vysoký kontrast, větší text, větší ukazatel a lupa: držte **Super** (klávesa Windows) a rolujte. **Méně pohybu** vypne animace.
- **Sluch**: čtečka obrazovky Orca čte, na co se dostanete klávesou Tab a šipkami. Nainstaluje se při prvním zapnutí.
- **Psaní**: klávesnice na obrazovce; *lepivé klávesy* umožní stisknout Shift, Ctrl nebo Alt před druhou klávesou; *pomalé klávesy* počítají klávesu až po chvíli držení. S volbou **Vždy s dotykovou obrazovkou** se klávesnice objeví sama.

## O tomto Pi
<!-- pages: about -->
Model Pi, paměť a verze systému a Lychee Desktop. **Otevřít Market** vede k aktualizacím systému a aplikací.

## Jazyk a čas
<!-- pages: region -->
Zvolte **jazyk** nabídek, dat a čísel, **rozložení klávesnice**, **časové pásmo** a zemi Wi-Fi. Datum a čas se nastavují v kalendáři pod hodinami.

**Hodiny** jsou 24hodinové (14:30) nebo 12hodinové (2:30 PM) a **První den týdne** je pondělí, sobota nebo neděle. *Automaticky* se řídí jazykem. Obojí platí hned: horní lišta, kalendář, zamykací a přihlašovací obrazovka. GNOME Kalendář se řídí i 12 či 24 hodinami, týden ale začíná podle jazyka.

## Spouštění a rychlost
<!-- pages: boot -->
Pro to, co se děje při startu:

- spustit na plochu nebo do textu, s obrázkem či textem;
- **Uchovat protokoly po restartu**, abyste zjistili, proč Pi spadlo;
- **Nyní spuštěno z**: disk, ze kterého Pi právě běží;
- **Zkusit nejdřív**: zda Pi nejprve zkouší kartu SD, SSD nebo USB disk;
- aktualizovat **zavaděč**;
- rychlejší procesor (jen s dobrým chlazením) a další hardware: zvuková karta, infračervený přijímač nebo modul hodin.

Většina změn se projeví po restartu.

## Výkon
<!-- pages: performance -->
Na stránce *Spouštění a rychlost*.

Sledujte teplotu, na Pi 5 dejte zařízením USB víc proudu (jen s oficiálním zdrojem 27 W nebo 5 A) nebo nastavte ventilátor skříně.

**Zapomínat změny po restartu** vrací Pi po každém restartu, například ve třídě. Vše uložené potom se ztratí, i dokumenty a fotky. Soubory na USB zůstanou. Vypnete to na stejné stránce; je nutný restart.

## Pokročilé
<!-- pages: advanced risky -->
Co potřebuje jen málokdo. Když nevíte, co nastavení dělá, nechte ho být.

První část je neškodná: přihlášení přes sériový kabel, názvy síťových adaptérů, spuštění nebo instalace přes síť a stará televize. **Spuštění ze sítě** se uplatní, jen když na žádném disku není systém.

V části **Může uškodit** vás chyba může stát celý systém, proto každé nastavení říká, co se může pokazit, a ptá se ještě jednou. Nejdřív zálohujte.

- **Obnovit zavaděč** pomůže, když se Pi po změně zavaděče špatně spouští.
- **Testovací verze (beta)** přinášejí nedokončené aktualizace. Ke starým verzím se nedá jednoduše vrátit.
- **Správce bez hesla** dovolí každému programu měnit celé Pi. Zapnutí vyžaduje heslo, vypnutí ne.

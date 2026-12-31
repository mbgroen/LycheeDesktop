# Nápověda k aplikaci Disky

## Co vidíte
<!-- pages: drives -->
Vlevo jsou disky tohoto Pi. **Připojené disky** jsou USB disky, klíčenky a paměťové karty, které můžete vyjmout nebo formátovat. **V tomto Pi** jsou disky vestavěné nebo používané systémem. Vestavěný disk, který systém nepoužívá, lze také otevřít, přejmenovat a formátovat; můžete být požádáni o heslo a nelze ho vysunout. Disk, který systém používá, si můžete jen prohlížet.

Vpravo nahoře vidíte volné místo a tlačítka **Otevřít**, **Přejmenovat…**, **Vysunout**, **Zkontrolovat** a **Formátovat…**. Když je na disku víc částí, má každá svůj řádek. **Podrobnosti** ukazuje technické věci: model, zařízení, souborový systém, složku a rozdělení disku.

- **Otevřít** ukáže soubory.
- **Vysunout** zapíše poslední soubory, abyste mohli disk bezpečně vyjmout. Vždy to udělejte jako první.
- **Znovu připojit** vrátí disk, který jste vysunuli a který je stále v Pi.
- Šifrovaný disk se otevírá heslem: zvolte **Otevřít…**.

## Změna názvu
**Přejmenovat…** dá disku jiný název. Soubory zůstanou. Disk se na chvíli zavře, takže nejprve zavřete soubory, které jsou na něm otevřené.

Název může mít 11 znaků u FAT32 a exFAT, a 16 u ext4; u FAT32 je vždy velkými písmeny.

## Kontrola a oprava
**Zkontrolovat** hledá na disku chyby, například když soubory už nejdou otevřít nebo když byl disk vyjmut bez vysunutí. Na disku se nic nemění. Na chvíli se zavře, takže nejprve zavřete soubory, které jsou na něm otevřené. U velkého disku to může trvat mnoho minut.

Pokud se najdou chyby, můžete zvolit **Opravit…**. To už disk mění a poškozené soubory se mohou ztratit: pokud soubory ještě jdou otevřít, nejprve je zkopírujte na jiný disk.

- **exFAT**, **FAT32** a **ext4** lze zkontrolovat i opravit.
- **NTFS** patří k Windows: správně ho umí zkontrolovat jen Windows.

## Formátování
**Formátovat…** disk vyprázdní a připraví k použití. **Smaže to vše na celém disku** a nelze to vrátit, proto nejprve zkontrolujte značku, velikost a názvy.

- **exFAT** funguje ve Windows, na Macu i v Linuxu: nejlepší volba pro většinu disků.
- **FAT32** funguje i na starých zařízeních, ale ne se soubory většími než 4 GB.
- **ext4** je jen pro Linux: nejlepší pro disk, který zůstává připojený k tomuto Pi.

## Disk s heslem
Při formátování zapněte **Zašifrovat heslem**. Co na disk uložíte, pak bez hesla nikdo nepřečte, ani když disk ztratíte. **Pokud heslo zapomenete, soubory jsou ztracené**: nikdo ho neobnoví.

Po připojení disku zvolte **Otevřít…** a zadejte heslo. **Zamknout** ho zase zavře, stejně jako vysunutí.

- Takový disk používá ext4 a otevře se jen v Linuxu, jako na tomto Pi, ne ve Windows ani na Macu.
- Otevření potřebuje až 1 GB paměti. Na Pi s malou pamětí se nemusí podařit otevřít disk vytvořený na větším Pi.

## Zápis obrazu na kartu
**Zapsat obraz…** zapíše obraz na kartu nebo klíčenku, například stažený systém pro Raspberry Pi. **Smaže to vše na celém disku**. Aplikace nejprve zjistí, zda je soubor v pořádku a vejde se, a teprve pak se zeptá. Zadáte heslo a po zápisu se vše znovu přečte a porovná.

Když zápis zastavíte, disk nelze používat, dokud znovu nezapíšete obraz nebo ho nenaformátujete.

- Funguje to s .img a .iso, i zabalenými jako .xz, .zst, .gz, .bz2 nebo .zip.
- Chcete předem nastavit název, heslo nebo Wi-Fi? To umí Raspberry Pi Imager.

## Rozdělení disku na oddíly
Oddíl je část disku, která se chová jako samostatný disk. Vyberte disk: obrázek ukazuje všechny jeho oddíly a prázdné místo, od začátku do konce. Klikněte na blok; pod ním je, co s ním můžete dělat. Co platí pro celý disk, je pod **Celý disk**.

- **Nový oddíl…** vytvoří oddíl ve volném místě. Ostatní zůstanou, jak jsou.
- **Odstranit…** po dotazu smaže jeden oddíl se vším, co na něm je.
- **Změnit velikost…** zvětší nebo zmenší oddíl ext4; vaše soubory zůstanou. Zvětšit ho lze, jen když je hned za ním volné místo. Důležité soubory nejprve zkopírujte na jiný disk.

Velikost oddílů exFAT, FAT32, NTFS a šifrovaných oddílů Pi změnit neumí. Zkopírujte soubory, odstraňte oddíl a vytvořte nový.

## Stav disku
Mnoho disků se hlídá samo (SMART). Když disk něco hlásí, uvidíte to v části **Podrobnosti** u položky **Stav disku**. Pokud hlásí, že se může brzy porouchat, je to vidět nahoře: hned zkopírujte soubory na jiný disk, například aplikací Záloha. Flash disky, paměťové karty a některé USB boxy nic nehlásí; pak tento řádek chybí.

## Po připojení disku
Oznámení, hned otevřít složku, nebo nic: to zvolíte v Nastavení na stránce **Výchozí aplikace**. Tlačítko **Po připojení disku…** vlevo dole vás tam zavede.

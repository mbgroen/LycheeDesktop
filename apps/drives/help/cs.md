# Nápověda k aplikaci Disky

## Co vidíte
<!-- pages: drives -->
Vlevo jsou disky tohoto počítače. **Připojené disky** jsou USB disky, klíčenky a paměťové karty, které můžete vyjmout nebo formátovat. **V tomto počítači** jsou disky vestavěné nebo používané systémem. Vestavěný disk, který systém nepoužívá, lze také otevřít, přejmenovat a formátovat; můžete být požádáni o heslo a nelze ho vysunout. Disk, který systém používá, si můžete jen prohlížet.

Vpravo vidíte, jak je vybraný disk rozdělen, a u každé části její název, volné místo a druh systému souborů.

- **Otevřít** ukáže soubory.
- **Vysunout** zapíše poslední soubory, abyste mohli disk bezpečně vyjmout. Vždy to udělejte jako první.
- Šifrovaný disk se otevírá v Souborech, s heslem.

## Změna názvu
**Přejmenovat…** dá disku jiný název. Soubory zůstanou. Disk se na chvíli zavře, takže nejprve zavřete soubory, které jsou na něm otevřené.

Název může mít 11 znaků u FAT32 a exFAT, a 16 u ext4; u FAT32 je vždy velkými písmeny.

## Formátování
**Formátovat…** disk vyprázdní a připraví k použití. **Smaže to vše na celém disku** a nelze to vrátit, proto nejprve zkontrolujte značku, velikost a názvy.

- **exFAT** funguje ve Windows, na Macu i v Linuxu: nejlepší volba pro většinu disků.
- **FAT32** funguje i na starých zařízeních, ale ne se soubory většími než 4 GB.
- **ext4** je jen pro Linux: nejlepší pro disk, který zůstává připojený k tomuto počítači.

## Stav disku
Mnoho disků se samo hlídá (SMART). Co hlásí, vidíte pod **Stav disku**. Hlásí-li disk, že může brzy selhat, hned zkopírujte soubory na jiný, například aplikací Záloha. Flash disky, karty a některé USB krabičky nehlásí nic; pak tam tento řádek není.

## Po připojení disku
Oznámení, hned otevřít složku, nebo nic: to zvolíte v Nastavení na stránce **Výchozí aplikace**. Tlačítko **Po připojení disku…** vlevo dole vás tam zavede.

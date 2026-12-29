# Nápověda k Záloze

## Moje soubory
<!-- pages: home -->
Jsou to vaše dokumenty, obrázky, hudba a nastavení aplikací (domovská složka). Připojte USB flash disk nebo disk, klikněte na něj v části **Krok 1: vyberte disk** a pak na **Zálohovat nyní**. Záloha se uloží do složky *Lychee backup*; ostatní na disku zůstane. **Vybrat jiný disk…** vybere jiný disk.

- Smazané soubory zmizí i ze zálohy. Dočasné soubory a koš se přeskočí.
- **Obnovit…** vrátí soubory. Novější v Pi zůstanou a nic se nesmaže.
- Než disk vyjmete, klikněte na **Vysunout**.
- Lze vybrat i druhý, vestavěný disk. Pozor: když se Pi porouchá nebo ho někdo ukradne, přijdete i o tuto zálohu.

## Celé Pi
<!-- pages: system -->
Zkopíruje vše na jiný disk, ze kterého lze Pi spustit: systém, vaše aplikace a soubory všech lidí. Hodí se pro přechod na větší nebo rychlejší disk nebo jako rezerva.

- Vyberte disk. Výrobce, velikost a současný obsah pomohou vybrat ten správný. **Vše na něm se smaže**, proto je třeba zadat heslo.
- Disk, který je příliš malý nebo který systém používá, nelze vybrat.
- Během kopírování můžete pracovat. Pokud ho zastavíte, z disku nepůjde startovat.
- Kopie může být na SSD, USB disku nebo paměťové kartě. V Nastavení → Spouštění a rychlost zvolíte, co zkusí nejdřív.
- Starý i nový disk mohou zůstat připojené současně.

## Jedno Pi, nebo dva
- **Toto Pi**: kopie je úplně stejná, i název, klíče SSH a připojení VPN. To je správné při výměně disku nebo jako rezerva. Nepoužívejte obě najednou.
- **Druhé Pi**: kopie dostane novou identitu v síti a nové klíče SSH. Připojení VPN zůstanou, ale nespouštějí se sama, protože klíč často funguje jen pro jedno Pi najednou. Druhému Pi dejte jiný název v Nastavení → Wi-Fi a síť.

Firewall je v obou stejný. Pokud Pi při každém restartu zapomíná změny (Nastavení → Spouštění a rychlost), před kopírováním to vypněte.

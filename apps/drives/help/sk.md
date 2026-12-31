# Pomocník Diskov

## Čo vidíte
<!-- pages: drives -->
Vľavo sú disky tohto Pi. **Pripojené disky** sú USB disky, kľúče a pamäťové karty, ktoré môžete vybrať alebo formátovať. **V tomto Pi** sú disky vstavané alebo používané systémom. Vstavaný disk, ktorý systém nepoužíva, sa dá tiež otvoriť, premenovať a formátovať; môže sa pýtať heslo a nedá sa vysunúť. Disk, ktorý používa systém, si môžete len prezrieť.

Vpravo hore vidíte voľné miesto s tlačidlami **Otvoriť**, **Premenovať…**, **Vysunúť**, **Skontrolovať** a **Formátovať…**. Ak je na disku viac vecí, každá časť má vlastný riadok. **Podrobnosti** ukážu technické údaje: model, zariadenie, súborový systém, priečinok a rozdelenie disku.

- **Otvoriť** ukáže súbory.
- **Vysunúť** zapíše posledné súbory a disk sa dá bezpečne vybrať. Vždy to urobte najprv.
- **Znova pripojiť** vráti disk, ktorý ste vysunuli a ktorý je stále v Pi.
- Šifrovaný disk sa otvára heslom: vyberte **Otvoriť…**.

## Zmena názvu
**Premenovať…** dá disku iný názov. Súbory na ňom ostanú. Disk sa na chvíľu zavrie, preto najprv zavrite súbory, ktoré sú na ňom otvorené.

Názov môže mať pri FAT32 a exFAT 11 znakov a pri ext4 16; pri FAT32 je vždy veľkými písmenami.

## Kontrola a oprava
**Skontrolovať** hľadá chyby na disku, napríklad keď sa súbory už neotvárajú alebo keď sa disk vybral bez vysunutia. Na disku sa nič nemení. Na chvíľu sa zavrie, preto najprv zavrite súbory, ktoré sú na ňom otvorené. Pri veľkom disku to môže trvať veľa minút.

Ak sú na ňom chyby, môžete zvoliť **Opraviť…**. To už disk mení a poškodené súbory sa môžu stratiť: ak sa súbory ešte dajú otvoriť, najprv ich skopírujte na iný disk.

- **exFAT**, **FAT32** a **ext4** sa dajú skontrolovať aj opraviť.
- **NTFS** patrí systému Windows: poriadne ho skontroluje len Windows.

## Formátovanie
**Formátovať…** disk vyprázdni a pripraví na použitie. **Vymaže sa všetko na celom disku** a nedá sa to vrátiť, preto najprv skontrolujte výrobcu, veľkosť a názvy na ňom.

- **exFAT** funguje vo Windows, na Macu aj v Linuxe: najlepšia voľba pre väčšinu diskov.
- **FAT32** funguje aj na starých zariadeniach, ale nie so súbormi väčšími ako 4 GB.
- **ext4** je len pre Linux: najlepší pre disk, ktorý ostáva pripojený k tomuto Pi.

## Disk s heslom
Pri formátovaní zapnite **Zašifrovať heslom**. Bez hesla potom nikto neprečíta, čo na ňom máte, ani keď ho stratíte. **Ak heslo zabudnete, súbory sú stratené**: nikto ho nedokáže obnoviť.

Po pripojení disku vyberte **Otvoriť…** a napíšte heslo. **Zamknúť** ho znova zavrie, rovnako ako vysunutie.

- Takýto disk používa ext4 a otvorí sa len v Linuxe, napríklad na tomto Pi, nie vo Windows ani na Macu.
- Otvorenie zaberie až 1 GB pamäte. Na Pi s malou pamäťou sa disk pripravený na väčšom Pi nemusí otvoriť.

## Zápis obrazu na kartu
**Zapísať obraz…** prenesie obraz na kartu alebo kľúč, napríklad stiahnutý systém pre Raspberry Pi. **Vymaže sa všetko na celom disku**. Disky najprv zistia, či je súbor v poriadku a či sa zmestí, a až potom sa spýtajú. Zadáte heslo a po zápise sa všetko znova prečíta a porovná.

Ak zápis zastavíte v polovici, disk sa nedá použiť, kým obraz nezapíšete znova alebo disk nenaformátujete.

- Funguje so súbormi .img a .iso, aj zabalenými ako .xz, .zst, .gz, .bz2 alebo .zip.
- Chcete vopred nastaviť meno, heslo alebo Wi-Fi? To dokáže Raspberry Pi Imager.

## Rozdelenie disku na oddiely
Oddiel je časť disku, ktorá sa správa ako samostatný disk. Vyberte disk: obrázok ukazuje všetky jeho oddiely a prázdne miesto, od začiatku do konca. Kliknite na blok; pod ním je, čo s ním môžete robiť. Čo platí pre celý disk, je pod **Celý disk**.

- **Nový oddiel…** vytvorí oddiel vo voľnom mieste. Ostatné ostanú, ako sú.
- **Odstrániť…** po otázke vymaže jeden oddiel so všetkým, čo na ňom je.
- **Zmeniť veľkosť…** zväčší alebo zmenší oddiel ext4; vaše súbory ostanú. Zväčšiť sa dá, len keď je hneď za ním voľné miesto. Dôležité súbory najprv skopírujte na iný disk.

Veľkosť oddielov exFAT, FAT32, NTFS a šifrovaných oddielov Pi zmeniť nevie. Vtedy skopírujte súbory, odstráňte oddiel a vytvorte nový.

## Stav disku
Mnohé disky sa samy sledujú (SMART). Ak disk niečo hlási, uvidíte to v časti **Podrobnosti** pri položke **Stav**. Ak hlási, že sa môže čoskoro pokaziť, ukáže sa to hore: hneď skopírujte súbory na iný disk, napríklad aplikáciou Záloha. Kľúče, pamäťové karty a niektoré USB puzdrá nehlásia nič; vtedy tam taký riadok nie je.

## Keď pripojíte disk
Upozornenie, okamžité otvorenie priečinka alebo nič: vyberiete v Nastaveniach na stránke **Predvolené aplikácie**. Dostanete sa tam tlačidlom **Keď pripojíte disk…** vľavo dole.

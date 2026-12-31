# Pomocník Diskov

## Čo vidíte
<!-- pages: drives -->
Vľavo sú disky tohto Pi. **Pripojené disky** sú USB disky, kľúče a pamäťové karty, ktoré môžete vybrať alebo formátovať. **V tomto Pi** sú disky vstavané alebo používané systémom. Vstavaný disk, ktorý systém nepoužíva, sa dá tiež otvoriť, premenovať a formátovať; môže sa pýtať heslo a nedá sa vysunúť. Disk, ktorý používa systém, si môžete len prezrieť.

Vpravo hore vidíte voľné miesto s tlačidlami **Otvoriť**, **Premenovať…**, **Vysunúť**, **Skontrolovať** a **Formátovať…**. Ak je na disku viac vecí, každá časť má vlastný riadok. **Podrobnosti** ukážu technické údaje: model, zariadenie, súborový systém, priečinok a rozdelenie disku.

- **Otvoriť** ukáže súbory.
- **Vysunúť** zapíše posledné súbory a disk sa dá bezpečne vybrať. Vždy to urobte najprv.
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

## Stav disku
Mnohé disky sa samy sledujú (SMART). Ak disk niečo hlási, uvidíte to v časti **Podrobnosti** pri položke **Stav**. Ak hlási, že sa môže čoskoro pokaziť, ukáže sa to hore: hneď skopírujte súbory na iný disk, napríklad aplikáciou Záloha. Kľúče, pamäťové karty a niektoré USB puzdrá nehlásia nič; vtedy tam taký riadok nie je.

## Keď pripojíte disk
Upozornenie, okamžité otvorenie priečinka alebo nič: vyberiete v Nastaveniach na stránke **Predvolené aplikácie**. Dostanete sa tam tlačidlom **Keď pripojíte disk…** vľavo dole.

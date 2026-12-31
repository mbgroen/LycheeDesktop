# A Meghajtók súgója

## Amit lát
<!-- pages: drives -->
Bal oldalon a Pi lemezei vannak. A **Csatlakoztatott meghajtók** azok az USB-meghajtók, pendrive-ok és memóriakártyák, amelyeket kihúzhat vagy formázhat. Az **Ebben a Piben** alatt a beépített vagy a rendszer által használt lemezek vannak. A rendszer által nem használt beépített lemezt is megnyithatja, átnevezheti és formázhatja; lehet, hogy kéri a jelszavát, és nem adható ki. A rendszer által használt lemezt csak megnézni lehet.

Jobbra fent látja, mennyi a szabad hely, a **Megnyitás**, **Átnevezés…**, **Kiadás**, **Ellenőrzés** és **Formázás…** gombokkal. Ha egy meghajtón több dolog van, mindegyik rész külön sorban szerepel. A **Részletek** a műszaki adatokat mutatja: a típust, az eszközt, a fájlrendszert, a mappát és a lemez felosztását.

- A **Megnyitás** megmutatja a fájlokat.
- A **Kiadás** kiírja az utolsó fájlokat, és a meghajtó biztonságosan kihúzható. Mindig ezt tegye először.
- Az **Újracsatlakoztatás** visszahoz egy kiadott meghajtót, amely még a Pi-ben van.
- A titkosított meghajtó a jelszavával nyílik meg: válassza a **Megnyitás…** lehetőséget.

## A név módosítása
Az **Átnevezés…** más nevet ad a meghajtónak. A fájlok megmaradnak. A meghajtó egy pillanatra bezáródik, ezért előbb zárja be a rajta megnyitott fájlokat.

A név FAT32 és exFAT esetén 11, ext4 esetén 16 karakter lehet; FAT32-nél mindig nagybetűs.

## Ellenőrzés és javítás
Az **Ellenőrzés** hibákat keres a meghajtón, például ha fájlok már nem nyílnak meg, vagy ha a meghajtót kiadás nélkül vették ki. A meghajtón semmi nem változik. Egy időre bezáródik, ezért előbb zárja be a rajta megnyitott fájlokat. Egy nagy meghajtónál ez sok percig tarthat.

Ha vannak hibák, választhatja a **Javítás…** lehetőséget. Ez már megváltoztatja a meghajtót, és a sérült fájlok elveszhetnek: előbb másolja a fájljait egy másik meghajtóra, ha még meg tudja nyitni őket.

- Az **exFAT**, a **FAT32** és az **ext4** ellenőrizhető és javítható.
- Az **NTFS** a Windowsé: csak a Windows tudja rendesen ellenőrizni.

## Formázás
A **Formázás…** üressé és használatra késszé teszi a meghajtót. **Ez a teljes meghajtón mindent töröl**, és nem vonható vissza, ezért előbb ellenőrizze a gyártót, a méretet és a neveket.

- Az **exFAT** Windowson, Macen és Linuxon is működik: a legtöbb meghajtóhoz a legjobb.
- A **FAT32** régi eszközökön is működik, de 4 GB-nál nagyobb fájlokkal nem.
- Az **ext4** csak Linuxhoz való: ehhez a Pihez állandóan csatlakoztatott meghajtóhoz a legjobb.

## Jelszavas meghajtó
Formázáskor kapcsolja be a **Titkosítás jelszóval** lehetőséget. Ekkor a jelszó nélkül senki sem olvashatja el, amit rajta tárol, akkor sem, ha elveszíti. **Ha elfelejti a jelszót, a fájljai elvesznek**: senki sem tudja visszaállítani.

A meghajtó csatlakoztatása után válassza a **Megnyitás…** lehetőséget, és írja be a jelszót. A **Zárolás** újra lezárja, és a kiadás is.

- Az ilyen meghajtó ext4-et használ, és csak Linuxon nyílik meg, például ezen a Pi-n, Windowson vagy Macen nem.
- A megnyitáshoz akár 1 GB memória is kell. Kevés memóriájú Pi-n lehet, hogy a nagyobb Pi-n készített meghajtó nem nyílik meg.

## Lemezkép kiírása kártyára
A **Lemezkép kiírása…** egy lemezképet tesz kártyára vagy pendrive-ra, például egy letöltött Raspberry Pi-rendszert. **Ez az egész meghajtón mindent töröl**. A Lemezek előbb megnézi, hogy a fájl ép-e és elfér-e, és csak utána kérdez. Beírja a jelszavát, az írás után pedig mindent újra beolvas és összehasonlít.

Ha félúton leállítja, a meghajtó nem használható, amíg újra ki nem írja a lemezképet, vagy meg nem formázza.

- .img és .iso fájlokkal működik, .xz, .zst, .gz, .bz2 vagy .zip tömörítésben is.
- Előre szeretne nevet, jelszót vagy Wi-Fit beállítani? Erre a Raspberry Pi Imager képes.

## Meghajtó felosztása partíciókra
A partíció a meghajtó egy része, amely önálló meghajtóként működik. Válasszon egy meghajtót: az ábra az összes partícióját és az üres helyet mutatja, az elejétől a végéig. Kattintson egy blokkra; alatta látható, mit tehet vele. Ami az egész meghajtóra vonatkozik, a **Teljes meghajtó** alatt van.

- Az **Új partíció…** üres helyen hoz létre egyet. A többi változatlan marad.
- Az **Eltávolítás…** kérdés után töröl egy partíciót mindennel, ami rajta van.
- A **Méret módosítása…** egy ext4 partíciót nagyobbá vagy kisebbé tesz; a fájljai megmaradnak. Csak akkor nőhet, ha közvetlenül mögötte üres hely van. A fontos fájlokat előbb másolja egy másik meghajtóra.

Az exFAT, FAT32, NTFS és titkosított partíciók méretét a Pi nem tudja módosítani. Ilyenkor másolja ki a fájlokat, távolítsa el a partíciót, és hozzon létre újat.

## A lemez állapota
Sok lemez figyeli saját magát (SMART). Ha a lemez jelez valamit, a **Részletek** alatt látja, az **Állapot** után. Ha azt jelzi, hogy hamarosan meghibásodhat, az fent jelenik meg: azonnal másolja át a fájljait másik lemezre, például a Biztonsági mentés alkalmazással. A pendrive-ok, memóriakártyák és egyes USB-házak semmit sem jeleznek; ilyenkor nincs ilyen sor.

## Meghajtó csatlakoztatásakor
Értesítés, a mappa azonnali megnyitása vagy semmi: ezt a Beállításokban, az **Alapalkalmazások** oldalon választhatja ki. A bal alsó **Meghajtó csatlakoztatásakor…** gomb odaviszi.

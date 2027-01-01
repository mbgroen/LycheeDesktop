# A Piactér súgója

## Alkalmazások keresése és telepítése
<!-- pages: picks all internet office graphics media education programming games tools -->
A Piactérről szerezhet szoftvert a Pire. Az **Ajánlott** jó alkalmazások rövid listája; a bal oldali csoportok a többit mutatják, az *Alkalmazás keresése…* pedig név vagy funkció szerint talál alkalmazást.

![A Piactér az ajánlott alkalmazásokkal](images/recommended.png)

Kattintson egy alkalmazásra, hogy olvasson róla, majd **Telepítés**. A **Megnyitás** elindítja a telepített alkalmazást. A telepítéshez internetkapcsolat kell.

Az **Ajánlott** tetején **A hét alkalmazása** látható: minden héten más. A kártya gombja rögtön telepíti vagy megnyitja az alkalmazást.

Rögtön választhatja a következő alkalmazást: a Piactér mindent egymás után végez el. Amelyik még nem került sorra, azon a **Várakozik** felirat áll; kattintson rá, ha ki szeretné venni. Az alsó sor megmondja, mi folyik éppen és hány várakozik; kattintásra megnyílik a lista a **Telepítve** oldal tetején. A Piacteret bezárhatja: a munka folytatódik, és értesítés érkezik, amikor minden elkészült. Ha valamelyik nem sikerül, a többi folytatódik, és az ok az adott alkalmazásnál olvasható. Az eltávolítás és a frissítés is a sorba kerül; a fájlból telepített csomag a jelszavát kéri, és akkor kezdődhet, amikor a sor elkészült.

## Alkalmazás eltávolítása
<!-- pages: installed lychee -->
A **Telepítve** alatt a Piactérrel hozzáadott alkalmazások vannak, a fájlból telepítettek is. Nyisson meg egyet, kattintson az **Eltávolítás** gombra, majd a **Biztosan törli?** gombbal erősítse meg. Mindegyiknél látható, honnan származik: egy szoftverforrásból, például a Debianból vagy a Raspberry Pitől, vagy egy fájlból.

**A Lychee-től** alatt a Lychee Desktop azon saját alkalmazásai vannak, amelyek nélkülözhetők: Fényképek, Zene, Camera Studio, Pi Lab és Pit Crew. Ha eltávolított egyet, vagy kikapcsolta az első beállításkor, itt telepítheti újra. Ehhez internetkapcsolat kell. A saját fájljai megmaradnak.

## Csomag telepítése fájlból
<!-- pages: file -->
Egyes készítők **.deb** végű fájlként kínálják az alkalmazásukat. Kattintson rá duplán a Fájlokban, vagy a Piactérben válassza a **Fájlból**, majd a **Fájl választása…** lehetőséget.

A Piactér először megmutatja, mi van benne: a nevet, a verziót, a készítőt, és mi települ vagy törlődik még. Ezután írja be a jelszavát, és kattintson a **Telepítés** gombra.

- Egy csomag bármit módosíthat a Pin, és a Debian és a Lychee nem ellenőrizte. Csak megbízható készítőtől telepítsen csomagot.
- Webhelyen az **arm64** fájlt válassza. Az **amd64** fájl hagyományos PC-hez való.
- Eltávolítás: nyissa meg a **Telepítve** alatt, vagy válassza ki újra a fájlt. A menüben nem szereplő csomag is ott van, a saját nevén.

## A Flathub alkalmazásai
A **Flathub** alkalmazások nagy gyűjteménye, sok közvetlenül a készítőtől jön, és újabb, mint a Debiané. Kapcsolja be **A Flathub alkalmazásainak megjelenítése** lehetőséget, és a többi között látja őket, a kártyán a *Flathub* szóval és a méretükkel. Amíg ezt nem teszi meg, és nem telepít onnan semmit, semmi sem töltődik le.

- A kapcsoló itt van: **Szoftverforrások**; ez akkor látszik, ha a(z) **Haladó** be van kapcsolva.
- Ha egy alkalmazás a Debianban és a Flathubon is megvan, csak egyszer szerepel. Nyissa meg, és válasszon itt: **Melyik változat**. Alapból a Debiané van kiválasztva, amely gyakran kisebb; a Flathubé gyakran újabb. A kettőnek nincsenek közös beállításai.
- Az első alkalmazás a Flathub alkalmazásainak közös részeit is magával hozza, gyakran 1 GB-ot. A Piactér előre megmondja, mennyi ez, és van-e hozzá hely.
- Nyisson meg egy alkalmazást, és látja, ellenőrizte-e a Flathub, ki készítette, és mit használhat, például a fájljait vagy az internetet.
- Az alkalmazások csak az Önéi, a Pi többi használójáé nem, és nem kérnek jelszót.
- Ha eltávolít egyet, a beállításai megmaradnak, hacsak nem dönt másképp. A másnak nem kellő közös részek is eltávolíthatók.

## 3D-nyomtatás az OrcaSlicerrel
Az **OrcaSlicer** olyan fájlt készít egy 3D-modellből, amelyet a nyomtatója megért. A Flathubról jön, ezért csak akkor találja meg, ha **A Flathub alkalmazásainak megjelenítése** be van kapcsolva; ekkor az ajánlott alkalmazások között is ott van. A gombok neve itt angolul szerepel.

1. Először SSL-tanúsítványokról kérdez: válassza a **Yes** lehetőséget. Ezután válassza ki a régióját, a nyomtatóját (például *Bambu Lab*) és a filamentjét. A *Bambu Network plug-in* nem szükséges.
2. A Fájlokban kattintson duplán egy STL-, 3MF- vagy STEP-fájlra, majd kattintson a **Slice plate** gombra.
3. Kattintson a **Print plate** melletti nyílra, válassza az **Export plate sliced file** lehetőséget, és kattintson a gombra. Mentse a fájlt USB-meghajtóra. Dugja be a nyomtatóba, és válassza ki a fájlt annak képernyőjén.

- A Bambu Lab nyomtatói FAT32 vagy exFAT formátumú meghajtót olvasnak. A Meghajtók alkalmazással így formázhatja.
- Pi-ről közvetlenül Bambu Lab nyomtatóra küldeni nem lehet: a Bambu Lab ehhez a Bambu Connectet kéri, amely Linuxra még nincs (2027. január). Használja az USB-meghajtót, vagy nyissa meg a fájlt egy számítógépen a Bambu Studióval.

## Frissítések
<!-- pages: updates -->
Minden frissíthető dolog egy helyen van: az alkalmazások, a rendszer, a Lychee Desktop és a **rendszerbetöltő** (a Pi saját indítóprogramja).

![A Frissítések oldal](images/updates.png)

- Az **Összes frissítése** mindent telepít.
- A **Frissítések automatikus telepítése** naponta a háttérben végzi el. A rendszerbetöltő csak az *Összes frissítése* gombbal frissül.
- Néha a Piactér a befejezéshez kéri, hogy **indítsa újra a Pit**.
- Ha a Pi minden újraindításkor elfelejti a változásokat (Beállítások → Indítás és sebesség), a frissítések várnak, amíg ezt ki nem kapcsolja.

## Minden csomag
<!-- pages: packages -->
Akinek szüksége van rá: kapcsolja be balra lent a **Haladó** módot, hogy minden csomagban kereshessen, a nem alkalmazás jellegűekben is, például programkönyvtárakban és terminálos eszközökben. A mindennapi használathoz nem kell.

## Szoftverforrások
<!-- pages: sources -->
Szintén a **Haladó** alatt a **Szoftverforrások** mutatja, honnan jönnek a szoftverek és frissítések. A Lychee-nek szükségesek mellett **Szükséges** áll; a többit kikapcsolhatja.

A Debian és a Raspberry Pi melletti **Beállítások** ezeknek a forrásoknak a részeit kapcsolja be vagy ki: kiegészítő szoftverek, köztes frissítések, tesztfrissítések és forráskód. Mindegyiknél le van írva, mire való. Ha a **Forráskód** be van kapcsolva, a Terminálban az `apt source név` parancs letölti egy csomag forráskódját. Ami minden Pinek kell, mindig be van kapcsolva.

Egyes készítőknek saját forrásuk van, így az alkalmazásuk frissítéseket is kap:

1. Keresse meg a készítő webhelyén, hogyan telepíthető **Debianra**, és másolja ki a terminálba szánt sorokat.
2. Válassza a **Forrás hozzáadása…** lehetőséget, illessze be őket, és kattintson az **Ellenőrzés** gombra. A Piactér csak elolvassa, semmit nem futtat.
3. A Piactér megmutatja, kié a forrás, és hány csomag van benne. Írja be a jelszavát, és kattintson a **Hozzáadás** gombra. Ezután telepítse az alkalmazást a neve alapján.

- Aki egy forrást üzemeltet, bármit módosíthat a Pin, a későbbi frissítésekkel is. Csak megbízható készítők forrását adja hozzá.
- Az **Eltávolítás** eltávolítja az itt hozzáadott forrást. Amit onnan telepített, megmarad, de nem kap több frissítést.

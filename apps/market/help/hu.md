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

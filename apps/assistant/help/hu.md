# A Pit Crew súgója

## Kérdezés
<!-- pages: chat -->
Írja be a kérdését alul, és nyomja meg az Entert; a Shift+Enter új sort kezd. A válasz írás közben jelenik meg, a **Leállítás** gomb megszakítja. Bal oldalon vannak a beszélgetései. Az **Új beszélgetés** (Ctrl+N) üreset kezd; a kuka töröl egyet, de a mappájában lévő fájlok megmaradnak.

## Fájlok és képek hozzáadása
<!-- pages: chat -->
Kattintson a gemkapocsra, húzzon fájlokat a beszélgetésre, vagy illesszen be egy másolt képet. A kérdése fölött látja őket, és a kereszttel veheti ki. A Pit Crew csak ezeknek a fájloknak a másolatát kapja meg, a mappájukat nem, és nem módosíthatja őket. Amit hozzáad, a modell szolgáltatójához kerül. Ha törli a beszélgetést, a másolatok is eltűnnek.

## Engedélyezés
<!-- pages: chat -->
A Pit Crew fájlokat hozhat létre és módosíthat a mappájában, és parancsokat futtathat ott. Előbb megkérdezi, és pontosan megmutatja, mit akar tenni.

- **Engedélyezés**: csak most az egyszer.
- **Ennek engedélyezése mindig ebben a beszélgetésben**: itt nem kérdezi meg többet, amíg a **Kérdezzen újra** gombra nem kattint.
- **Elutasítás**: nem történik meg.

Ha bizonytalan, utasítsa el, és kérdezze meg a Pit Crew-t, mire való.

## Egy beszélgetés lehetőségei
<!-- pages: options -->
A **Lehetőségek** gombbal választhatja ki, mi érvényes erre a beszélgetésre. Egy új beszélgetés ismét a szokásosakkal kezdődik.

- **Modell**: ennek a beszélgetésnek a modellje. Nem minden modell tud képeket megnézni.
- **Internet**: **Ki**: a beszélgetésben semmi sem használhatja. **Csak bővítmények**: a szokásos; magának a Pit Crew-nak nincs internete. **Be**: a parancsok is használhatják, és elküldhetik, amit a Pit Crew olvashat. Ezért nézze meg jól, mit kér.
- **Gondolkodás**: a hosszabb segít a nehéz kérdéseknél, de több időbe telik, és többe kerülhet.
- **Bővítmények**: melyek vesznek részt.

Változtatás után a Pit Crew újra engedélyt kér arra, ami mindig engedélyezve volt.

## Kulcs beszerzése
<!-- pages: setup -->
Válasszon szolgáltatót, és kattintson a **Kulcs készítése…** gombra. A webhelyen fiókot és kulcsot készít. Másolja ki a kulcsot, illessze be a Pit Crew-ba, és kattintson az **Ellenőrzés és mentés** gombra. Soha ne adja oda a kulcsot másnak.

- **OpenRouter**: ingyenes, elég egy fiók. Naponta körülbelül 50 kérdése van, és egy feladat többet is felhasználhat. A szolgáltató megváltoztathatja ezt a számot.
- **Anthropic** és **OpenAI**: a használatért fizetni kell. A saját alkalmazásukra szóló előfizetés itt nem számít.

Egy ingyenes modell néha túlterhelt vagy lassú; ilyenkor válasszon másikat. Némelyik csak akkor működik, ha az OpenRouter webhelyén az adatvédelmi beállításokban engedélyezi, hogy a kérdéseit a fejlesztésükhöz használják.

## Mit láthat
<!-- pages: setup -->
A Pit Crew csak a kiválasztott mappa fájljait és a kérdéshez hozzáadott fájlokat látja, a többi fájlját nem. Nincs saját internete, hacsak be nem kapcsolja egy beszélgetéshez. Amit elolvas, azt elküldi a szolgáltatónak. Ezért jelszavakat és mások magánügyeit ne tartsa abban a mappában, és őrizzen meg egy másolatot azokról a fájlokról, amelyeket nem veszíthet el.

## Bővítmény hozzáadása
<!-- pages: extensions -->
Egy bővítménnyel a Pit Crew valami újat tud. Kattintson a(z) **Bővítmény hozzáadása** gombra, és illessze be, amit a webhelye más asszisztenseknek megad: egy parancsot, egy webcímet vagy egy beállításrészletet. Írja be a kulcsát, ha kell neki, válassza ki, mit szabad neki, és kattintson a(z) **Ellenőrzés és hozzáadás** gombra. A Pit Crew egyszer elindítja, és megmutatja, mit tud. Ha ez nem sikerül, semmi sem marad meg.

A kapcsoló be- és kikapcsolja. Kattintson egy bővítményre a módosításához vagy eltávolításához. Némelyiknek előbb egy program kell: az `npx`-szel kezdődő parancshoz telepítse az `npm` csomagot.

## Bővítményfájl hozzáadása
<!-- pages: extensions -->
Egyes bővítmények egy `.mcpb` végű fájlból állnak. Kattintson rá duplán a Fájlokban, vagy kattintson a **Bővítmény hozzáadása**, majd a **Fájl kiválasztása…** gombra. Láthatja, ki állítja, hogy ő készítette, és mit tud; ezt senki sem ellenőrizte. Töltse ki a beállításait, és kattintson a **Ellenőrzés és hozzáadás** gombra. Ugyanannak a bővítménynek egy újabb fájlja a régi helyére lép, és megtartja a beállításait.

Ezután önálló bővítmény a listában. Ha később módosítaná a beállításait vagy eltávolítaná, kattintson mellette ide: **Beállítások**. Magára a fájlra már nincs szükség.

Ha Node kell hozzá, a Pit Crew egy kattintással telepíti. Egyes fájlok csak Machez vagy Windowshoz valók; ilyenkor a Pit Crew ezt közli. Ha egy beállítás rejtett fájlt kér, például SSH-kulcsot, írja be, hol van, például `~/.ssh/id_ed25519`: ekkor a bővítmény csak azt a fájlt olvashatja.

## Mit szabad egy bővítménynek
<!-- pages: extensions -->
A bővítmény valaki másnak a programja, ezért el van zárva. Csak azokat a mappákat látja, amelyeket kiválaszt, és csak akkor használja a hálózatot, ha engedélyezi. A kulcsai a kulcstartóban vannak. A Pit Crew kérdez, mielőtt egy bővítményt használ; a(z) **Ennek engedélyezése mindig ebben a beszélgetésben** ekkor egyetlen dologra vonatkozik, amit a bővítmény tud, nem mindre.

A webcímes bővítmény valaki másnak a számítógépén működik, és amit a Pit Crew kér, oda kerül. Ezért csak olyan bővítményt adjon hozzá, amelyben megbízik.

## A terminálban
<!-- pages: terminal -->
A Pit Crew terminálban is működik, másik számítógépről pedig SSH-n keresztül: írja be, hogy `pitcrew`. A beszélgetések, a modell és a bővítmények ugyanazok, mint az ablakban. A `pitcrew -c` az utolsó beszélgetést folytatja, a `pitcrew "a kérdése"` pedig rögtön kérdez valamit. Alul láthatók a használható billentyűk. Magán a Pi-n a **Ctrl+V** billentyűkkel vagy jobb kattintással illeszt be; SSH-n keresztül a saját terminálprogramja billentyűivel. Az **F6** billentyűvel a beszélgetés lehetőségeit választhatja ki, a **Ctrl+O** billentyűkkel pedig fájlt adhat hozzá.

Amikor a Pit Crew engedélyt kér, nyomja meg az **1** billentyűt az engedélyezéshez, a **2** billentyűt, hogy ebben a beszélgetésben mindig engedélyezze, vagy a **3** billentyűt az elutasításhoz. SSH-n keresztül a kulcstartó zárolva lehet: ilyenkor írja be a jelszavát, ez általában az, amellyel bejelentkezik. Bővítményeket az ablakban adhat hozzá.

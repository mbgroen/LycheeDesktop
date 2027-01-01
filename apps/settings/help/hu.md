# A Beállítások súgója

## Eligazodás
A Beállítások az áttekintéssel indul: ez a Pi, ami figyelmet igényel (például frissítések vagy majdnem tele lemez), valamint a hálózat, a hang és a megjelenés mostani beállítása. A módosításhoz kattintson rájuk.

![A Beállítások áttekintése](images/overview.png)

- **Írja be, amit keres** a *Keresés a beállításokban* mezőbe, például „wifi” vagy „jelszó”. Az Enter megnyitja az első találatot. A keresőmező minden oldalon a lista felett van.
- A Compass (**Super+Szóköz**) is megtalálja ezeket az oldalakat: írja be ott a szót, és nyissa meg rögtön az oldalt.
- Kattintson egy oldalra a megnyitásához. Minden csoport bal oldalt marad, a nyitott mutatja az oldalait.
- Az **Áttekintés** a lista tetején visszavisz a kezdéshez.

Billentyűzettel: a nyílbillentyűk oldalt választanak, az Enter megnyitja, az **Alt+Balra** visszalép, a **Ctrl+F** keres, az **F1** megnyitja ezt a súgót. A **?** gomb az aktuális oldal súgóját nyitja meg.

## Megjelenés
<!-- pages: appearance -->
- **Világos vagy sötét**: az *Automatikus* napnyugtától napkeltéig sötét. A hely az időzóna városa; város nélküli időzónánál 20:00 és 7:00 között sötét.
- **Téma**: a felső sávot, a Dokkot, az ablakokat és alkalmazásokat színezi, hozzáillő háttérképpel.
- **Szövegméret** és **Háttér**: a téma tájképe vagy saját kép a Képek mappából.
- **Dokk**: az *Alap alkalmazások visszaállítása* visszavonja a Dokk módosításait. Alkalmazás hozzáadásához vagy eltávolításához kattintson rá jobb gombbal a Dokkon.
- **Kuka**: válassza ki, hogy a Dokkon vagy az asztalon látszódjon. A Fájlok mindig mutatja.

![A Megjelenés oldal](images/appearance.png)

## Saját témák
A **Színek módosítása…** (a Megjelenés oldalon) saját témát készít a mostaniból:

1. Kezdje a **témaszínnel**: csúsztassa a *Szín*, *Erősség* és *Világosság* csúszkát, vagy írjon be színkódot, például `#B8304F`. Az összes többi szín vele változik.
2. Még nem jó? Kattintson egy másik pontra, és módosítsa azt a színt is. Az ezután már nem változik együtt a többivel. A *Nappal* és *Éjszaka* mindkét tájképet mutatja.
3. Írjon be egy nevet, és válassza a **Mentés saját témaként** gombot. A téma a beépítettek mellett jelenik meg, és rögtön használatba kerül. Későbbi módosításhoz válassza újra a *Színek módosítása…* gombot, és tartsa meg a nevet.

![Egy téma színeinek módosítása](images/theme-editor.png)

Mire valók a színek:

- **Témaszín**: gombok és a kiválasztott dolgok. A fehér szövegnek olvashatónak kell lennie rajta.
- **Sötét árnyalat** és **világos árnyalat**: színes szöveg és a mögötte lévő halk háttér.
- **Ég**, **nap** és **dombok**: a nappali tájkép. Éjjel, sötét módban saját színei vannak, holddal.

A téma képén lévő kereszt törli a témát.

**Téma megosztása**: a *Téma mentése fájlba* témafájlt készít, amelyet odaadhat másnak. A **Téma hozzáadása** hozzáad egy ilyen fájlt. Csak nevet és színeket tartalmaz, ezért biztonságos kipróbálni.

## Képernyők
<!-- pages: screens -->
Válassza ki minden képernyő **felbontását**, a **szöveg és gombok méretét** és az **elforgatását**. Két képernyőnél húzza őket oda, ahol az asztalán állnak, válassza ki a **fő képernyőt** (felső sávval és Dokkal), vagy válassza a **Képernyők tükrözése** lehetőséget, hogy mindkettő ugyanazt mutassa, például projektorhoz.

A bedugott képernyő azonnal működik, a többi mellett, megfelelő szövegmérettel (★). Amit módosít, **ezekhez a képernyőkhöz megjegyzi**: otthon, munkahelyen és projektorral más lehet. Módosítás után megkérdezi, jó-e a kép; válasz nélkül 15 másodperc múlva visszaáll.

A **Super+P** vagy a képernyőt ábrázoló billentyű váltogat: képernyők egymás mellett, ugyanaz minden képernyőn, csak a másik képernyő vagy csak a Pi sajátja. Az **Automatikus elrendezés** újrakezdi.

Raspberry Pi 4-en a **4K, másodpercenként 60 kép** simábbá teszi a 4K-képernyőt az első HDMI-csatlakozón.

## Wi-Fi és hálózat
<!-- pages: network -->
A **Wi-Fi-hálózatok a közelben** alatt választhat hálózatot: kattintson rá, és írja be a jelszavát. A lakat azt jelzi, hogy jelszó kell; *ismert* hálózatnál a Pi még tudja. A képernyő jobb felső sarkában lévő **gyorspanel** ugyanezeket mutatja. Alattuk:

- a Pi **neve** és **címe**, telefonnal beolvasható kóddal;
- a Pi által ismert Wi-Fi-hálózatok: a lista első közelben lévőjét használja; elfelejtheti őket, vagy csatlakozhat **rejtett hálózathoz**;
- a **Wi-Fi-ország**;
- **Wi-Fi energiatakarékosság**: kapcsolja ki, ha a Wi-Fi megszakad;
- **fix cím**, ha a Pi szerverként működik. Rossz címmel a Pi csak képernyővel és billentyűzettel érhető el újra.
- **saját cím**, ha kábellel közvetlenül másik számítógéphez köti, és **proxyszerver**, ha az iskolája vagy cége kéri.

## VPN
<!-- pages: vpn -->
VPN-nel a Pi egy VPN-szolgáltató szerverén át internetezik, vagy máshonnan eléri a munkahelyi vagy otthoni hálózatot. Egyszerre egy lehet csatlakoztatva.

Töltse le a szolgáltató fájlját (WireGuard, `.conf`, vagy OpenVPN, `.ovpn`), és kattintson a **Fájl választása…** gombra. Külön tanúsítványok is tartoznak hozzá? Tartsa őket ugyanabban a mappában. Hozzáadás után kattintson a **Csatlakozás** gombra; a felső sávban lévő pajzs jelzi, hogy be van kapcsolva. WireGuardnál mindent **Kézzel…** is kitölthet.

- A fájlban lévő parancsok sosem futnak le; a Beállítások megmondja, melyeket hagyta ki.
- A kulcsok és a jelszó úgy tárolódnak, hogy csak a rendszer olvashatja őket. A fájlt utána törölheti.
- Ha minden forgalom a VPN-en megy, csatlakozás közben semmi sem kerüli meg. Ha a kapcsolat megszakad, a forgalom ismét a szokásos úton megy.
- OpenVPN-nél kiválaszthatja, hogy minden forgalom menjen rajta, vagy csak a VPN hálózatának szóló.
- Amit a **Távoli elérés** alatt bekapcsolt, a VPN-en át is elérhető. A többit a tűzfal leállítja.

## Online fiókok
<!-- pages: accounts -->
Jelentkezzen be egyszer, és a **Levelezés** és a **Naptár** használja a fiókot. Válassza ki a fajtát a **Fiók hozzáadása** alatt:

- **Google**: a böngészőben jelentkezik be. A Beállítások sosem látja a jelszavát.
- **iCloud**: levelezés és naptár együtt, alkalmazásspecifikus jelszóval. Az account.apple.com oldalon készíthet egyet, a Bejelentkezés és biztonság alatt. Az Apple-fiók jelszava nem működik.
- **Nextcloud**: a naptárak, a Nextcloud Beállítások → Biztonság alatt készített alkalmazásjelszóval.
- **Más levelezés** és **Más naptár**: bármely IMAP- vagy CalDAV-szolgáltató. A levelezőszerverek maguktól megtalálhatók; ehhez csak a @ utáni rész kerül a Thunderbird listájához. Nem találja? Használja a **Szerverek kézzel…** lehetőséget.

A jelszót először kipróbálja, és csak biztonságos kapcsolaton. A Pi kulcstartójában marad, nem fájlban. A kettőt együtt tartalmazó fióknál választhatja a **Használat a Levelezésben** és **Használat a Naptárban** lehetőséget.

Megváltoztatta a jelszavát? Kattintson az **Új jelszó…** gombra. A fiók törlése eltávolítja erről a Piről; a levelei és találkozói a szolgáltatónál maradnak.

A Microsoft (Outlook, Hotmail) nincs a listán: a Microsoft olyan bejelentkezést kér, amilyet a Levelezés nem tud. Azokat a leveleket a böngészőben olvassa. A fiók névjegyeit és fájljait nem használja.

## Levelezés: olvasatlan levelek és beállítások
**A még olvasatlan** levél félkövér betűs, és színes csík van előtte. Egy levél akkor számít olvasottnak, amikor megnyitja. Ha későbbre hagyná, kattintson rá a jobb gombbal, és válassza ezt: **Megjelölés olvasatlanként**.

A beállítások magában a Levelezésben vannak: kattintson a három vonalas gombra, majd erre: **Beállítások**.

- **Következő levél automatikus kiválasztása**: itt ki van kapcsolva. Bekapcsolva a Levelezés magától megnyitja a legújabb levelet, és az akkor olvasottnak számít.
- **Beszélgetés előnézetének megjelenítése**: a listában minden levél első szavait mutatja.
- **Zárt állapotban is figyeljen az új levél érkezésére**: bezárt ablaknál is szól az új levelekről. A Levelezés ilyenkor tovább fut, és használ némi memóriát.
- **Fiókok**, ugyanebben a menüben: itt van az aláírása, és az, hogy mennyi régi levél töltődik le.

**Nem látszanak a képek egy levélben?** Ez szándékos: a betöltésükből a feladó megtudja, hogy olvassa a levelet. Ha megbízik a feladóban, kattintson erre: **Megjelenítés**.

## Elérés kívülről
<!-- pages: access -->
- **SSH** és **VNC**: a Pi használata másik számítógépről, terminállal vagy a teljes asztallal.
- **Mappák megosztása**: a Pi egy mappájának megnyitása Macen vagy PC-n. Először adjon meg **megosztási jelszót** (mást, mint a bejelentkezési jelszó), majd **Mappa választása…**, és azt, hogy mások csak olvashatják vagy módosíthatják is a fájlokat.

Macen a Pi a Finderben, a *Hálózat* alatt jelenik meg; Windowson írja be az Intéző címsorába a `\\` jelet és a Pi nevét.

**A VNC már nem csatlakozik, vagy a VNC-alkalmazás szerint ez egy másik Pi?** Az alkalmazás talán még az újratelepítés vagy az új név előtti Pire emlékszik. Törölje ott a Pit a listából, és csatlakozzon a **Hálózat** oldalon látható névhez. Ha semmit sem változtatott, ne fogadja el a figyelmeztetést.

A **másolás és beillesztés VNC-n keresztül** mindkét irányban működik, ha a VNC-alkalmazása megosztja a vágólapját. Ha semmi sem érkezik meg, keresse az alkalmazás beállításaiban a *vágólap* vagy a *clipboard* szót. Néhány régebbi alkalmazás csak nyugat-európai betűket ad tovább, emojikat nem.

![A Távoli elérés oldal](images/access.png)

## Tűzfal
<!-- pages: firewall -->
Az *Elérés kívülről* oldalon.

A **tűzfal** megakadályozza, hogy más számítógépek csatlakozzanak. Amit a **Távoli elérés** alatt bekapcsol (SSH, VNC, megosztott mappák), elérhető marad, akárcsak a nyomtatók és hangszórók. A saját telepítésű szerver nem érhető el, amíg a tűzfal be van kapcsolva. Saját tűzfalat állított be? Akkor az úgy marad, és a kapcsoló nem működik.

## Hang
<!-- pages: sound -->
Válassza ki, hol szóljon a hang és melyik mikrofont használja, állítsa be a hangerőt, a bal és jobb egyensúlyt és az egyes alkalmazások hangerejét lejátszás közben. A **Figyelmeztető hang** értesítéskor szól.

![A Hang oldal](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Eszköz hozzáadásához** tegye párosítási módba (lásd a leírását), és kattintson mellette a **Párosítás** gombra. Ha kódot kér, a kérdés a képernyő jobb felső sarkában jelenik meg.

Egy meglévő eszközt csatlakoztathat vagy bonthat, átnevezhet, vagy az **Eszköz elfelejtése** gombbal elfelejtethet. Elfelejtett eszközt az újbóli használathoz újra párosítani kell.

## Egér és billentyűzet
<!-- pages: input -->
Állítsa be a mutató sebességét és a dupla kattintás gyorsaságát, válasszon természetes görgetést (mint a telefonon), és cserélje fel a gombokat balkezeseknek. Billentyűzetnél: mikor és milyen gyorsan ismétlődik a lenyomva tartott billentyű. A billentyűzet **kiosztása** a *Nyelv és idő* alatt van.

Ha van **érintőpad**, saját sebessége és görgetése van: koppintás kattintásként (két ujj: jobb kattintás), koppintás és húzás, hogyan kattint jobb gombbal lenyomáskor, figyelmen kívül hagyás gépelés közben, kikapcsolás csatlakoztatott egér mellett. Két ujjal görgethet. A kétujjas nagyítás a támogató alkalmazásokban működik, például a böngészőben; a három- vagy négyujjas ablakváltás nem lehetséges.

A billentyűzet **fényerő-, hang- és médiabillentyűi** maguktól működnek, és röviden mutatják, mi változott. A médiabillentyűk a lejátszást vezérlik, például a Zene alkalmazást vagy a böngészőben futó videót. A repülő mód billentyűje ki- és bekapcsolja a Wi-Fit és a Bluetooth-t.

A **másolás és beillesztés** mindenhol ugyanúgy működik: jelölje ki a szöveget, és nyomja meg a **Ctrl+C** billentyűket a másoláshoz, a **Ctrl+X** billentyűket a kivágáshoz és a **Ctrl+V** billentyűket a beillesztéshez, vagy kattintson a jobb gombbal a menühöz (billentyűzettel: a Menü billentyű vagy a Shift+F10). A terminálban ez **Ctrl+Shift+C** és **Ctrl+Shift+V**. Amit kimásolt, megmarad, ha bezárja a programot, amelyből származik, amíg mást nem másol vagy ki nem jelentkezik. Jelszót nem lehet kimásolni a mezőjéből, és amit egy jelszókezelő másol, azt a rendszer nem őrzi meg.

## Gyorsbillentyűk
<!-- pages: shortcuts -->
Az *Egér és billentyűzet* oldalon.

Kattintson egy gyorsbillentyűre, és nyomja le az újat. Az **Esc** megszakít, a **Backspace** kikapcsolja. Super, Ctrl vagy Alt billentyűt használjon egy másikkal együtt. Az **Alkalmazás indítása** alatt saját gyorsbillentyűt adhat egy alkalmazásnak.

Néhány hasznos: a **Super+Szóköz** megnyitja a Compasst, a **Super+D** az asztalt mutatja, a **Super+L** zárolja a képernyőt.

## Nyomtatók
<!-- pages: printers -->
A hálózati és USB-s nyomtatók maguktól megjelennek. Kattintson a **Nyomtató hozzáadása…** gombra, majd a sajátja mellett a **Hozzáadás** gombra. Itt **tesztoldalt** is nyomtathat, alapértelmezetté tehet nyomtatót, megnézheti a tintát és törölhet nyomtatási feladatokat.

Nincs a listában? Ellenőrizze, hogy a nyomtató be van-e kapcsolva, és USB-n vagy a Pivel azonos hálózaton csatlakozik-e.

## Alapalkalmazások
<!-- pages: defaults -->
Válassza ki, melyik alkalmazás nyissa meg a weblapokat, leveleket, zenét, videót, képeket és szöveget. Az **Egy fájltípus** alatt egy fájlfajtához másik alkalmazást választhat. Az RTF-fájlok a LibreOffice Writerben nyílnak meg, ha telepítve van, egyébként ebben: **Szövegszerkesztő**.

Alatta azt választhatja ki, mi történjen **meghajtó csatlakoztatásakor**: értesítés, megnyitás a Fájlokban vagy semmi. Maguk a meghajtók a **Meghajtók** alkalmazásban vannak: megnyitás, kiadás, átnevezés és formázás.

## Értesítések
<!-- pages: notifications -->
- **Ne zavarjanak**: nincs felugró ablak és hang. Az üzenetek a jobb felső gyorspanelen várnak.
- **Megjelenítés a zárképernyőn**: bárki, aki látja a képernyőt, elolvashatja az alkalmazást és a címet.
- **Alkalmazások**: kapcsolja ki egy alkalmazás értesítéseit. Az alkalmazás az első értesítése után jelenik meg itt.
- **Számok a Dockban**: az ikon mutatja, hány új értesítése van az alkalmazásnak, amíg meg nem nyitja az alkalmazást vagy a gyorspanelt. A Levelezés az olvasatlan leveleket mutatja, ahogy legutóbb látta őket. Nincsenek számok a *Ne zavarjanak* módban, sem az itt kikapcsolt alkalmazásoknál.

## Személyek
<!-- pages: users -->
Adjon hozzá vagy távolítson el személyeket, módosítson neveket és jelszavakat, és tegyen személyeket **csoportokba**, amelyek több jogot adnak. A módosításhoz egy rendszergazda először a **Feloldás** gombra kattint a saját jelszavával. A *rendszergazda* az egész Pit módosíthatja; az *általános felhasználó* használhatja, de a beállításait nem módosíthatja.

## Bejelentkezés
<!-- pages: system -->
A *Személyek* oldalon.

Módosítsa a **jelszavát**, és válassza ki, kérje-e a Pi induláskor. A *Mindenképp kérjen jelszót* magától elindítja a Pit, de zárképernyővel.

Más szeretné egy kicsit használni a Pit? Zárolja a képernyőt, és válassza jobbra lent a **Felhasználóváltás** lehetőséget. A programjai nyitva maradnak, más nem fér hozzájuk; a zene addig szól, amíg valaki más be nem jelentkezik. A bejelentkezési képernyőn válassza a saját nevét, hogy ott folytassa, ahol abbahagyta. Mielőtt a Pi újraindul vagy kikapcsol, megmondja, ki van még bejelentkezve.

**VNC-vel** nézi? Akkor a kapcsolat megszűnik, amikor a másik bejelentkezik. Csatlakozzon újra annak a felhasználónevével és jelszavával, aki a képernyőn van.

## Energia és zárolás
<!-- pages: power -->
Válassza ki, mennyi idő után kapcsoljon ki a képernyő, mikor kérjen jelszót, és mit tegyen a **bekapcsológomb**. A gomb néhány másodpercig nyomva tartása mindig kikapcsolja a Pit. A **Super+L** azonnal zárolja a képernyőt.

A monitor nélküli, VNC-n használt Pinek nincs mit kikapcsolnia: a képernyője bekapcsolva marad, és a választott időben mégis zárolódik.

A **Leállítás után teljesen ki** beállítással a Pi kikapcsolva szinte nem fogyaszt. Ne használja olyan kiegészítő panellel, amelynek folyamatosan áram kell.

## Akadálymentesség
<!-- pages: accessibility -->
Megkönnyíti a Pi látását, hallását és a gépelést.

- **Látás**: nagy kontraszt, nagyobb szöveg, nagyobb mutató és nagyító: tartsa lenyomva a **Super** (Windows) billentyűt, és görgessen. A **Kevesebb mozgás** kikapcsolja az animációkat.
- **Hallgatás**: az Orca képernyőolvasó felolvassa, amit a Tab és a nyílbillentyűkkel elér. Az első bekapcsoláskor települ.
- **Gépelés**: képernyő-billentyűzet; a *ragadós billentyűkkel* a Shiftet, Ctrlt vagy Altot a másik billentyű előtt nyomhatja meg, nem egyszerre; a *lassú billentyűk* csak akkor számítanak, ha egy pillanatig nyomva tartja. Az **Érintőképernyőnél mindig** magától előhozza a billentyűzetet.

## A Pi névjegye
<!-- pages: about -->
A Pi típusa, memóriája, valamint a rendszer és a Lychee Desktop verziója. A **Piactér megnyitása** a rendszer és az alkalmazások frissítéseihez visz.

## Nyelv és idő
<!-- pages: region -->
Válassza ki a menük, dátumok és számok **nyelvét**, a **billentyűzetet**, az **időzónát** és a Wi-Fi-országot. A dátumot és az időt az óra alatti naptárban állíthatja be.

Az **Óra** 24 órás (14:30) vagy 12 órás (du. 2:30), **A hét első napja** pedig hétfő, szombat vagy vasárnap. Az *Automatikus* a nyelvet követi. Mindkettő azonnal érvényes: a felső sávban, a naptárban, valamint a zár- és bejelentkezési képernyőn. A GNOME Naptár a 12 vagy 24 órás formát is követi, de a hetet a nyelv szerint kezdi.

## Indítás és sebesség
<!-- pages: boot -->
Ami a Pi indulásakor történik:

- indulás az asztalra vagy szöveges képernyőre, képpel vagy szöveggel;
- **Naplók megtartása újraindítás után**, hogy kiderüljön, miért omlott össze a Pi;
- **Innen indult**: a meghajtó, amelyről a Pi most fut;
- **Először ezt próbálja**: a Pi először az SD-kártyát, az SSD-t vagy USB-meghajtót próbálja-e;
- a **rendszerbetöltő**, a Pi saját indítóprogramjának frissítése;
- gyorsabb processzor (csak jó hűtéssel) és extra hardver, például hangkártya, infravörös vevő vagy óramodul.

A legtöbb módosítás újraindítás után lép életbe.

## Teljesítmény
<!-- pages: performance -->
Az *Indítás és sebesség* oldalon.

Nézze meg a hőmérsékletet, adjon több áramot az USB-eszközöknek Pi 5-ön (csak a hivatalos 27 W-os vagy 5 A-es tápegységgel), vagy állítson be házventilátort.

A **Változások elfelejtése újraindításkor** minden újraindításkor visszaállítja a Pit, például tanteremben. Minden, amit a bekapcsolása után ment, a következő újraindításkor elvész, a saját mappájában lévő dokumentumok és fényképek is. Az USB-meghajtón lévő fájlok megmaradnak. Ugyanezen az oldalon kapcsolhatja ki; ehhez is újraindítás kell.

## Haladó
<!-- pages: advanced risky -->
Amire csak kevés embernek van szüksége. Ha nem tudja, mit csinál egy beállítás, hagyja úgy.

Az első rész ártalmatlan: bejelentkezés soros kábelen, a hálózati adapterek nevei, indítás vagy telepítés hálózatról és régi televízió. Az **Indítás hálózatról** csak akkor tesz valamit, ha egyik meghajtón sincs rendszer.

A **Kárt okozhat** alatt egy hiba a rendszerébe kerülhet, ezért minden beállítás megmondja, mi mehet rosszul, és még egyszer rákérdez. Előbb készítsen mentést.

- A **Rendszerbetöltő alaphelyzetbe** segít, ha a Pi az indítóprogram módosítása után rosszul indul.
- A **Tesztverziók (béta)** be nem fejezett frissítéseket ad. A régi verziókra nem lehet egyszerűen visszatérni.
- A **Rendszergazda jelszó nélkül** minden programnak megengedi az egész Pi módosítását. A bekapcsolásához jelszó kell; a kikapcsolásához nem.

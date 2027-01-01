# Pomocník Nastavení

## Ako sa vyznať
Nastavenia sa začínajú prehľadom: toto Pi, čo vyžaduje pozornosť (napríklad aktualizácie alebo takmer plný disk) a ako sú práve nastavené sieť, zvuk a vzhľad. Kliknutím na niektoré to zmeníte.

![Prehľad Nastavení](images/overview.png)

- **Napíšte, čo hľadáte**, do *Hľadať v nastaveniach*, napríklad „wifi“ alebo „heslo“. Enter otvorí prvý výsledok. Vyhľadávacie pole je nad zoznamom na každej stránke.
- Aj Kompas (**Super+medzerník**) nájde tieto stránky: napíšte tam slovo a stránku hneď otvorte.
- Kliknutím stránku otvoríte. Všetky skupiny ostávajú vľavo a otvorená ukazuje svoje stránky.
- **Prehľad** navrchu zoznamu vás vráti na začiatok.

Klávesnicou: šípky vyberajú stránku, Enter ju otvorí, **Alt+šípka vľavo** ide späť, **Ctrl+F** hľadá a **F1** otvorí tohto pomocníka. Tlačidlo **?** otvorí pomoc k aktuálnej stránke.

## Vzhľad
<!-- pages: appearance -->
- **Svetlý alebo tmavý**: *Automaticky* je tmavý od západu do východu slnka. Miestom je mesto vášho časového pásma; pásmo bez mesta je tmavé od 20:00 do 7:00.
- **Motív**: zafarbí horný panel, Dock, okná a aplikácie, s ladiacou tapetou.
- **Veľkosť textu** a **Pozadie**: krajinka motívu alebo váš obrázok z priečinka Obrázky.
- **Dock**: *Vrátiť pôvodné aplikácie* zruší vaše zmeny Docku. Aplikáciu pridáte či odstránite pravým kliknutím na ňu v Docku.
- **Kôš**: vyberte, či sa ukazuje v Docku alebo na ploche. Súbory ho ukazujú vždy.

![Stránka Vzhľad](images/appearance.png)

## Vlastné motívy
**Zmeniť farby…** (na stránke Vzhľad) vytvorí vlastný motív z toho, ktorý máte teraz:

1. Začnite **farbou motívu**: posúvajte *Farba*, *Sýtosť* a *Svetlosť* alebo napíšte kód farby, napríklad `#B8304F`. Všetky ostatné farby sa prispôsobia.
2. Ešte to nie je ono? Kliknite na inú bodku a zmeňte aj tú farbu. Potom sa už neprispôsobuje. *Deň* a *Noc* ukážu obe krajinky.
3. Napíšte názov a zvoľte **Uložiť ako môj motív**. Motív sa ukáže vedľa vstavaných a hneď sa použije. Neskôr ho zmeníte cez *Zmeniť farby…* a názov ponecháte.

![Zmena farieb motívu](images/theme-editor.png)

Na čo sú farby:

- **Farba motívu**: tlačidlá a vybrané veci. Biely text na nej musí byť čitateľný.
- **Tmavý odtieň** a **svetlý odtieň**: farebný text a jemné pozadie za ním.
- **Obloha**, **slnko** a **kopce**: krajinka cez deň. V noci, v tmavom režime, má vlastné farby a mesiac.

Krížik na obrázku vášho motívu ho odstráni.

**Zdieľanie motívu**: *Uložiť motív do súboru* vytvorí súbor motívu, ktorý môžete niekomu dať. **Pridať motív** taký súbor pridá. Obsahuje len názov a farby, takže vyskúšať ho je bezpečné.

## Obrazovky
<!-- pages: screens -->
Vyberte **rozlíšenie**, **veľkosť textu a tlačidiel** a **otočenie** každej obrazovky. Pri dvoch obrazovkách ich potiahnite tak, ako stoja na stole, vyberte **hlavnú obrazovku** (s horným panelom a Dockom) alebo ich dajte **zrkadliť**, aby obe ukazovali to isté, napríklad pre projektor.

Pripojená obrazovka funguje hneď, vedľa ostatných a s textom vhodnej veľkosti (★). Zmeny si Pi **pamätá pre tieto obrazovky**: doma, v práci a s projektorom to môže byť inak. Po zmene sa spýta, či je obraz v poriadku; bez odpovede sa po 15 sekundách vráti pôvodný stav.

**Super+P** alebo kláves s obrazovkou prepína medzi obrazovkami vedľa seba, rovnakým obrazom na všetkých, len druhou obrazovkou a len vlastnou obrazovkou Pi. **Usporiadať automaticky** začne odznova.

Na Raspberry Pi 4 robí **4K pri 60 snímkach za sekundu** obraz na 4K obrazovke na prvom konektore HDMI plynulejším.

## Wi-Fi a sieť
<!-- pages: network -->
Pod **Wi-Fi siete v okolí** si vyberiete sieť: kliknite na ňu a napíšte heslo. Zámok znamená, že heslo treba; pri *známej* sieti ho Pi ešte má. Tie isté siete ukazuje aj **rýchly panel** vpravo hore. Pod nimi je:

- **názov** Pi a jeho **adresa** s kódom, ktorý naskenujete telefónom;
- siete Wi-Fi, ktoré Pi pozná: použije sa prvá zo zoznamu, ktorá je v dosahu; môžete ich zabudnúť alebo sa pripojiť k **skrytej sieti**;
- **krajina Wi-Fi**;
- **Wi-Fi šetrí energiu**: vypnite, keď Wi-Fi vypadáva;
- **pevná adresa** pre Pi, ktoré slúži ako server. Pri nesprávnej adrese sa k Pi dostanete len s obrazovkou a klávesnicou.
- **vlastná adresa** pre kábel priamo do iného počítača a **proxy server**, ak ho žiada škola či firma.

## VPN
<!-- pages: vpn -->
Cez VPN ide toto Pi na internet cez server poskytovateľa VPN alebo sa odinakiaľ dostane do siete v práci či doma. Pripojená môže byť vždy len jedna.

Stiahnite súbor od poskytovateľa (WireGuard, `.conf`, alebo OpenVPN, `.ovpn`) a kliknite na **Vybrať súbor…**. Patria k nemu samostatné certifikáty? Nechajte ich v tom istom priečinku. Po pridaní kliknite na **Pripojiť**; štít na hornom paneli ukazuje, že je zapnutá. Pri WireGuarde môžete všetko vyplniť aj cez **Ručne…**.

- Príkazy v súbore sa nikdy nespúšťajú; Nastavenia povedia, ktoré vynechali.
- Kľúče a heslo sa ukladajú tak, že ich vie čítať len systém. Súbor potom môžete vymazať.
- Keď ide cez VPN všetka prevádzka, počas pripojenia nič nejde mimo nej. Ak sa spojenie stratí, prevádzka ide znova bežnou cestou.
- Pri OpenVPN si vyberiete, či cez ňu pôjde všetka prevádzka, alebo len tá pre sieť VPN.
- Čo ste zapli vo **Vzdialenom prístupe**, je dostupné aj cez VPN. Ostatné zastaví firewall.

## Online účty
<!-- pages: accounts -->
Prihláste sa raz a účet použijú **Pošta** aj **Kalendár**. Druh vyberiete pod **Pridať účet**:

- **Google**: prihlásite sa v prehliadači. Nastavenia vaše heslo nikdy nevidia.
- **iCloud**: pošta aj kalendár naraz, s heslom pre aplikácie. Vytvoríte ho na account.apple.com v časti Prihlásenie a zabezpečenie. Heslo účtu Apple nefunguje.
- **Nextcloud**: kalendáre, s heslom pre aplikácie z Nastavenia → Zabezpečenie vo vašom Nextcloude.
- **Iná pošta** a **Iný kalendár**: ktorýkoľvek poskytovateľ s IMAP alebo CalDAV. Servery pošty sa nájdu samy; na to ide do zoznamu Thunderbirdu len časť za znakom @. Nenašli sa? Použite **Servery ručne…**.

Heslo sa najprv overí, a to len cez zabezpečené spojenie. Uloží sa do zväzku kľúčov tohto Pi, nie do súboru. Pri účte s oboma si vyberiete **Použiť v Pošte** a **Použiť v Kalendári**.

Zmenili ste heslo? Kliknite na **Nové heslo…**. Odstránenie účtu ho zruší len na tomto Pi; pošta a stretnutia ostávajú u poskytovateľa.

Microsoft (Outlook, Hotmail) tu nie je: Microsoft chce prihlásenie, ktoré Pošta nemá. Túto poštu čítajte v prehliadači. Kontakty a súbory účtu sa nepoužívajú.

## Pošta: neprečítané správy a nastavenia
**Ešte neprečítaná** správa má tučné písmo a vpredu farebný prúžok. Správa sa počíta ako prečítaná, keď ju otvoríte. Ak si ju chcete nechať na neskôr, kliknite na ňu pravým tlačidlom a zvoľte **Označiť ako neprečítanú**.

Nastavenia sú priamo v Pošte: kliknite na tlačidlo s tromi čiarkami a potom na **Nastavenia**.

- **Automaticky vybrať ďalšiu správu** je tu vypnuté. Keď je zapnuté, Pošta sama otvorí najnovšiu správu a tá sa potom počíta ako prečítaná.
- **Zobraziť náhľad rozhovoru** ukazuje v zozname prvé slová každej správy.
- **Sledovať novú poštu, keď je aplikácia zavretá** hlási novú poštu aj pri zavretom okne. Pošta potom beží ďalej a zaberá trochu pamäte.
- **Účty** v tej istej ponuke obsahujú váš podpis a to, koľko starej pošty sa sťahuje.

**Nezobrazujú sa v správe obrázky?** Je to zámer: ich načítaním sa odosielateľ dozvie, že správu čítate. Ak mu dôverujete, kliknite na **Zobraziť**.

## Prístup zvonka
<!-- pages: access -->
- **SSH** a **VNC**: používajte toto Pi z iného počítača, cez terminál alebo s celou plochou.
- **Zdieľať priečinky**: otvorte priečinok tohto Pi na Macu alebo PC. Najprv zvoľte **heslo na zdieľanie** (iné ako prihlasovacie), potom **Vybrať priečinok…** a to, či ostatní smú len prezerať, alebo aj meniť súbory.

Na Macu sa Pi ukáže vo Finderi v časti *Sieť*; vo Windows napíšte `\\` a názov Pi do riadka adresy Prieskumníka.

**VNC sa už nepripojí alebo aplikácia VNC hlási iné Pi?** Aplikácia si možno ešte pamätá Pi spred novej inštalácie alebo nového názvu. Odstráňte tam Pi zo zoznamu a pripojte sa k názvu na stránke **Sieť**. Ak ste nič nezmenili, varovanie neprijímajte.

**Kopírovanie a prilepenie cez VNC** funguje oboma smermi, ak vaša aplikácia VNC zdieľa svoju schránku. Ak nič nepríde, hľadajte v nastaveniach tej aplikácie *schránka* alebo *clipboard*. Niektoré staršie aplikácie odovzdávajú len západoeurópske písmená a žiadne emoji.

![Stránka Vzdialený prístup](images/access.png)

## Firewall
<!-- pages: firewall -->
Na stránke *Prístup zvonka*.

**Firewall** zabraňuje iným počítačom pripojiť sa sem. Čo zapnete vo **Vzdialenom prístupe** (SSH, VNC, zdieľané priečinky), ostáva dostupné, rovnako tlačiarne a reproduktory. K serveru, ktorý ste si sami nainštalovali, sa pri zapnutom firewalle nedostanete. Nastavili ste si vlastný firewall? Potom ostane, ako je, a prepínač nefunguje.

## Zvuk
<!-- pages: sound -->
Vyberte, kadiaľ ide zvuk a ktorý mikrofón sa používa, nastavte hlasitosť, vyváženie vľavo a vpravo a hlasitosť každej aplikácie, keď hrá. **Zvuk upozornenia** zaznie pri novom upozornení.

![Stránka Zvuk](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Zariadenie pridáte** tak, že ho prepnete do režimu párovania (pozrite jeho návod) a kliknete pri ňom na **Spárovať**. Ak pýta kód, otázka sa zobrazí vpravo hore.

Zariadenie, ktoré už máte, môžete pripojiť či odpojiť, premenovať alebo dať **Zabudnúť toto zariadenie**. Zabudnuté zariadenie treba znova spárovať.

## Myš a klávesnica
<!-- pages: input -->
Nastavte rýchlosť ukazovateľa a dvojkliku, zvoľte prirodzené rolovanie (ako na telefóne) a vymeňte tlačidlá pre ľavákov. Pre klávesnicu: ako skoro a ako rýchlo sa opakuje držaný kláves. **Rozloženie** klávesnice je v časti *Jazyk a čas*.

Ak máte **touchpad**, má vlastnú rýchlosť a rolovanie: kliknutie ťuknutím (dva prsty: pravé kliknutie), ťuknúť a ťahať, spôsob pravého kliknutia pri stlačení, ignorovanie pri písaní a vypnutie, keď je pripojená myš. Rolujte dvoma prstami. Zväčšovanie roztiahnutím prstov funguje v aplikáciách, ktoré to vedia, napríklad v prehliadači; prepínanie okien ťahom troch či štyroch prstov nie je možné.

**Klávesy jasu, zvuku a médií** na klávesnici fungujú samy a krátko ukážu, čo sa zmenilo. Klávesy médií ovládajú to, čo hrá, napríklad Hudbu alebo video v prehliadači. Kláves režimu v lietadle vypne a znova zapne Wi-Fi a Bluetooth.

**Kopírovanie a prilepenie** funguje všade rovnako: vyberte text a stlačte **Ctrl+C** na kopírovanie, **Ctrl+X** na vystrihnutie a **Ctrl+V** na prilepenie, alebo kliknite pravým tlačidlom a otvorí sa ponuka (na klávesnici: kláves Menu alebo Shift+F10). V termináli je to **Ctrl+Shift+C** a **Ctrl+Shift+V**. Čo ste skopírovali, zostane aj po zatvorení programu, z ktorého to pochádza, kým neskopírujete niečo iné alebo sa neodhlásite. Heslo sa z jeho poľa nedá skopírovať a to, čo kopíruje správca hesiel, sa neuchováva.

## Klávesové skratky
<!-- pages: shortcuts -->
Na stránke *Myš a klávesnica*.

Kliknite na skratku a stlačte nové klávesy. **Esc** zruší a **Backspace** skratku vypne. Použite Super, Ctrl alebo Alt spolu s iným klávesom. Pod **Spustiť aplikáciu** dáte aplikácii vlastnú skratku.

Pár užitočných: **Super+medzerník** otvorí Kompas, **Super+D** zobrazí plochu, **Super+L** zamkne obrazovku.

## Tlačiarne
<!-- pages: printers -->
Tlačiarne v sieti a na USB sa nájdu samy. Kliknite na **Pridať tlačiareň…** a potom na **Pridať** pri tej svojej. Tu tiež vytlačíte **skúšobnú stránku**, nastavíte tlačiareň ako **predvolenú**, pozriete atrament a zrušíte tlačové úlohy.

Nie je v zozname? Skontrolujte, či je zapnutá a pripojená cez USB alebo v tej istej sieti ako Pi.

## Predvolené aplikácie
<!-- pages: defaults -->
Vyberte, ktorá aplikácia otvára webové stránky, poštu, hudbu, video, obrázky a text. Pod **Jeden typ súboru** zvolíte pre určitý druh súboru inú aplikáciu. Súbory RTF sa otvárajú v LibreOffice Writer, ak je nainštalovaný, inak v aplikácii **Textový editor**.

Nižšie vyberiete, čo sa stane, **keď pripojíte disk**: upozornenie, otvorenie v Súboroch alebo nič. Samotné disky sú v aplikácii **Disky**: otváranie, vysúvanie, premenovanie a formátovanie.

## Upozornenia
<!-- pages: notifications -->
- **Nerušiť**: bez vyskakovacích okien a zvuku. Správy počkajú v rýchlom paneli vpravo hore.
- **Zobraziť na zamknutej obrazovke**: kto vidí obrazovku, môže prečítať aplikáciu a názov.
- **Aplikácie**: vypnite upozornenia jednej aplikácie. Aplikácia sa tu zobrazí po prvom upozornení.
- **Čísla v Docku**: ikona ukazuje, koľko nových upozornení aplikácia má, kým neotvoríte aplikáciu alebo rýchly panel. Pošta ukazuje neprečítané e-maily tak, ako ich naposledy videla. Čísla nie sú v režime *Nerušiť* ani pri aplikácii, ktorá je tu vypnutá.

## Ľudia
<!-- pages: users -->
Pridávajte a odstraňujte ľudí, meňte mená a heslá a dávajte ľudí do **skupín**, ktoré im dajú ďalšie práva. Ak chcete niečo zmeniť, správca najprv klikne na **Odomknúť** a zadá svoje heslo. *Správca* môže meniť celé Pi; *bežný používateľ* ho smie používať, ale nie meniť jeho nastavenia.

## Prihlásenie
<!-- pages: system -->
Na stránke *Ľudia*.

Zmeňte si **heslo** a vyberte, či ho Pi pýta pri spustení. *Aj tak žiadať heslo* spustí Pi samo, ale so zamknutou obrazovkou.

Chce Pi na chvíľu použiť niekto iný? Zamknite obrazovku a vpravo dole zvoľte **Prepnúť osobu**. Vaše programy ostanú otvorené a nikto iný sa k nim nedostane; hudba hrá, kým sa neprihlási niekto iný. Na prihlasovacej obrazovke zvoľte svoje meno a pokračujte, kde ste skončili. Pred reštartom či vypnutím Pi povie, kto je ešte prihlásený.

Sledujete Pi cez **VNC**? Spojenie sa skončí, keď sa prihlási druhá osoba. Pripojte sa znova s používateľským menom a heslom toho, kto je na obrazovke.

## Napájanie a zámok
<!-- pages: power -->
Vyberte, po akom čase sa vypne obrazovka, kedy sa pýta heslo a čo robí **vypínač**. Podržanie tlačidla na pár sekúnd Pi vždy vypne. **Super+L** hneď zamkne obrazovku.

Pi bez monitora, používané cez VNC, nemá čo vypnúť: obrazovka ostáva zapnutá a aj tak sa vo zvolenom čase zamkne.

Pri **Po vypnutí úplne vypnuté** vypnuté Pi nespotrebuje takmer nič. Nepoužívajte to s rozširujúcou doskou, ktorá potrebuje stále napájanie.

## Prístupnosť
<!-- pages: accessibility -->
Uľahčí videnie, počúvanie a písanie na Pi.

- **Videnie**: vysoký kontrast, väčší text, väčší ukazovateľ a lupa: držte **Super** (kláves Windows) a rolujte. **Menej pohybu** vypne animácie.
- **Počúvanie**: čítač obrazovky Orca nahlas číta to, na čo sa dostanete klávesom Tab a šípkami. Nainštaluje sa pri prvom zapnutí.
- **Písanie**: klávesnica na obrazovke; *lepkavé klávesy* umožnia stlačiť Shift, Ctrl alebo Alt pred druhým klávesom namiesto naraz; *pomalé klávesy* započítajú kláves, len keď ho chvíľu podržíte. **Vždy s dotykovou obrazovkou** zobrazí klávesnicu sama.

## O tomto Pi
<!-- pages: about -->
Model vášho Pi, jeho pamäť a verzie systému a Lychee Desktop. **Otvoriť Obchod** vás zavedie k aktualizáciám systému a aplikácií.

## Jazyk a čas
<!-- pages: region -->
Vyberte **jazyk** ponúk, dátumov a čísel, **klávesnicu**, **časové pásmo** a krajinu Wi-Fi. Dátum a čas sa nastavujú v kalendári pod hodinami.

**Hodiny** sú 24-hodinové (14:30) alebo 12-hodinové (2:30 PM) a **Prvý deň týždňa** je pondelok, sobota alebo nedeľa. *Automaticky* sa riadi vaším jazykom. Oboje funguje hneď: na hornom paneli, v kalendári a na zamknutej a prihlasovacej obrazovke. Kalendár GNOME sa riadi aj 12 či 24 hodinami, ale týždeň začína podľa jazyka.

## Spustenie a rýchlosť
<!-- pages: boot -->
Čo sa deje pri spustení Pi:

- spustenie do plochy alebo do textovej obrazovky, s obrázkom alebo textom;
- **Uchovať záznamy po reštarte**, aby sa dalo zistiť, prečo Pi spadlo;
- **Teraz spustené z**: disk, z ktorého Pi práve beží;
- **Skúsiť najprv**: či Pi skúša najprv SD kartu, SSD alebo USB disk;
- aktualizácia **zavádzača**, vlastného spúšťacieho programu Pi;
- rýchlejší procesor (len s dobrým chladením) a ďalší hardvér, napríklad zvuková karta, infračervený prijímač či modul hodín.

Väčšina zmien sa prejaví po reštarte.

## Výkon
<!-- pages: performance -->
Na stránke *Spustenie a rýchlosť*.

Pozrite si teplotu, na Pi 5 dajte USB zariadeniam viac prúdu (len s oficiálnym 27 W zdrojom alebo 5 A zdrojom) alebo nastavte ventilátor puzdra.

**Zabudnúť zmeny pri reštarte** pri každom reštarte vráti Pi do pôvodného stavu, napríklad v učebni. Všetko, čo uložíte po zapnutí, sa pri ďalšom reštarte stratí, aj dokumenty a fotky v domovskom priečinku. Súbory na USB disku ostanú. Vypnete to na tej istej stránke; aj to chce reštart.

## Rozšírené
<!-- pages: advanced risky -->
To, čo potrebuje len málokto. Ak neviete, čo nastavenie robí, nechajte ho tak.

Prvá časť je neškodná: prihlásenie cez sériový kábel, názvy sieťových adaptérov, spúšťanie či inštalácia zo siete a starý televízor. **Spúšťať zo siete** niečo robí, len keď na žiadnom disku nie je systém.

V časti **Môže uškodiť** vás chyba môže stáť systém, preto každé nastavenie povie, čo sa môže pokaziť, a spýta sa ešte raz. Najprv zálohujte.

- **Obnoviť zavádzač** pomôže, keď sa Pi po zmene spúšťacieho programu zle spúšťa.
- **Testovacie verzie (beta)** prinášajú nedokončené aktualizácie. K starým verziám sa nedá jednoducho vrátiť.
- **Správca bez hesla** dovolí každému programu meniť celé Pi. Zapnutie pýta heslo, vypnutie nie.

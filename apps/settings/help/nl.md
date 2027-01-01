# Hulp bij Instellingen

## De weg vinden
Instellingen begint met het overzicht: deze Pi, wat aandacht vraagt (zoals updates, of een schijf die bijna vol is), en hoe je netwerk, geluid en uiterlijk nu zijn ingesteld. Klik op een regel om die te wijzigen.

![Het overzicht van Instellingen](images/overview-nl.png)

- **Typ wat je zoekt** in het zoekveld, bijvoorbeeld "wifi" of "wachtwoord". Enter opent het eerste resultaat. Het zoekveld staat op elke pagina boven de lijst.
- Ook Compass (**Super+Spatie**) vindt deze pagina's: typ het woord daar en open de pagina meteen.
- Klik op een pagina om haar te openen. Alle groepen blijven links staan, en de open groep laat haar pagina's zien.
- Met **Overzicht**, bovenaan de lijst, ga je terug naar het begin.

Met het toetsenbord: de pijltjes kiezen een pagina, Enter opent haar, **Alt+Links** gaat terug, **Ctrl+F** zoekt en **F1** opent deze hulp. De knop **?** opent de hulp over de pagina waarop je bent.

## Uiterlijk
<!-- pages: appearance -->
- **Licht of donker**: *Automatisch* is donker van zonsondergang tot zonsopkomst. De plaats is de stad van je tijdzone; een tijdzone zonder stad is donker van 20:00 tot 7:00.
- **Thema**: kleurt de bovenbalk, het Dock, vensters en apps, met een passende achtergrond.
- **Tekstgrootte** en **Achtergrond**: het landschap van het thema, of een eigen afbeelding uit de map Afbeeldingen.
- **Dock**: *Standaardapps terugzetten* maakt je wijzigingen aan het Dock ongedaan. Een app toevoegen of weghalen doe je met de rechtermuisknop in het Dock.
- **Prullenmand**: kies of hij in het Dock of op het bureaublad staat. In Bestanden staat hij altijd.

![De pagina Uiterlijk](images/appearance-nl.png)

## Eigen thema's
**Kleuren veranderen…** (op de pagina Uiterlijk) maakt een eigen thema van het thema dat je nu hebt:

1. Begin met de **themakleur**: schuif *Kleur*, *Sterkte* en *Helderheid*, of typ een kleurcode zoals `#B8304F`. Alle andere kleuren gaan mee.
2. Nog niet goed? Klik op een ander bolletje en verander die kleur ook. Die gaat dan niet meer mee. *Dag* en *Nacht* laten beide landschappen zien.
3. Typ een naam en kies **Bewaren als mijn thema**. Het thema staat naast de ingebouwde en wordt meteen gebruikt. Later veranderen? Kies weer *Kleuren veranderen…* en houd dezelfde naam.

![De kleuren van een thema veranderen](images/theme-editor-nl.png)

Waar de kleuren voor zijn:

- **Themakleur**: knoppen en wat gekozen is. Witte tekst moet erop te lezen zijn.
- **Donkere tint** en **lichte tint**: gekleurde tekst, en de rustige achtergrond daarachter.
- **Lucht**, **zon** en **heuvels**: het landschap overdag. 's Nachts, in de donkere modus, heeft het eigen kleuren, met een maan.

Met het kruisje op het plaatje van je thema verwijder je het.

**Een thema delen**: *Het thema bewaren als bestand* maakt een themabestand dat je aan iemand kunt geven. Met **Een thema toevoegen** voeg je zo'n bestand toe. Er staan alleen een naam en kleuren in, dus proberen is veilig.

## Schermen
<!-- pages: screens -->
Kies voor elk scherm de **resolutie**, de **grootte van tekst en knoppen** en de **draaiing**. Heb je twee schermen, sleep ze dan naar waar ze op je bureau staan, kies het **hoofdscherm** (met de bovenbalk en het Dock), of **spiegel** ze zodat beide hetzelfde tonen, bijvoorbeeld voor een beamer.

Een scherm dat je aansluit werkt meteen, naast de andere en met tekst van een passende grootte (★). Wat je wijzigt, wordt **onthouden voor deze schermen**: thuis, op het werk en met een beamer kan het anders zijn. Na een wijziging wordt gevraagd of het beeld goed is; zonder antwoord wordt het na 15 seconden weer zoals het was.

**Super+P**, of de toets met een scherm, wisselt tussen de schermen naast elkaar, hetzelfde op elk scherm, alleen het andere scherm en alleen het eigen scherm. **Automatisch indelen** begint opnieuw.

Op een Raspberry Pi 4 maakt **4K met 60 beelden per seconde** een 4K-scherm op de eerste HDMI-aansluiting vloeiender.

## Wifi en netwerk
<!-- pages: network -->
Onder **Wifi-netwerken in de buurt** kies je een netwerk: klik erop en typ het wachtwoord. Een slotje betekent dat er een wachtwoord nodig is; van een netwerk dat *bekend* is, heeft de Pi dat nog. Het **snelpaneel** rechtsboven in beeld toont dezelfde netwerken. Verder vind je hier:

- de **naam** van de Pi en zijn **adres**, met een code die je met je telefoon kunt scannen;
- de wifi-netwerken die de Pi kent: het eerste uit de lijst dat in de buurt is, wordt gebruikt; je kunt ze vergeten, of verbinden met een **verborgen netwerk**;
- het **wifi-land**;
- **Wifi spaart stroom**: zet dit uit als de wifi wegvalt;
- een **vast adres**, voor een Pi die als server werkt. Met een verkeerd adres kun je alleen nog met een scherm en toetsenbord bij de Pi.
- een **eigen adres**, voor een kabel rechtstreeks naar een andere computer, en een **proxyserver**, als je school of bedrijf daarom vraagt.

## VPN
<!-- pages: vpn -->
Met een VPN gaat deze Pi via de server van een VPN-aanbieder het internet op, of bereikt hij van elders het netwerk van je werk of je huis. Er kan er één tegelijk verbonden zijn.

Download het bestand van je aanbieder (WireGuard, `.conf`, of OpenVPN, `.ovpn`) en klik op **Kies een bestand…**. Horen er losse certificaten bij? Bewaar die in dezelfde map. Klik na het toevoegen op **Verbind**; een schildje in de bovenbalk laat zien dat het aan staat. Bij WireGuard kun je alles ook **Met de hand…** invullen.

- Opdrachten in het bestand worden nooit uitgevoerd; Instellingen zegt welke zijn weggelaten.
- Je sleutels en wachtwoord worden zo bewaard dat alleen het systeem ze kan lezen. Het bestand kun je daarna weggooien.
- Gaat al het verkeer door het VPN, dan gaat er niets omheen zolang het verbonden is. Valt de verbinding weg, dan gaat je verkeer weer de gewone weg.
- Bij OpenVPN kies je of al het verkeer erdoor gaat, of alleen dat voor het netwerk van het VPN.
- Wat je bij **Op afstand** hebt aangezet, is ook via het VPN bereikbaar. De firewall houdt de rest tegen.

## Online accounts
<!-- pages: accounts -->
Log één keer in, en **Mail** en **Agenda** gebruiken het account. Kies de soort bij **Account toevoegen**:

- **Google**: je logt in in je browser. Instellingen ziet je wachtwoord nooit.
- **iCloud**: mail en agenda samen, met een appspecifiek wachtwoord. Maak er een op account.apple.com, bij Inloggen en beveiliging. Het wachtwoord van je Apple Account werkt niet.
- **Nextcloud**: de agenda's, met een app-wachtwoord uit Instellingen → Beveiliging in je Nextcloud.
- **Andere mail** en **Andere agenda**: elke provider met IMAP of CalDAV. De mailservers worden vanzelf gevonden; daarvoor gaat alleen het deel na de @ naar de lijst van Thunderbird. Niet gevonden? Gebruik **Servers zelf invullen…**.

Het wachtwoord wordt eerst geprobeerd, en alleen over een beveiligde verbinding. Het staat in de sleutelbos van deze Pi, niet in een bestand. Bij een account met allebei kun je kiezen: **Gebruiken in Mail** en **Gebruiken in Agenda**.

Wachtwoord veranderd? Klik op **Nieuw wachtwoord…**. Een account verwijderen haalt het van deze Pi; je mail en afspraken blijven bij de provider.

Microsoft (Outlook, Hotmail) staat er niet bij: Microsoft wil een manier van inloggen die Mail niet heeft. Lees die mail in de browser. Contacten en bestanden van een account worden niet gebruikt.

## Mail: ongelezen mail en instellingen
**Nog niet gelezen** is een mail in vette letters met een gekleurde streep ervoor. Een mail telt als gelezen zodra je hem opent. Wil je hem voor later bewaren, klik er dan met de rechtermuisknop op en kies **Markeren als ongelezen**.

De instellingen zitten in Mail zelf: klik op de knop met de drie streepjes en dan op **Voorkeuren**.

- **Volgend bericht automatisch selecteren** staat hier uit. Staat het aan, dan opent Mail de nieuwste mail vanzelf, en die telt dan als gelezen.
- **Berichtvoorbeeld weergeven** toont de eerste woorden van elke mail in de lijst.
- **Controleren op nieuwe e-mail indien gesloten** meldt nieuwe mail ook als het venster dicht is. Mail blijft dan draaien en gebruikt wat geheugen.
- **Accounts**, in hetzelfde menu, bevat je ondertekening en hoeveel oude mail wordt opgehaald.

**Worden de afbeeldingen in een mail niet getoond?** Dat is met opzet: door ze te laden ziet de afzender dat je de mail leest. Klik op **Tonen** als je de afzender vertrouwt.

## Toegang van buiten
<!-- pages: access -->
- **SSH** en **VNC**: gebruik deze Pi vanaf een andere computer, met een terminal of met het hele bureaublad.
- **Mappen delen**: open een map van deze Pi op een Mac of pc. Kies eerst een **wachtwoord voor delen** (een ander dan je inlogwachtwoord), dan **Kies een map…** en of anderen alleen mogen bekijken of ook bestanden mogen wijzigen.

Op een Mac zie je de Pi in de Finder onder *Netwerk*; in Windows typ je `\\` en de naam van de Pi in de adresbalk van Verkenner.

**Verbindt VNC niet meer, of zegt je VNC-app dat dit een andere Pi is?** Die app kan nog de Pi van vóór een nieuwe installatie of een nieuwe naam onthouden. Haal de Pi daar uit de lijst en maak verbinding met de naam op de pagina **Netwerk**. Heb je niets veranderd, accepteer de waarschuwing dan niet.

**Kopiëren en plakken via VNC** werkt in beide richtingen, als je VNC-app zijn klembord deelt. Komt er niets aan, zoek dan in de instellingen van die app naar *klembord* of *clipboard*. Sommige oudere apps geven alleen West-Europese letters door, en geen emoji.

![De pagina Op afstand](images/access-nl.png)

## Firewall
<!-- pages: firewall -->
Op de pagina *Toegang van buiten*.

De **firewall** houdt verbindingen van andere computers tegen. Wat je bij **Op afstand** aanzet (SSH, VNC, gedeelde mappen) blijft bereikbaar, en printers en luidsprekers blijven werken. Een server die je zelf hebt geïnstalleerd, is niet bereikbaar zolang de firewall aan staat. Heb je zelf al een firewall ingesteld? Dan blijft die zoals hij is, en werkt de schakelaar niet.

## Geluid
<!-- pages: sound -->
Kies waar het geluid uitkomt en welke microfoon wordt gebruikt, stel het volume en de balans tussen links en rechts in, en het volume per app zolang die speelt. Het **waarschuwingsgeluid** klinkt als er een melding binnenkomt.

![De pagina Geluid](images/sound-nl.png)

## Bluetooth
<!-- pages: bluetooth -->
**Een apparaat toevoegen:** zet het in de koppelstand (zie de handleiding ervan) en klik op **Koppel** ernaast. Vraagt het om een code, dan verschijnt de vraag rechtsboven in beeld.

Een apparaat dat je al hebt, kun je verbinden of verbreken, een andere naam geven of **Vergeten**. Wil je een vergeten apparaat weer gebruiken, koppel het dan opnieuw.

## Muis en toetsenbord
<!-- pages: input -->
Stel in hoe snel de aanwijzer beweegt en hoe snel je moet dubbelklikken, kies natuurlijk scrollen (zoals op een telefoon) en wissel de knoppen voor linkshandig gebruik. Voor het toetsenbord: hoe snel een ingedrukte toets gaat herhalen. De toetsenbord**indeling** vind je bij *Taal en tijd*.

Is er een **touchpad**, dan heeft die een eigen snelheid en scrolrichting: tikken om te klikken (twee vingers: rechtsklikken), tikken en slepen, hoe je rechtsklikt door hem in te drukken, negeren tijdens het typen, en uitzetten zolang er een muis is aangesloten. Scrollen doe je met twee vingers. Knijpen om te zoomen werkt in apps die dat kunnen, zoals de browser; vegen met drie of vier vingers om van venster te wisselen kan niet.

**Toetsen voor helderheid, geluid en media** op een toetsenbord werken vanzelf en laten even zien wat er veranderde. De mediatoetsen bedienen wat er speelt, zoals Muziek of een video in de browser. De toets voor de vliegtuigstand zet wifi en Bluetooth uit en weer aan.

**Kopiëren en plakken** werkt overal hetzelfde: selecteer tekst en druk op **Ctrl+C** om te kopiëren, **Ctrl+X** om te knippen en **Ctrl+V** om te plakken, of klik met rechts voor een menu (met het toetsenbord: de Menu-toets of Shift+F10). In de terminal is het **Ctrl+Shift+C** en **Ctrl+Shift+V**. Wat je hebt gekopieerd blijft als je het programma sluit waar het uit komt, tot je iets anders kopieert of uitlogt. Een wachtwoord kun je niet uit zijn veld kopiëren, en wat een wachtwoordbeheerder kopieert wordt niet bewaard.

## Sneltoetsen
<!-- pages: shortcuts -->
Op de pagina *Muis en toetsenbord*.

Klik op een sneltoets en druk de nieuwe toetsen in. **Esc** annuleert en **Backspace** zet de sneltoets uit. Gebruik Super, Ctrl of Alt samen met een andere toets. Onder **Een app starten** geef je een app een eigen sneltoets.

Handige sneltoetsen: **Super+Spatie** opent Compass, **Super+D** toont het bureaublad, **Super+L** vergrendelt het scherm.

## Printers
<!-- pages: printers -->
Printers op je netwerk of via USB worden vanzelf gevonden. Klik op **Printer toevoegen…** en dan op **Toevoegen** naast die van jou. Hier print je ook een **testpagina**, maak je een printer **standaard**, zie je de inkt en annuleer je printopdrachten.

Staat hij er niet bij? Kijk of de printer aan staat, en met USB of op hetzelfde netwerk als de Pi is aangesloten.

## Standaardapps
<!-- pages: defaults -->
Kies welke app webpagina's, e-mail, muziek, video, afbeeldingen en tekst opent. Onder **Eén bestandstype** kies je voor één soort bestand een andere app. RTF-bestanden openen in LibreOffice Writer als dat geïnstalleerd is, en anders in **Teksteditor**.

Daaronder kies je wat er gebeurt **als je een schijf aansluit**: een melding, openen in Bestanden, of niets. De schijven zelf vind je in de app **Schijven**: openen, uitwerpen, een andere naam geven en formatteren.

## Meldingen
<!-- pages: notifications -->
- **Niet storen**: geen pop-ups en geen geluid. Meldingen wachten in het snelpaneel rechtsboven.
- **Op het vergrendelscherm tonen**: iedereen die het scherm ziet, kan dan de app en de titel lezen.
- **Apps**: zet de meldingen van één app uit. Een app verschijnt hier na zijn eerste melding.
- **Getallen in het Dock**: een pictogram toont hoeveel nieuwe meldingen de app heeft, tot je de app of het snelpaneel opent. Mail toont de ongelezen mails, zoals Mail ze het laatst zag. Er zijn geen getallen bij *Niet storen*, of voor een app die hier uit staat.

## Mensen
<!-- pages: users -->
Voeg mensen toe, verwijder ze, wijzig namen en wachtwoorden, en zet mensen in **groepen** die extra rechten geven. Om iets te wijzigen klikt een beheerder eerst op **Ontgrendel** met het eigen wachtwoord. Een *beheerder* kan de hele Pi aanpassen; een *standaardgebruiker* kan de Pi gebruiken, maar niet de instellingen wijzigen.

## Inloggen
<!-- pages: system -->
Op de pagina *Mensen*.

Wijzig je **wachtwoord** en kies of de Pi erom vraagt bij het starten. Met *Toch om het wachtwoord vragen* start de Pi vanzelf, maar met het vergrendelscherm.

Wil iemand anders de Pi even gebruiken? Vergrendel het scherm en kies rechtsonder **Van persoon wisselen**. Je programma's blijven open en niemand anders kan erbij; muziek speelt door tot iemand anders is ingelogd. Kies op het inlogscherm je eigen naam om verder te gaan waar je was. Voordat de Pi opnieuw start of uitgaat, zegt hij wie er nog ingelogd is.

Kijk je via **VNC**? Dan stopt de verbinding als de ander inlogt. Maak opnieuw verbinding met de gebruikersnaam en het wachtwoord van wie er op het scherm is.

## Aan/uit en vergrendelen
<!-- pages: power -->
Kies na hoeveel tijd het scherm uitgaat, wanneer om je wachtwoord wordt gevraagd en wat de **aan/uit-knop** doet. De knop een paar seconden ingedrukt houden zet de Pi altijd uit. **Super+L** vergrendelt het scherm meteen.

Bij een Pi zonder beeldscherm, die je via VNC gebruikt, valt er niets uit te zetten: het scherm blijft aan en vergrendelt wel op het gekozen moment.

Met **Helemaal uit na het afsluiten** gebruikt de Pi bijna geen stroom als hij uit staat. Gebruik dit niet met een uitbreidingskaart die altijd stroom nodig heeft.

## Toegankelijkheid
<!-- pages: accessibility -->
Maakt de Pi makkelijker om te zien, te horen en op te typen.

- **Zien**: hoog contrast, grotere tekst, een grotere aanwijzer en een vergrootglas: houd **Super** (de Windows-toets) ingedrukt en scroll. **Minder beweging** zet animaties uit.
- **Luisteren**: de schermlezer Orca leest voor waar je met Tab en de pijltjes komt. Hij wordt geïnstalleerd als je hem voor het eerst aanzet.
- **Typen**: een schermtoetsenbord; met *plaktoetsen* druk je Shift, Ctrl of Alt vóór de andere toets in plaats van tegelijk; met *trage toetsen* telt een toets pas als je hem even ingedrukt houdt. Met **Altijd bij een aanraakscherm** komt het toetsenbord vanzelf.

## Over deze Pi
<!-- pages: about -->
Het model van je Pi, het geheugen en de versies van het systeem en Lychee Desktop. **Market openen** brengt je naar de updates, van het systeem en de apps.

## Taal en tijd
<!-- pages: region -->
Kies de **taal** voor menu's, datums en getallen, het **toetsenbord**, de **tijdzone** en het wifi-land. De datum en tijd zet je in de kalender onder de klok.

De **Klok** is 24-uurs (14:30) of 12-uurs (2:30 PM), en de **Eerste dag van de week** is maandag, zaterdag of zondag. *Automatisch* doet wat je taal doet. Beide werken meteen: in de bovenbalk, de kalender en op het vergrendel- en inlogscherm. GNOME Agenda volgt ook de 12 of 24 uur, maar begint de week zoals je taal dat doet.

## Starten en snelheid
<!-- pages: boot -->
Voor wat er gebeurt als de Pi start:

- opstarten naar het bureaublad of naar een tekstscherm, met een plaatje of met tekst;
- **Logboeken bewaren na een herstart**, om uit te zoeken waarom de Pi vastliep;
- **Nu gestart vanaf**: de schijf waar de Pi nu van draait;
- **Eerst proberen**: of de Pi eerst de SD-kaart, de SSD of een USB-schijf probeert;
- de **bootloader** bijwerken, het eigen startprogramma van de Pi;
- een snellere processor (alleen met goede koeling), en extra hardware zoals een geluidskaart, infraroodontvanger of klokmodule.

De meeste wijzigingen werken na een herstart.

## Prestaties
<!-- pages: performance -->
Op de pagina *Starten en snelheid*.

Bekijk de temperatuur, geef USB-apparaten op een Pi 5 meer stroom (alleen met de officiële voeding van 27 W of een van 5 A), of stel een behuizingsventilator in.

**Wijzigingen vergeten bij herstart** brengt de Pi bij elke herstart terug naar hoe hij was, bijvoorbeeld in een klaslokaal. Alles wat je daarna bewaart, is bij de volgende herstart weg, ook documenten en foto's in je persoonlijke map. Bestanden op een USB-schijf blijven. Je zet het op dezelfde pagina weer uit; ook dat vraagt een herstart.

## Geavanceerd
<!-- pages: advanced risky -->
Wat maar weinig mensen nodig hebben. Laat een instelling zoals die is als je niet weet wat hij doet.

Het eerste deel kan geen kwaad: inloggen via een seriële kabel, de namen van netwerkadapters, starten of installeren via het netwerk, en een oude televisie. **Starten vanaf het netwerk** doet alleen iets als er op geen enkele schijf een systeem staat.

Onder **Kan kwaad** kan een fout je het systeem kosten. Daarom zegt elke instelling wat er mis kan gaan en vraagt die het nog een keer. Maak eerst een back-up.

- **De bootloader terugzetten** helpt als de Pi slecht start na een wijziging in zijn startprogramma.
- **Testversies (bèta)** geeft updates die nog niet af zijn. Je kunt niet zomaar terug naar de oude versies.
- **Beheerder zonder wachtwoord** laat elk programma de hele Pi veranderen. Voor aanzetten is je wachtwoord nodig, voor uitzetten niet.

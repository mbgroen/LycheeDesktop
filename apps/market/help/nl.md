# Hulp bij Markt

## Apps zoeken en installeren
<!-- pages: picks all internet office graphics media education programming games tools -->
In Markt haal je software voor je Pi. **Aanraders** is een korte lijst met goede apps; de groepen links tonen de rest, en *Zoek apps…* vindt een app op naam of op wat hij doet.

![Markt met de aanraders](images/recommended-nl.png)

Klik op een app om erover te lezen en dan op **Installeren**. Met **Openen** start je een app die je hebt geïnstalleerd. Voor installeren is internet nodig.

Bovenaan de **Aanraders** staat de **App van de week**: elke week een andere. Met de knop op een kaart installeer of open je een app meteen.

Je kunt meteen de volgende app kiezen: Markt doet alles na elkaar. Een app die aan de beurt moet komen zegt **Wacht**; klik daarop om hem er weer uit te halen. De regel onderaan zegt wat er bezig is en hoeveel er wachten; klik erop voor de lijst, bovenaan **Geïnstalleerd**. Je kunt Markt sluiten: het gaat door, en je krijgt een melding als alles klaar is. Lukt er één niet, dan gaat de rest door en staat de reden bij die app. Ook verwijderen en updates gaan in de wachtrij; een pakket uit een bestand vraagt je wachtwoord en kan beginnen als de wachtrij klaar is.

## Een app verwijderen
<!-- pages: installed lychee -->
Onder **Geïnstalleerd** staan de apps die je met Markt hebt toegevoegd, ook die uit een bestand. Open er een en klik op **Verwijderen**, en dan op **Echt verwijderen?** om te bevestigen. Bij elke app staat waar die vandaan komt: een softwarebron, zoals Debian of Raspberry Pi, of een bestand.

Onder **Van Lychee** staan de apps van Lychee Desktop zelf die je kunt missen: Foto's, Muziek, Camera Studio, Pi Lab en Pit Crew. Verwijder je er een, of heb je er een uitgezet in de installatie, dan installeer je hem hier weer. Daarvoor heb je een internetverbinding nodig. Je eigen bestanden blijven staan.

## Een pakket uit een bestand installeren
<!-- pages: file -->
Sommige makers bieden hun app aan als bestand dat eindigt op **.deb**. Dubbelklik erop in Bestanden, of kies **Uit een bestand** in Markt en dan **Kies een bestand…**.

Markt laat eerst zien wat erin zit: de naam, de versie, de maker, en wat er verder wordt geïnstalleerd of verwijderd. Daarna typ je je wachtwoord en klik je op **Installeren**.

- Een pakket kan alles op je Pi veranderen, en Debian en Lychee hebben het niet gecontroleerd. Installeer alleen pakketten van makers die je vertrouwt.
- Kies op een website het bestand voor **arm64**. Een bestand voor **amd64** is voor een gewone pc.
- Verwijderen: open het onder **Geïnstalleerd**, of kies het bestand opnieuw. Een pakket dat niet in het menu staat, vind je daar ook, onder zijn eigen naam.

## Apps van Flathub
**Flathub** is een grote verzameling apps, vaak rechtstreeks van de makers en nieuwer dan die van Debian. Zet **Apps van Flathub tonen** aan om ze tussen de andere apps te zien, met *Flathub* en hun grootte op de kaart. Zolang je dat niet doet en er geen app van installeert, wordt er niets van opgehaald.

- De schakelaar staat bij **Softwarebronnen**, dat je ziet als **Geavanceerd** aan staat.
- Hebben Debian en Flathub allebei een app, dan staat hij er één keer. Open hem en kies bij **Welke versie**. Die van Debian is vooraf gekozen en vaak kleiner; die van Flathub is vaak nieuwer. De twee delen hun instellingen niet.
- De eerste app brengt ook onderdelen mee die apps van Flathub delen, vaak 1 GB. Markt zegt vooraf hoeveel het is en of er ruimte voor is.
- Open een app om te zien of Flathub heeft gecontroleerd wie hem maakte, en wat hij mag gebruiken, zoals je bestanden of het internet.
- De apps zijn alleen voor jou, niet voor andere mensen op deze Pi, en vragen geen wachtwoord.
- Verwijder je er een, dan blijven de instellingen staan, tenzij je anders kiest. Gedeelde onderdelen die geen andere app nodig heeft, kunnen mee weg.

## 3D-printen met OrcaSlicer
**OrcaSlicer** maakt van een 3D-model een bestand dat je printer begrijpt. Het komt van Flathub, dus je vindt het pas als **Apps van Flathub tonen** aan staat; dan staat het ook bij de **Aanraders**. De namen van de knoppen staan hier in het Engels.

1. De eerste keer vraagt het iets over SSL-certificaten: kies **Yes**. Kies daarna je regio, je printer (bijvoorbeeld *Bambu Lab*) en je filament. De *Bambu Network plug-in* heb je niet nodig.
2. Dubbelklik in Bestanden op een STL-, 3MF- of STEP-bestand en klik op **Slice plate**.
3. Klik op het pijltje naast **Print plate**, kies **Export plate sliced file** en klik op de knop. Bewaar het bestand op een USB-stick. Steek die in de printer en kies het bestand op het scherm van de printer.

- Een printer van Bambu Lab leest een stick met FAT32 of exFAT. Met de app Schijven kun je een stick zo formatteren.
- Rechtstreeks van een Pi naar een printer van Bambu Lab sturen kan niet: Bambu Lab wil dat dit via Bambu Connect gaat, en dat is er nog niet voor Linux (januari 2027). Gebruik de stick, of open het bestand op een computer met Bambu Studio.

## Updates
<!-- pages: updates -->
Alles wat bijgewerkt kan worden staat hier bij elkaar: je apps, het systeem, Lychee Desktop en de **bootloader** (het eigen startprogramma van de Pi).

![De pagina Updates](images/updates-nl.png)

- **Alles bijwerken** installeert alles.
- **Updates automatisch installeren** doet het elke dag op de achtergrond. De bootloader wordt alleen bijgewerkt als je *Alles bijwerken* kiest.
- Soms vraagt Markt je de Pi te **herstarten** om het af te maken.
- Vergeet de Pi wijzigingen bij elke herstart (Instellingen → Starten en snelheid), dan wachten updates tot je dat uitzet.

## Alle pakketten
<!-- pages: packages -->
Voor wie dat wil: zet linksonder **Geavanceerd** aan om in alle pakketten te zoeken, ook die geen app zijn, zoals bibliotheken en hulpmiddelen voor de terminal. Voor dagelijks gebruik heb je dit niet nodig.

## Softwarebronnen
<!-- pages: sources -->
Ook onder **Geavanceerd**: **Softwarebronnen** laat zien waar software en updates vandaan komen. Bij de bronnen die Lychee nodig heeft staat **Vereist**; de andere kun je uitzetten.

Met **Opties**, bij Debian en Raspberry Pi, zet je onderdelen van die bronnen aan of uit: aanvullende software, tussentijdse updates, testupdates en broncode. Bij elk staat waar het voor is. Staat **Broncode** aan, dan haalt `apt source naam` in de Terminal de broncode van een pakket op. Wat elke Pi nodig heeft, staat altijd aan.

Sommige makers hebben een eigen bron, zodat hun app ook updates krijgt:

1. Zoek op de website van de maker hoe je de app op **Debian** installeert en kopieer de regels voor de terminal.
2. Kies **Bron toevoegen…**, plak ze en klik op **Controleren**. Markt leest ze alleen en voert niets uit.
3. Markt laat zien van wie de bron is en hoeveel pakketten die heeft. Typ je wachtwoord en klik op **Toevoegen**. Installeer daarna de app op naam.

- Wie een bron beheert, kan alles op je Pi veranderen, ook bij elke latere update. Voeg alleen bronnen toe van makers die je vertrouwt.
- **Verwijderen** haalt een bron weg die je hier hebt toegevoegd. Wat je eruit hebt geïnstalleerd blijft, maar krijgt geen updates meer.

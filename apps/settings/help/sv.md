# Hjälp för Inställningar

## Hitta rätt
Inställningar öppnas med översikten: den här Pi:n, det som kräver uppmärksamhet (som uppdateringar eller en disk som nästan är full) och hur nätverk, ljud och utseende är inställda nu. Klicka på en rad för att ändra den.

![Översikten i Inställningar](images/overview.png)

- **Skriv det du söker** i *Sök i inställningar*, till exempel ”wifi” eller ”lösenord”. Enter öppnar första träffen. Sökfältet står ovanför listan på alla sidor.
- Även Compass (**Super+Blanksteg**) hittar de här sidorna: skriv ordet där och öppna sidan direkt.
- Klicka på en sida för att öppna den. Alla grupper står kvar till vänster, och den öppna visar sina sidor.
- **Översikt**, överst i listan, går tillbaka till början.

Med tangentbordet: pilarna väljer sida, Enter öppnar, **Alt+Vänster** går tillbaka, **Ctrl+F** söker och **F1** öppnar hjälpen. Knappen **?** öppnar hjälp om sidan du är på.

## Utseende
<!-- pages: appearance -->
- **Ljust eller mörkt**: *Automatiskt* är mörkt från solnedgång till soluppgång. Platsen är staden i din tidszon; en tidszon utan stad är mörk 20:00–7:00.
- **Tema**: färgar toppraden, Dockan, fönster och appar, med passande bakgrund.
- **Textstorlek** och **Bakgrund**: temats landskap eller en egen bild från mappen Bilder.
- **Dockan**: *Återställ standardapparna* ångrar ändringarna. Högerklicka på en app i Dockan för att lägga till eller ta bort.
- **Papperskorg**: välj om den syns i Dockan eller på skrivbordet. I Filer syns den alltid.

![Sidan Utseende](images/appearance.png)

## Egna teman
**Ändra färgerna…** (sidan Utseende) gör ett tema utifrån det nuvarande:

1. Börja med **Temafärg**: ställ *Färg*, *Styrka* och *Ljushet*, eller skriv en kod som `#B8304F`. De andra färgerna följer med.
2. Inte riktigt bra? Klicka på en annan punkt och ändra även den färgen. Den följer då inte längre. *Dag* och *Natt* visar de två landskapen.
3. Skriv ett namn och välj **Spara som mitt tema**. Det visas bredvid de inbyggda och används direkt. Ändra senare med *Ändra färgerna…* och behåll namnet.

![Ändra färgerna i ett tema](images/theme-editor.png)

Vad färgerna används till:

- **Temafärg**: knappar och valda saker. Vit text måste gå att läsa på den.
- **Mörk nyans** och **Ljus nyans**: färgad text och mjuk bakgrund.
- **Himmel**, **Sol** och **Kullar**: landskapet på dagen. På natten, i mörkt läge, har det egna färger med en måne.

Krysset på bilden av ditt tema tar bort det.

**Dela ett tema**: *Spara temat till en fil* skapar en fil att ge bort. **Lägg till ett tema** lägger till en sådan. Den har bara namn och färger, så det är ofarligt att prova.

## Skärmar
<!-- pages: screens -->
Välj **upplösning**, **storlek på text och knappar** och **rotation** för varje skärm. Med två skärmar drar du dem dit de står, väljer **Huvudskärm** (topprad och Dockan) eller **Spegla skärmarna**, till exempel för en projektor.

En ansluten skärm fungerar direkt, bredvid de andra och med passande textstorlek (★). Inställningarna sparas **för de skärmarna**: hemma, på jobbet och med projektor kan det skilja sig. Efter en ändring frågar den om bilden är bra; utan svar går den tillbaka efter 15 sekunder.

**Super+P**, eller skärmtangenten, växlar mellan skärmar bredvid varandra, samma överallt, bara den andra och bara Pi:ns egen. **Ordna automatiskt** börjar om.

På en Raspberry Pi 4 gör **4K med 60 bilder i sekunden** en 4K-skärm på den första HDMI-kontakten mjukare.

## Wi-Fi och nätverk
<!-- pages: network -->
Under **Wifi-nätverk i närheten** väljer du ett nätverk: klicka på det och skriv lösenordet. Ett lås betyder att det behövs ett lösenord; till ett nätverk som är *känt* har Pi:n det redan. **Snabbpanelen** uppe till höger visar samma nätverk. Här finns också:

- Pi:ns **namn** och **nätverksadress**, med en kod att skanna med telefonen;
- kända wifi-nätverk: det första i listan i närheten används; du kan glömma dem eller ansluta till ett **dolt nätverk**;
- **Wifi-land**;
- **Wi-Fi sparar ström**: stäng av detta när Wi-Fi tappar anslutningen;
- **Fast adress**, för en Pi som är server. Med fel adress krävs skärm och tangentbord för att nå den.
- en **egen adress** för en kabel direkt till en annan dator, och en **proxyserver** när skolan eller företaget kräver det.

## VPN
<!-- pages: vpn -->
Med VPN går Pi:n ut på internet via en VPN-leverantörs server, eller når jobbets eller hemmets nätverk. En i taget.

Ladda ner leverantörens fil (WireGuard, `.conf`, eller OpenVPN, `.ovpn`) och klicka på **Välj en fil…**. Kommer den med separata certifikatfiler, lägg dem i samma mapp. När det lagts till, klicka på **Anslut**; en sköld i toppraden visar att det är på. Med WireGuard kan du även fylla i allt **För hand…**.

- Kommandon i filen körs aldrig; Inställningar säger vilka som utelämnas.
- Nycklar och lösenord sparas så att bara systemet kan läsa dem. Du kan sedan ta bort filen.
- När all trafik går genom VPN:et kommer inget förbi medan det är anslutet. Bryts det går trafiken den vanliga vägen igen.
- Med OpenVPN väljer du om all trafik går genom, eller bara trafiken till VPN:ets nätverk.
- Det du slagit på i **Fjärråtkomst** går att nå via VPN:et. Brandväggen stoppar resten.

## Onlinekonton
<!-- pages: accounts -->
Logga in en gång, så använder **E-post** och **Kalender** kontot. Välj sort under **Lägg till ett konto**:

- **Google**: du loggar in i webbläsaren. Inställningar ser aldrig ditt lösenord.
- **iCloud**: e-post och kalender tillsammans, med ett appspecifikt lösenord. Skapa det på account.apple.com under Inloggning och säkerhet. Lösenordet till ditt Apple-konto fungerar inte.
- **Nextcloud**: kalendrarna, med ett applösenord från Inställningar → Säkerhet i din Nextcloud.
- **Annan e-post** och **Annan kalender**: alla leverantörer med IMAP eller CalDAV. E-postservrarna hittas av sig själva; för det skickas bara delen efter @ till Thunderbirds lista. Hittas de inte? Använd **Servrar för hand…**.

Lösenordet provas först, och bara över en säker anslutning. Det finns i nyckelringen på den här Pi:n, inte i en fil. För ett konto med båda kan du välja **Använd det i E-post** och **Använd det i Kalender**.

Bytt lösenord? Klicka på **Nytt lösenord…**. Att ta bort ett konto tar bort det från den här Pi:n; e-post och möten finns kvar hos leverantören.

Microsoft (Outlook, Hotmail) finns inte med: Microsoft kräver en inloggning som E-post inte har. Läs den e-posten i webbläsaren. Ett kontos kontakter och filer används inte.

## E-post: oläst post och inställningar
**Inte läst än** är ett brev med fet stil och ett färgat streck framför. Ett brev räknas som läst så fort du öppnar det. Vill du spara det till senare, högerklicka på det och välj **Markera som oläst**.

Inställningarna finns i själva E-post: klicka på knappen med de tre strecken och sedan på **Inställningar**.

- **Välj nästa meddelande automatiskt** är av här. När det är på öppnar E-post det nyaste brevet av sig självt, och det räknas då som läst.
- **Visa förhandsvisning av konversation** visar de första orden i varje brev i listan.
- **Kontrollera om det finns ny e-post vid avslut** berättar om ny post även när fönstret är stängt. E-post fortsätter då att köra och använder lite minne.
- **Konton**, i samma meny, har din signatur och hur mycket gammal post som hämtas.

**Visas inte bilderna i ett brev?** Det är med avsikt: när de läses in får avsändaren veta att du läser brevet. Klicka på **Visa** om du litar på avsändaren.

## Åtkomst utifrån
<!-- pages: access -->
- **SSH** och **VNC**: använd Pi:n från en annan dator, i terminal eller med hela skrivbordet.
- **Dela mappar**: öppna en mapp på en Mac eller PC. Välj först ett **Lösenord för delning** (annat än inloggningen), sedan **Välj en mapp…** och om andra bara får titta eller även ändra.

På Mac syns Pi:n i Finder under *Nätverk*; i Windows skriver du `\\` och Pi:ns namn i Utforskarens adressfält.

**Ansluter VNC inte längre, eller säger din VNC-app att det är en annan Pi?** Appen kan fortfarande minnas Pi:n från före en ny installation eller ett nytt namn. Ta bort Pi:n från listan där och anslut till namnet på sidan **Nätverk**. Har du inte ändrat något, godkänn inte varningen.

**Kopiera och klistra in över VNC** fungerar åt båda hållen, om din VNC-app delar sitt urklipp. Kommer inget fram, leta efter *urklipp* eller *clipboard* i appens inställningar. En del äldre appar skickar bara vidare västeuropeiska bokstäver, och inga emojier.

![Sidan Fjärråtkomst](images/access.png)

## Brandvägg
<!-- pages: firewall -->
På sidan *Åtkomst utifrån*.

**Brandväggen** hindrar andra datorer att ansluta. Det du slår på i **Fjärråtkomst** (SSH, VNC, delade mappar) går fortfarande att nå, liksom skrivare och högtalare. En server du installerat själv nås inte när brandväggen är på. Har du en egen brandvägg förblir den som den är och reglaget fungerar inte.

## Ljud
<!-- pages: sound -->
Välj vart ljudet går och vilken mikrofon, ställ volym, balans vänster–höger och volym per app medan den spelar. **Aviseringsljud** spelas när en notis kommer.

![Sidan Ljud](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Lägga till en enhet**: sätt den i parkopplingsläge (se bruksanvisningen) och klicka på **Parkoppla** bredvid. Ber den om en kod visas frågan uppe till höger.

En tillagd enhet kan anslutas, kopplas från, få nytt namn, eller **Glöm enheten**. För att använda den igen måste du parkoppla på nytt.

## Mus och tangentbord
<!-- pages: input -->
Ställ pekarens och dubbelklickets hastighet, välj naturlig rullning (som på telefonen) och byt knappar om du är vänsterhänt. För tangentbordet: när och hur snabbt en tangent upprepas. **Tangentbordslayout** finns under *Språk och tid*.

Finns en **styrplatta** har den egen hastighet och rullning: tryck för att klicka (två fingrar för högerklick), tryck och dra, hur du högerklickar genom att trycka ner den, ignorera vid skrivning och av när en mus är ansluten. Rulla med två fingrar. Nypzoom fungerar i appar som stöder det, som webbläsaren; att byta fönster med tre eller fyra fingrar går inte.

**Tangenterna för ljusstyrka, ljud och media** på ett tangentbord fungerar direkt och visar kort vad som ändras. Mediatangenterna styr det som spelas, som Musik eller en video i webbläsaren. Flygplanstangenten stänger av och slår på wifi och Bluetooth.

**Kopiera och klistra in** fungerar likadant överallt: markera text och tryck på **Ctrl+C** för att kopiera, **Ctrl+X** för att klippa ut och **Ctrl+V** för att klistra in, eller högerklicka för en meny (med tangentbordet: Meny-tangenten eller Skift+F10). I terminalen är det **Ctrl+Skift+C** och **Ctrl+Skift+V**. Det du har kopierat finns kvar när du stänger programmet det kom från, tills du kopierar något annat eller loggar ut. Ett lösenord kan inte kopieras ur sitt fält, och det som en lösenordshanterare kopierar sparas inte.

## Kortkommandon
<!-- pages: shortcuts -->
På sidan *Mus och tangentbord*.

Klicka på ett kortkommando och tryck de nya tangenterna. **Esc** avbryter och **Backsteg** stänger av det. Använd Super, Ctrl eller Alt med en annan tangent. Under **Starta en app** ger du en app ett eget kortkommando.

Några användbara: **Super+Blanksteg** öppnar Kompass, **Super+D** visar skrivbordet, **Super+L** låser skärmen.

## Skrivare
<!-- pages: printers -->
Skrivare i nätverket eller via USB hittas av sig själva. Klicka på **Lägg till skrivare…** och sedan **Lägg till** vid din. Här skriver du även ut en **Testsida**, väljer **Gör till standard**, ser bläcket och avbryter utskrifter.

Inte i listan? Kontrollera att skrivaren är på och ansluten via USB eller till samma nätverk som Pi:n.

## Standardappar
<!-- pages: defaults -->
Välj vilken app som öppnar webbsidor, e-post, musik, video, bilder och text. Under **En filtyp** väljer du en annan app för en viss typ. RTF-filer öppnas i LibreOffice Writer om det är installerat, annars i **Textredigerare**.

Därunder väljer du vad som händer när du ansluter en disk: en notis, öppna den i Filer eller ingenting. Själva diskarna finns i appen **Diskar**: öppna, mata ut, byta namn och formatera.

## Notiser
<!-- pages: notifications -->
- **Stör ej**: inga popup-fönster eller ljud. Meddelanden väntar i snabbpanelen uppe till höger.
- **Visa på låsskärmen**: alla som ser skärmen kan läsa app och rubrik.
- **Appar**: stäng av notiser för en app. En app visas här efter sin första notis.
- **Siffror i Dockan**: en ikon visar hur många nya notiser appen har, tills du öppnar appen eller snabbpanelen. E-post visar olästa mejl, så som appen senast såg dem. Inga siffror visas med *Stör ej* eller för en app som är avstängd här.

## Personer
<!-- pages: users -->
Lägg till och ta bort personer, ändra namn och lösenord och placera dem i **grupper** som ger extra rättigheter. För att ändra något klickar en administratör först på **Lås upp för att ändra** med sitt lösenord. En *administratör* kan ändra allt; en *vanlig användare* kan använda Pi:n utan att ändra inställningarna.

## Inloggning
<!-- pages: system -->
På sidan *Personer*.

Ändra ditt **lösenord** och välj om Pi:n frågar efter det vid start. *Fråga ändå efter lösenord* startar själv, men på låsskärmen.

Vill någon annan använda Pi:n en stund? Lås skärmen och välj **Byt person** längst ned till höger. Dina program förblir öppna och ingen annan kommer åt dem; musiken spelar vidare tills någon annan har loggat in. Välj ditt namn på inloggningsskärmen för att fortsätta där du var. Innan Pi:n startar om eller stängs av säger den vem som fortfarande är inloggad.

Använder du **VNC**? Då avslutas anslutningen när den andra loggar in. Anslut igen med användarnamnet och lösenordet för den som är på skärmen.

## Ström och lås
<!-- pages: power -->
Välj hur länge skärmen är på, när lösenordet krävs och vad **Strömknappen** gör. Håller du in den några sekunder stängs Pi:n alltid av. **Super+L** låser direkt.

En Pi utan skärm som används via VNC har ingen skärm att stänga av: skärmen förblir på och låses ändå vid vald tid.

Med **Helt av efter avstängning** drar Pi:n nästan ingen ström när den är avstängd. Använd det inte med ett tilläggskort som alltid behöver ström.

## Hjälpmedel
<!-- pages: accessibility -->
Gör det lättare att se, höra och skriva.

- **Syn**: hög kontrast, större text, större pekare och förstoringsglas: håll **Super** (Windows-tangenten) och rulla. **Mindre rörelse** stänger av animationer.
- **Hörsel**: skärmläsaren Orca läser upp det du når med Tabb och piltangenterna. Den installeras första gången du slår på den.
- **Skrivning**: skärmtangentbord; *klistriga tangenter* låter dig trycka Skift, Ctrl eller Alt före den andra tangenten; *tröga tangenter* räknar en tangent först när du håller den en stund. Med **Alltid med en pekskärm** kommer tangentbordet av sig självt.

## Om den här Pi:n
<!-- pages: about -->
Pi:ns modell, minne och versionerna av systemet och Lychee Desktop. **Öppna Market** går till uppdateringarna för systemet och apparna.

## Språk och tid
<!-- pages: region -->
Välj **språk** för menyer, datum och tal, **tangentbordslayout**, **tidszon** och wifi-land. Datum och tid ställs i kalendern under klockan.

**Klockan** är 24-timmars (14:30) eller 12-timmars (2:30 PM), och **Veckans första dag** är måndag, lördag eller söndag. *Automatiskt* följer språket. Båda gäller direkt: topprad, kalender, lås- och inloggningsskärm. GNOME Kalender följer även 12- eller 24-timmars, men börjar veckan som språket.

## Start och hastighet
<!-- pages: boot -->
För det som händer vid start:

- starta till skrivbordet eller text, med bild eller text;
- **Behåll loggarna efter en omstart**, för att ta reda på varför Pi:n kraschade;
- **Startad från**: enheten som Pi:n körs från nu;
- **Försök först**: om Pi:n först provar SD-kort, SSD eller USB-disk;
- uppdatera **starthanteraren**;
- snabbare processor (bara med god kylning) och extra maskinvara: ljudkort, infraröd mottagare eller klockmodul.

De flesta ändringar gäller efter omstart.

## Prestanda
<!-- pages: performance -->
På sidan *Start och hastighet*.

Se hur varm Pi:n är, ge USB-enheter mer ström på en Pi 5 (bara med den officiella 27 W-adaptern eller en på 5 A) eller ställ in en chassifläkt.

**Glöm ändringar vid omstart** återställer Pi:n vid varje omstart, till exempel i ett klassrum. Allt du sparar efteråt försvinner, även dokument och foton. Filer på USB finns kvar. Stäng av det på samma sida; det kräver omstart.

## Avancerat
<!-- pages: advanced risky -->
Det som bara några få behöver. Låt en inställning vara om du inte vet vad den gör.

Den första delen är ofarlig: logga in via en seriell kabel, namnen på nätverkskort, starta eller installera via nätverket och en gammal tv. **Starta från nätverket** gör bara något när ingen disk har ett system.

Under **Kan göra skada** kan ett misstag kosta dig systemet, så varje inställning säger vad som kan gå fel och frågar en gång till. Gör en säkerhetskopia först.

- **Återställ starthanteraren** hjälper när Pi:n startar dåligt efter en ändring i startprogrammet.
- **Testversioner (beta)** ger uppdateringar som inte är färdiga. Du kan inte bara gå tillbaka till de gamla versionerna.
- **Administratör utan lösenord** låter alla program ändra hela Pi:n. Att slå på det kräver ditt lösenord, att stänga av det gör det inte.

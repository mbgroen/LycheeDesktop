# Hjälp till Pit Crew

## Fråga något
<!-- pages: chat -->
Skriv din fråga längst ner och tryck på Enter; Skift+Enter börjar en ny rad. Svaret visas medan det skrivs, och **Stoppa** avbryter det. Till vänster finns dina konversationer. **Ny konversation** (Ctrl+N) börjar en tom; papperskorgen tar bort en, men filerna i din mapp blir kvar.

## Lägga till filer och bilder
<!-- pages: chat -->
Klicka på gemet, dra filer till konversationen eller klistra in en kopierad bild. Du ser dem ovanför din fråga och tar bort dem med krysset. Pit Crew får bara en kopia av de filerna, inte mappen de ligger i, och kan inte ändra dem. Det du lägger till skickas till leverantören av modellen. Tar du bort konversationen försvinner kopiorna också.

## Tillåta något
<!-- pages: chat -->
Pit Crew kan skapa och ändra filer i din mapp och köra kommandon där. Det frågar först och visar exakt vad det vill göra.

- **Tillåt**: bara den här gången.
- **Tillåt alltid detta i den här konversationen**: det frågar inte om detta här igen, förrän du klickar på **Fråga igen**.
- **Neka**: det händer inte.

Neka om du är osäker, och fråga Pit Crew vad det är till för.

## Alternativ för en konversation
<!-- pages: options -->
Med **Alternativ** väljer du vad som gäller för den här konversationen. En ny konversation börjar igen med standardvalen.

- **Modell**: modellen för den här konversationen. Alla modeller kan inte titta på bilder.
- **Internet**: **Av**: inget i konversationen kan använda det. **Bara tillägg**: standard; Pit Crew har inget eget internet. **På**: kommandon kan också använda det och skulle kunna skicka ut det som Pit Crew kan läsa. Titta därför noga på vad den frågar.
- **Betänketid**: längre hjälper vid svåra frågor, men tar mer tid och kan kosta mer.
- **Tillägg**: vilka som är med.

Efter en ändring frågar Pit Crew igen om tillåtelse för det som alltid var tillåtet.

## Skaffa en nyckel
<!-- pages: setup -->
Välj en leverantör och klicka på **Skapa en nyckel…**. På webbplatsen skapar du ett konto och en nyckel. Kopiera nyckeln, klistra in den i Pit Crew och klicka på **Kontrollera och spara**. Ge aldrig en nyckel till någon annan.

- **OpenRouter** är gratis: ett konto räcker. Du får ungefär 50 frågor om dagen, och en uppgift kan kräva flera. Leverantören kan ändra antalet.
- **Anthropic** och **OpenAI** tar betalt för det du använder. Ett abonnemang på deras egen app räknas inte här.

En gratismodell är ibland upptagen eller långsam; välj då en annan. En del fungerar bara om du i sekretessinställningarna på OpenRouters webbplats tillåter att dina frågor används för att förbättra dem.

## Vad det kan se
<!-- pages: setup -->
Pit Crew ser bara filerna i mappen du väljer och dem du lägger till en fråga, inte dina andra filer. Den har inget eget internet, om du inte slår på det för en konversation. Det som läses skickas till leverantören. Håll därför lösenord och andras privata saker utanför mappen, och behåll en kopia av filer du inte kan vara utan.

## Lägga till ett tillägg
<!-- pages: extensions -->
Ett tillägg ger Pit Crew något nytt som det kan göra. Klicka på **Lägg till ett tillägg** och klistra in det som dess webbplats anger för andra assistenter: ett kommando, en webbadress eller ett stycke inställningar. Fyll i nyckeln om det behövs en, välj vad det får göra och klicka på **Kontrollera och lägg till**. Pit Crew startar det en gång och visar vad det kan. Om det misslyckas sparas ingenting.

Reglaget slår på och av det. Klicka på ett tillägg för att ändra eller ta bort det. En del behöver ett program först: för ett kommando som börjar med `npx`, installera paketet `npm`.

## Lägga till en tilläggsfil
<!-- pages: extensions -->
En del tillägg är en fil som slutar på `.mcpb`. Dubbelklicka på den i Filer, eller klicka på **Lägg till ett tillägg** och sedan på **Välj en fil…**. Du ser vem som säger sig ha gjort det och vad det kan; ingen har kontrollerat det. Fyll i inställningarna och klicka på **Kontrollera och lägg till**. En nyare fil av samma tillägg ersätter den gamla och behåller dina inställningar.

Sedan är det ett eget tillägg i listan. Klicka på **Inställningar** bredvid för att ändra inställningarna senare eller ta bort det. Själva filen behöver du inte längre.

Behövs Node installerar Pit Crew det med ett klick. En del filer är bara för Mac eller Windows; då säger Pit Crew det. Om en inställning frågar efter en dold fil, till exempel en nyckel för SSH, skriver du var den finns, till exempel `~/.ssh/id_ed25519`: då får tillägget bara läsa den filen.

## Vad ett tillägg får göra
<!-- pages: extensions -->
Ett tillägg är ett program från någon annan, så det är avskärmat. Det ser bara de mappar du väljer och använder bara nätverket när du tillåter det. Dess nycklar finns i nyckelringen. Pit Crew frågar innan det använder ett tillägg; **Tillåt alltid detta i den här konversationen** gäller då för en sak som tillägget kan, inte för alla.

Ett tillägg med en webbadress körs på någon annans dator, och det Pit Crew frågar går dit. Lägg därför bara till ett tillägg som du litar på.

## I terminalen
<!-- pages: terminal -->
Pit Crew fungerar också i en terminal, och från en annan dator över SSH: skriv `pitcrew`. Konversationerna, modellen och tilläggen är desamma som i fönstret. `pitcrew -c` fortsätter din senaste konversation, och `pitcrew "din fråga"` frågar något direkt. Längst ner står tangenterna du kan använda. På själva Pi:n klistrar du in med **Ctrl+V** eller ett högerklick; över SSH med tangenterna i ditt eget terminalprogram. Med **F6** väljer du alternativen för konversationen, och med **Ctrl+O** lägger du till en fil.

När Pit Crew ber om tillåtelse trycker du på **1** för att tillåta, **2** för att alltid tillåta det i den här konversationen eller **3** för att neka. Över SSH kan nyckelringen vara låst: skriv då lösenordet till den, oftast det du loggar in med. Tillägg lägger du till i fönstret.

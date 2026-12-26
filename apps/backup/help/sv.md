# Hjälp för Säkerhetskopia

## Säkerhetskopiera hemmappen
<!-- pages: home -->
I hemmappen finns dina dokument, bilder, musik och inställningarna för dina appar. Anslut ett USB-minne eller en USB-disk, välj den under **Disk för säkerhetskopia** och klicka på **Säkerhetskopiera nu**. Kopian hamnar i mappen *Lychee backup*; resten av disken lämnas i fred.

- Borttagna filer tas även bort ur kopian. Tillfälliga filer och papperskorgen hoppas över.
- **Återställ…** hämtar tillbaka filer. Nyare filer på datorn behålls och inget tas bort.
- **Mata ut** disken innan du tar ut den.
- Du kan också välja en andra, inbyggd disk. Tänk på att går datorn sönder eller blir stulen förloras även den kopian.

## Kopiera hela systemet
<!-- pages: system -->
Kopierar allt till en annan disk som datorn kan starta från: systemet, dina appar och allas filer. Använd det för att byta till en större eller snabbare disk, eller för att ha en i reserv.

- Välj disken. Märke, storlek och innehåll hjälper dig att välja rätt. **Allt på den raderas**, så du får frågan om ditt lösenord.
- En disk som är för liten, eller som systemet använder, kan inte väljas.
- Du kan arbeta vidare medan den kopierar. Om du stoppar går det inte att starta från disken.
- *Raspberry Pi*: kopian kan ligga på en SSD, en USB-disk eller ett minneskort. I Inställningar → Start och hastighet väljer du vad den försöker med först.
- *PC eller bärbar dator*: välj disken i datorns egen startmeny, ofta med F12, F11, F8 eller Esc. Kopian ändrar inget i datorns startordning.
- Den gamla och den nya disken kan vara anslutna samtidigt.

## En dator eller två
- **Den här datorn**: kopian är exakt likadan, även namnet, SSH-nycklarna och VPN-anslutningarna. Det är rätt när du byter disk eller vill ha en i reserv. Använd inte båda samtidigt.
- **En andra**: kopian får en ny identitet i nätverket och nya SSH-nycklar. VPN-anslutningar finns kvar men startar inte av sig själva, eftersom en nyckel ofta bara fungerar för en dator i taget. Ge den andra datorn ett annat namn i Inställningar → Wi-Fi och nätverk.

Brandväggen är likadan i båda. Glömmer datorn ändringar vid varje omstart (Inställningar → Start och hastighet), stäng av det innan du kopierar.

## Vad som inte kan kopieras
Detta kontrolleras innan något raderas. På en PC kan ett system inte kopieras om det

- startar med ett gammalt BIOS i stället för UEFI;
- ligger på en krypterad disk, eller en disk indelad med LVM eller RAID;
- delar disken med andra partitioner, som Windows, eller har hemmapparna på en egen partition.

Växlingsutrymme (swap) blir en fil i kopian. Systemet på installationens USB-minne eller dvd kan inte heller kopieras: installera det först.

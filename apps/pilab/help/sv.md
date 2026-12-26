# Hjälp för Pi Lab

## Stiften
<!-- pages: pins -->
Pi:n har 40 stift för lysdioder, knappar och sensorer. Pi Lab visar alla. Klicka på ett stift för att se vad det gör.

![Pi Lab med stiftkartan](images/pins.png)

För ett GPIO-stift väljer du:

- **Ingång**: mät något, som en knapp.
- **Utgång**: slå något av och på, som en lysdiod.
- **PWM**: dimra en lysdiod eller styr en motors fart.

Med Ingång eller Utgång ser du ett Python-exempel som du kan **kopiera** eller öppna i redigeraren. **Ångra** återställer alla stift som Pi Lab ändrat.

Med tangentbordet går du med **Tab** till stiften och väljer ett med **piltangenterna**.

## Säkerhet
Stiften arbetar med **3,3 volt**. Koppla aldrig 5 volt till ett GPIO-stift och sätt alltid ett motstånd före en lysdiod. Stäng av Pi:n innan du flyttar sladdar om du är osäker.

## Gränssnitt
<!-- pages: interfaces -->
Slå **I²C**, **SPI**, **seriell** och **1-Wire** av eller på: Pi:ns sätt att prata med sensorer och andra delar. Ibland krävs omstart. Till höger ser du vad som är anslutet: sensorer, kamera, HAT (tilläggskort) eller PCIe-enhet.

## De första projekten
<!-- pages: projects -->
Små projekt att börja med, från en blinkande lysdiod till en temperatursensor. Varje säger vad du behöver och hur du kopplar. **Visa på stiftkartan** markerar stiften, och du kan öppna koden i redigeraren.

![De första projekten](images/projects.png)

# Aiuto di Pi Lab

## I pin
<!-- pages: pins -->
Il Pi ha 40 pin a cui collegare LED, pulsanti e sensori. Pi Lab li mostra tutti. Clicca un pin per vedere cosa fa.

![Pi Lab con la mappa dei pin](images/pins.png)

Per un pin GPIO scegli:

- **Ingresso**: misurare qualcosa, come un pulsante.
- **Uscita**: accendere e spegnere qualcosa, come un LED.
- **PWM**: attenuare un LED o regolare la velocità di un motore.

Con Ingresso o Uscita vedi un esempio in Python che puoi **copiare** o aprire nell'editor di codice. **Annulla modifiche** ripristina ogni pin cambiato da Pi Lab.

Con la tastiera, **Tab** porta ai pin e le **frecce** ne scelgono uno.

## In sicurezza
I pin lavorano a **3,3 volt**. Non collegare mai 5 volt a un pin GPIO e metti sempre una resistenza davanti a un LED. Nel dubbio spegni il Pi prima di spostare i fili.

## Interfacce
<!-- pages: interfaces -->
Attiva o disattiva **I²C**, **SPI**, **seriale** e **1-Wire**: modi in cui il Pi parla con sensori e altri componenti. A volte serve un riavvio. A destra vedi cosa è collegato: sensori, una fotocamera, un HAT (scheda aggiuntiva) o un dispositivo PCIe.

## Primi progetti
<!-- pages: projects -->
Piccoli progetti per iniziare, da un LED lampeggiante a un sensore di temperatura. Ognuno dice cosa serve e come collegarlo. **Mostra sulla mappa dei pin** segna i pin da usare, e puoi aprire il codice direttamente nel tuo editor.

![I primi progetti](images/projects.png)

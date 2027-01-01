# Aiuto del Negozio

## Trovare e installare app
<!-- pages: picks all internet office graphics media education programming games tools -->
Nel Negozio trovi il software per il Pi. **Consigliate** è un breve elenco di buone app; i gruppi a sinistra mostrano il resto, e *Cerca app…* trova un'app per nome o funzione.

![Il Negozio con le app consigliate](images/recommended.png)

Clicca un'app per leggerne, poi **Installa**. **Apri** avvia un'app installata. Per installare serve Internet.

In cima ai **Consigliati** c’è l’**App della settimana**: ogni settimana una diversa. Con il pulsante su una scheda installi o apri subito un’app.

Puoi scegliere subito l’app successiva: il Negozio fa tutto una cosa alla volta. Un’app che deve ancora aspettare il suo turno mostra **In attesa**; fai clic lì per toglierla. La riga in basso dice che cosa è in corso e quante aspettano; un clic apre l’elenco, in cima a **Installate**. Puoi chiudere il Negozio: il lavoro continua e arriva una notifica quando tutto è finito. Se una non riesce, le altre continuano e il motivo è indicato accanto a quell’app. Anche rimozioni e aggiornamenti vanno in coda; un pacchetto da un file chiede la tua password e può iniziare quando la coda è finita.

## Rimuovere un'app
<!-- pages: installed lychee -->
In **Installate** ci sono le app aggiunte con il Negozio, anche quelle da un file. Aprine una, clicca **Rimuovi**, poi **Rimuovere davvero?** per confermare. Ognuna indica da dove viene: una fonte di software, come Debian o Raspberry Pi, o un file.

In **Di Lychee** ci sono le app di Lychee Desktop di cui puoi fare a meno: Foto, Musica, Camera Studio, Pi Lab e Pit Crew. Se ne hai rimossa una, o l'hai disattivata durante la configurazione, reinstallala qui. Serve una connessione a Internet. I tuoi file restano.

## Installare un pacchetto da un file
<!-- pages: file -->
Alcuni autori offrono la loro app come file che finisce in **.deb**. Fai doppio clic su di esso in File, oppure scegli **Da un file** nel Negozio e poi **Scegli un file…**.

Il Negozio mostra prima che cosa contiene: il nome, la versione, l’autore e che cos’altro viene installato o rimosso. Poi scrivi la tua password e fai clic su **Installa**.

- Un pacchetto può cambiare tutto sul tuo Pi, e né Debian né Lychee l’hanno controllato. Installa solo pacchetti di autori di cui ti fidi.
- Su un sito web scegli il file per **arm64**. Un file per **amd64** è per un normale PC.
- Per rimuoverlo: aprilo in **Installate**, o scegli di nuovo il file. Anche un pacchetto che non è nel menu si trova lì, con il suo nome.

## App di Flathub
**Flathub** è una grande raccolta di app, molte direttamente dai produttori e più nuove di quelle di Debian. Attiva **Mostra le app di Flathub** per vederle tra le altre, con *Flathub* e la loro dimensione sulla scheda. Finché non lo fai e non ne installi una, non si scarica nulla.

- L’interruttore è in **Fonti di software**, che compare quando **Avanzato** è attivo.
- Quando sia Debian sia Flathub hanno un’app, compare una volta sola. Aprila e scegli in **Quale versione**. Quella di Debian è scelta per prima e spesso più piccola; quella di Flathub è spesso più recente. Le due non condividono le impostazioni.
- La prima app porta anche parti che le app di Flathub condividono, spesso 1 GB. Il Negozio dice prima quanto è e se c’è spazio.
- Apri un’app per vedere se Flathub ha verificato chi l’ha fatta e che cosa può usare, come i tuoi file o Internet.
- Le app sono solo per te, non per le altre persone su questo Pi, e non chiedono la password.
- Se ne rimuovi una, le sue impostazioni restano, a meno che tu scelga diversamente. Anche le parti condivise che nessun’altra app usa si possono togliere.

## Stampare in 3D con OrcaSlicer
**OrcaSlicer** trasforma un modello 3D in un file che la tua stampante capisce. Viene da Flathub, quindi lo trovi quando **Mostra le app di Flathub** è attivo; allora è anche tra le app consigliate. I nomi dei pulsanti qui sono in inglese.

1. La prima volta chiede qualcosa sui certificati SSL: scegli **Yes**. Poi scegli la regione, la stampante (per esempio *Bambu Lab*) e il filamento. Il *Bambu Network plug-in* non serve.
2. In File, fai doppio clic su un file STL, 3MF o STEP e clicca **Slice plate**.
3. Clicca la freccia accanto a **Print plate**, scegli **Export plate sliced file** e clicca il pulsante. Salva il file su una chiavetta USB. Inseriscila nella stampante e scegli il file sul suo schermo.

- Una stampante di Bambu Lab legge chiavette FAT32 o exFAT. Con l’app Unità puoi formattarne una così.
- Inviare direttamente da un Pi a una stampante di Bambu Lab non si può: Bambu Lab richiede Bambu Connect, che per Linux non c’è ancora (gennaio 2027). Usa la chiavetta, o apri il file su un computer con Bambu Studio.

## Aggiornamenti
<!-- pages: updates -->
Tutto ciò che si può aggiornare è qui: le app, il sistema, Lychee Desktop e il **bootloader** (il programma di avvio del Pi).

![La pagina Aggiornamenti](images/updates.png)

- **Aggiorna tutto** installa tutto.
- **Installa aggiornamenti automaticamente** lo fa ogni giorno in background. Il bootloader si aggiorna solo con *Aggiorna tutto*.
- A volte il Negozio chiede di **riavviare il Pi** per completare.
- Se il Pi dimentica le modifiche a ogni riavvio (Impostazioni → Avvio e velocità), gli aggiornamenti aspettano finché non lo disattivi.

## Tutti i pacchetti
<!-- pages: packages -->
Per chi vuole: attiva **Avanzato** in basso a sinistra per cercare in tutti i pacchetti, anche quelli che non sono app, come librerie e strumenti per il terminale. Nell'uso quotidiano non serve.

## Fonti di software
<!-- pages: sources -->
Sempre in **Avanzato**: **Fonti di software** mostra da dove arrivano software e aggiornamenti. Quelle che servono a Lychee riportano **Necessario**; le altre si possono disattivare.

**Opzioni**, per Debian e Raspberry Pi, attiva o disattiva parti di quelle fonti: software aggiuntivo, aggiornamenti intermedi, aggiornamenti di prova e codice sorgente. Ognuna dice a che cosa serve. Con **Codice sorgente** attivo, `apt source nome` nel Terminale scarica il codice sorgente di un pacchetto. Ciò che serve a ogni Pi è sempre attivo.

Alcuni produttori hanno una fonte propria, così anche la loro app riceve aggiornamenti:

1. Cerca sul sito del produttore come si installa su **Debian** e copia le righe per il terminale.
2. Scegli **Aggiungi una fonte…**, incollale e clicca **Controlla**. Il Negozio le legge soltanto e non esegue nulla.
3. Il Negozio mostra di chi è la fonte e quanti pacchetti ha. Scrivi la tua password e clicca **Aggiungi**. Poi installa l’app cercandola per nome.

- Chi gestisce una fonte può cambiare tutto sul tuo Pi, anche a ogni aggiornamento futuro. Aggiungi solo fonti di produttori di cui ti fidi.
- **Rimuovi** toglie una fonte aggiunta qui. Ciò che hai installato da essa resta, ma non riceve più aggiornamenti.

# Aiuto delle Impostazioni

## Orientarsi
Le Impostazioni iniziano con la panoramica: questo Pi, ciò che richiede attenzione (come aggiornamenti o un disco quasi pieno) e come sono impostati ora rete, audio e aspetto. Clicca una riga per cambiarla.

![La panoramica delle Impostazioni](images/overview.png)

- **Scrivi ciò che cerchi** in *Cerca nelle impostazioni*, per esempio «wifi» o «password». Invio apre il primo risultato. Il campo di ricerca è sopra l'elenco in ogni pagina.
- Anche Compass (**Super+Spazio**) trova queste pagine: scrivi lì la parola e apri subito la pagina.
- Clicca una pagina per aprirla. Tutti i gruppi restano a sinistra, e quello aperto mostra le sue pagine.
- **Panoramica**, in cima all'elenco, riporta all'inizio.

Con la tastiera: le frecce scelgono una pagina, Invio la apre, **Alt+Sinistra** torna indietro, **Ctrl+F** cerca e **F1** apre questo aiuto. Il pulsante **?** apre l'aiuto sulla pagina attuale.

## Aspetto
<!-- pages: appearance -->
- **Chiaro o scuro**: *Automatico* è scuro dal tramonto all'alba. Il luogo è la città del tuo fuso orario; un fuso senza città è scuro dalle 20:00 alle 7:00.
- **Tema**: colora barra in alto, Dock, finestre e app, con uno sfondo adatto.
- **Dimensione del testo** e **Sfondo**: il paesaggio del tema o una tua immagine dalla cartella Immagini.
- **Dock**: *Ripristina le app standard* annulla le tue modifiche. Per aggiungere o rimuovere un'app, fai clic destro su di essa nel Dock.
- **Cestino**: scegli se compare nel Dock o sul desktop. In File compare sempre.

![La pagina Aspetto](images/appearance.png)

## I tuoi temi
**Cambia i colori…** (nella pagina Aspetto) crea un tuo tema da quello attuale:

1. Inizia dal **Colore del tema**: sposta *Colore*, *Intensità* e *Luminosità*, o scrivi un codice come `#B8304F`. Gli altri colori lo seguono.
2. Non va ancora? Clicca un altro punto e cambia anche quel colore. Non lo seguirà più. *Giorno* e *Notte* mostrano i due paesaggi.
3. Scrivi un nome e scegli **Salva come mio tema**. Compare accanto a quelli inclusi ed è subito usato. Per cambiarlo poi, scegli di nuovo *Cambia i colori…* e tieni il nome.

![Cambiare i colori di un tema](images/theme-editor.png)

A cosa servono i colori:

- **Colore del tema**: pulsanti e ciò che è scelto. Il testo bianco deve leggersi su di esso.
- **Tinta scura** e **Tinta chiara**: testo colorato e lo sfondo tenue dietro.
- **Cielo**, **Sole** e **Colline**: il paesaggio di giorno. Di notte, in modalità scura, ha colori propri, con la luna.

La croce sull'immagine del tema lo rimuove.

**Condividere un tema**: *Salva il tema in un file* crea un file che puoi dare a qualcuno. **Aggiungi un tema** ne aggiunge uno. Contiene solo un nome e colori, provarlo è sicuro.

## Schermi
<!-- pages: screens -->
Scegli **risoluzione**, **dimensione di testo e pulsanti** e **rotazione** di ogni schermo. Con due schermi, trascinali dove stanno sulla scrivania, scegli lo **Schermo principale** (con barra in alto e Dock) o **duplica gli schermi**, per esempio per un proiettore.

Uno schermo collegato funziona subito, accanto agli altri e con testo di dimensione adatta (★). Ciò che cambi è **ricordato per questi schermi**: a casa, al lavoro e col proiettore può essere diverso. Dopo una modifica ti viene chiesto se l'immagine va bene; senza risposta torna indietro dopo 15 secondi.

**Super+P**, o il tasto con uno schermo, passa tra schermi affiancati, lo stesso su tutti, solo l'altro e solo quello del Pi. **Disponi automaticamente** ricomincia.

Su un Raspberry Pi 4, **4K a 60 immagini al secondo** rende più fluido uno schermo 4K sul primo connettore HDMI.

## Wi-Fi e rete
<!-- pages: network -->
In **Reti Wi-Fi nelle vicinanze** scegli una rete: fai clic e scrivi la password. Un lucchetto indica che serve una password; quella di una rete *conosciuta* il Pi ce l'ha già. Il **pannello rapido** in alto a destra mostra le stesse reti. Qui trovi anche:

- il **nome** del Pi e il suo **indirizzo**, con un codice da scansionare col telefono;
- le reti Wi-Fi conosciute: si usa la prima dell'elenco vicina; puoi dimenticarle o entrare in una **rete nascosta**;
- il **Paese del Wi-Fi**;
- **Il Wi-Fi risparmia energia**: disattivalo se il Wi-Fi cade;
- un **Indirizzo fisso**, per un Pi che fa da server. Con un indirizzo errato lo raggiungi solo con schermo e tastiera.
- un **indirizzo proprio**, per un cavo diretto a un altro computer, e un **server proxy**, se la scuola o l’azienda lo richiede.

## VPN
<!-- pages: vpn -->
Con una VPN il Pi va su Internet dal server di un provider, o raggiunge la rete del lavoro o di casa da fuori. Una alla volta.

Scarica il file del provider (WireGuard, `.conf`, o OpenVPN, `.ovpn`) e clicca **Scegli un file…**. Ci sono certificati separati? Mettili nella stessa cartella. Dopo averla aggiunta, clicca **Connetti**; uno scudo nella barra in alto mostra che è attiva. Con WireGuard puoi anche compilare tutto **A mano…**.

- I comandi nel file non vengono mai eseguiti; le Impostazioni dicono quali hanno omesso.
- Chiavi e password sono salvate in modo che solo il sistema le legga. Poi puoi eliminare il file.
- Quando tutto il traffico passa dalla VPN, nulla la aggira mentre è connessa. Se la connessione cade, il traffico torna alla via normale.
- Con OpenVPN scegli se tutto il traffico vi passa o solo quello della rete della VPN.
- Ciò che hai attivato in **Accesso remoto** si raggiunge anche dalla VPN. Il firewall ferma il resto.

## Account online
<!-- pages: accounts -->
Accedi una volta, e **Posta** e **Calendario** usano l’account. Scegli il tipo in **Aggiungi un account**:

- **Google**: accedi nel browser. Le Impostazioni non vedono mai la tua password.
- **iCloud**: posta e calendario insieme, con una password specifica per le app. Creala su account.apple.com, in Accesso e sicurezza. Quella del tuo account Apple non funziona.
- **Nextcloud**: i calendari, con una password per app da Impostazioni → Sicurezza nel tuo Nextcloud.
- **Altra posta** e **Altro calendario**: ogni fornitore con IMAP o CalDAV. I server di posta si trovano da soli; per questo solo la parte dopo la @ va all’elenco di Thunderbird. Non trovati? Usa **Server a mano…**.

La password viene prima provata, e solo su una connessione sicura. Sta nel portachiavi di questo Pi, non in un file. Per un account con entrambi puoi scegliere **Usalo in Posta** e **Usalo in Calendario**.

Password cambiata? Clicca **Nuova password…**. Rimuovere un account lo toglie da questo Pi; posta e appuntamenti restano dal fornitore.

Microsoft (Outlook, Hotmail) non c’è: Microsoft vuole un accesso che Posta non ha. Leggi quella posta nel browser. Contatti e file di un account non vengono usati.

## Posta: messaggi non letti e impostazioni
**Non ancora letto** è un messaggio in grassetto con una linea colorata davanti. Un messaggio conta come letto appena lo apri. Per tenerlo per dopo, fai clic destro e scegli **Contrassegna come non letto**.

Le impostazioni sono in Posta stessa: fai clic sul pulsante con le tre linee e poi su **Preferenze**.

- **Selezionare automaticamente il messaggio successivo** qui è disattivato. Se è attivo, Posta apre da sola il messaggio più recente, che allora conta come letto.
- **Visualizzare l'anteprima della conversazione** mostra le prime parole di ogni messaggio nell'elenco.
- **Controllare la nuova posta dopo la chiusura** avvisa dei nuovi messaggi anche a finestra chiusa. Posta resta allora in funzione e usa un po' di memoria.
- **Account**, nello stesso menu, contiene la tua firma e quanta posta vecchia viene scaricata.

**Le immagini di un messaggio non si vedono?** È voluto: caricandole, il mittente sa che leggi il messaggio. Fai clic su **Mostra** se ti fidi del mittente.

## Accesso dall’esterno
<!-- pages: access -->
- **SSH** e **VNC**: usare questo Pi da un altro computer, con terminale o con tutto il desktop.
- **Condividi cartelle**: aprire una cartella di questo Pi da un Mac o PC. Scegli prima una **Password di condivisione** (diversa da quella di accesso), poi **Scegli una cartella…** e se gli altri possono solo vedere o anche modificare i file.

Su un Mac il Pi compare nel Finder in *Rete*; su Windows scrivi `\\` e il nome del Pi nella barra degli indirizzi di Esplora.

**VNC non si collega più, o la tua app VNC dice che è un altro Pi?** L'app può ricordare ancora il Pi di prima di una nuova installazione o di un nuovo nome. Togli lì il Pi dall'elenco e collegati al nome nella pagina **Rete**. Se non hai cambiato nulla, non accettare l'avviso.

**Copiare e incollare con VNC** funziona in entrambe le direzioni, se la tua app VNC condivide i suoi appunti. Se non arriva nulla, cerca *appunti* o *clipboard* nelle impostazioni di quell'app. Alcune app più vecchie trasmettono solo lettere dell'Europa occidentale e nessuna emoji.

![La pagina Accesso remoto](images/access.png)

## Firewall
<!-- pages: firewall -->
Nella pagina *Accesso dall’esterno*.

Il **firewall** impedisce agli altri computer di connettersi a questo. Ciò che attivi in **Accesso remoto** (SSH, VNC, cartelle condivise) resta raggiungibile, come stampanti e altoparlanti. Un server installato da te non è raggiungibile col firewall attivo. Hai un tuo firewall? Allora resta com'è e l'interruttore non funziona.

## Audio
<!-- pages: sound -->
Scegli da dove esce l'audio e quale microfono usare, regola volume, bilanciamento tra sinistra e destra e il volume di ogni app mentre suona. Il **Suono di avviso** suona all'arrivo di una notifica.

![La pagina Audio](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Per aggiungere un dispositivo**, mettilo in modalità di abbinamento (vedi il manuale) e clicca **Abbina** accanto. Se chiede un codice, la domanda compare in alto a destra.

Un dispositivo che hai puoi connetterlo, disconnetterlo, rinominarlo o usare **Dimentica questo dispositivo**. Per riusarlo, abbinalo di nuovo.

## Mouse e tastiera
<!-- pages: input -->
Regola la velocità del puntatore e del doppio clic, scegli lo scorrimento naturale (come sul telefono) e scambia i pulsanti per i mancini. Per la tastiera: quando e quanto velocemente un tasto premuto si ripete. Il **layout** è in *Lingua e ora*.

Se c'è un **touchpad**, ha velocità e scorrimento propri: tocca per cliccare (due dita: clic destro), tocca e trascina, come fare clic destro premendolo, ignorarlo mentre scrivi e spegnerlo con un mouse collegato. Scorri con due dita. Lo zoom a due dita funziona nelle app che lo supportano, come il browser; cambiare finestra scorrendo con tre o quattro dita non è possibile.

**I tasti di luminosità, audio e media** di una tastiera funzionano da soli e mostrano cosa è cambiato. I tasti media controllano ciò che suona, come Musica o un video nel browser. Il tasto modalità aereo spegne e riaccende Wi-Fi e Bluetooth.

**Copiare e incollare** funziona ovunque allo stesso modo: seleziona il testo e premi **Ctrl+C** per copiare, **Ctrl+X** per tagliare e **Ctrl+V** per incollare, oppure fai clic destro per aprire un menu (con la tastiera: il tasto Menu o Maiusc+F10). Nel terminale è **Ctrl+Maiusc+C** e **Ctrl+Maiusc+V**. Ciò che hai copiato resta quando chiudi il programma da cui proviene, finché non copi altro o esci dalla sessione. Una password non si può copiare dal suo campo, e ciò che copia un gestore di password non viene conservato.

## Scorciatoie da tastiera
<!-- pages: shortcuts -->
Nella pagina *Mouse e tastiera*.

Clicca una scorciatoia e premi i nuovi tasti. **Esc** annulla e **Backspace** la disattiva. Usa Super, Ctrl o Alt con un altro tasto. In **Avvia un'app** dai a un'app la sua scorciatoia.

Alcune utili: **Super+Spazio** apre Bussola, **Super+D** mostra il desktop, **Super+L** blocca lo schermo.

## Stampanti
<!-- pages: printers -->
Le stampanti di rete o USB si trovano da sole. Clicca **Aggiungi stampante…**, poi **Aggiungi** accanto alla tua. Qui stampi anche una **Pagina di prova**, la rendi **Predefinita**, vedi l'inchiostro e annulli i lavori.

Non è in elenco? Controlla che sia accesa e collegata via USB o alla stessa rete del Pi.

## App predefinite
<!-- pages: defaults -->
Scegli quale app apre pagine web, posta, musica, video, immagini e testo. In **Un tipo di file** puoi scegliere un'altra app per un genere di file. I file RTF si aprono in LibreOffice Writer se è installato, altrimenti in **Editor di testo**.

Sotto scegli cosa succede quando colleghi un'unità: una notifica, aprirla in File o niente. Le unità stesse sono nell'app **Unità**: aprire, espellere, rinominare e formattare.

## Notifiche
<!-- pages: notifications -->
- **Non disturbare**: niente popup né suono. I messaggi aspettano nel pannello rapido in alto a destra.
- **Mostra nella schermata di blocco**: chi vede lo schermo può leggere app e titolo.
- **App**: disattiva le notifiche di un'app. Compare qui dopo la prima notifica.
- **Numeri nel Dock**: un'icona mostra quante nuove notifiche ha la sua app, finché non apri l'app o il pannello rapido. Posta mostra le e-mail non lette, come le ha viste l'ultima volta. Non ci sono numeri con *Non disturbare*, né per un'app disattivata qui.

## Persone
<!-- pages: users -->
Aggiungi persone, rimuovile, cambia nomi e password e mettile in **gruppi** che danno diritti extra. Per modificare, un amministratore clicca prima **Sblocca per modificare** con la sua password. Un *amministratore* può cambiare tutto il Pi; un *utente standard* può usarlo ma non cambiarne le impostazioni.

## Accesso
<!-- pages: system -->
Nella pagina *Persone*.

Cambia la **password** e scegli se il Pi la chiede all'avvio. *Chiedi comunque la password* avvia il Pi da solo, ma con la schermata di blocco.

Qualcun altro vuole usare il Pi per un momento? Blocca lo schermo e scegli **Cambia persona** in basso a destra. I tuoi programmi restano aperti e nessun altro può vederli; la musica continua finché non accede qualcun altro. Nella schermata di accesso scegli il tuo nome per riprendere da dove eri. Prima di riavviarsi o spegnersi, il Pi dice chi ha ancora la sessione aperta.

Usi **VNC**? La connessione termina quando l'altra persona accede. Riconnettiti con il nome utente e la password di chi è sullo schermo.

## Energia e blocco
<!-- pages: power -->
Scegli dopo quanto si spegne lo schermo, quando serve la password e cosa fa il **Pulsante di accensione**. Tenerlo premuto qualche secondo spegne sempre il Pi. **Super+L** blocca subito.

Un Pi senza monitor usato via VNC non ha nulla da spegnere: lo schermo resta acceso e si blocca comunque all'ora scelta.

Con **Del tutto spento dopo l’arresto** il Pi spento non consuma quasi nulla. Non usarlo con una scheda aggiuntiva che ha sempre bisogno di corrente.

## Accessibilità
<!-- pages: accessibility -->
Rende il Pi più facile da vedere, sentire e usare.

- **Vista**: contrasto elevato, testo più grande, un puntatore più grande e una lente: tieni premuto **Super** (il tasto Windows) e scorri. **Meno movimento** disattiva le animazioni.
- **Udito**: il lettore di schermo Orca legge ciò che raggiungi con Tab e frecce. Si installa la prima volta che lo attivi.
- **Scrittura**: una tastiera su schermo; i *tasti permanenti* permettono di premere Maiusc, Ctrl o Alt prima dell'altro tasto invece che insieme; i *tasti lenti* contano un tasto solo se lo tieni un momento. Con **Sempre con uno schermo tattile** la tastiera appare da sola.

## Informazioni sul Pi
<!-- pages: about -->
Il modello del Pi, la memoria e le versioni del sistema e di Lychee Desktop. **Apri Market** porta agli aggiornamenti del sistema e delle app.

## Lingua e ora
<!-- pages: region -->
Scegli la **lingua** di menu, date e numeri, la **tastiera**, il **fuso orario** e il paese del Wi-Fi. Data e ora si impostano nel calendario sotto l'orologio.

L'**Orologio** è a 24 ore (14:30) o 12 ore (2:30 PM), e il **Primo giorno della settimana** è lunedì, sabato o domenica. *Automatico* fa come la lingua. Entrambi valgono subito: barra in alto, calendario e schermate di blocco e accesso. GNOME Calendar segue anche le 12 o 24 ore, ma inizia la settimana come la lingua.

## Avvio e velocità
<!-- pages: boot -->
Per ciò che succede all'avvio:

- avviare nel desktop o in una schermata di testo, con immagine o testo;
- **Conserva i registri dopo un riavvio**, per capire perché il Pi si è bloccato;
- **Avviato da**: l'unità da cui il Pi funziona ora;
- **Prova prima**: se il Pi prova prima scheda SD, SSD o unità USB;
- aggiornare il **bootloader**, il programma di avvio del Pi;
- un processore più veloce (solo con buon raffreddamento) e hardware aggiuntivo come scheda audio, ricevitore a infrarossi o modulo orologio.

La maggior parte delle modifiche vale dopo un riavvio.

## Prestazioni
<!-- pages: performance -->
Nella pagina *Avvio e velocità*.

Guarda la temperatura, dai più corrente ai dispositivi USB su un Pi 5 (solo con l'alimentatore ufficiale da 27 W o uno da 5 A) o imposta una ventola del case.

**Dimentica le modifiche al riavvio** riporta il Pi com'era a ogni riavvio, per esempio in un'aula. Tutto ciò che salvi dopo averlo attivato si perde al riavvio, anche documenti e foto. I file su USB restano. Disattivalo nella stessa pagina; serve un riavvio.

## Avanzate
<!-- pages: advanced risky -->
Ciò che serve solo a pochi. Lascia un’impostazione com’è se non sai che cosa fa.

La prima parte è innocua: accedere con un cavo seriale, i nomi degli adattatori di rete, avviare o installare dalla rete e un vecchio televisore. **Avvio dalla rete** agisce solo quando nessuna unità contiene un sistema.

In **Può fare danni** un errore può costarti il sistema, perciò ogni impostazione dice che cosa può andare storto e chiede ancora una volta. Fai prima un backup.

- **Ripristina il bootloader** aiuta quando il Pi si avvia male dopo una modifica al suo programma di avvio.
- **Versioni di prova (beta)** porta aggiornamenti non finiti. Non si torna semplicemente alle vecchie versioni.
- **Amministratore senza password** lascia che ogni programma cambi tutto il Pi. Attivarlo richiede la password; disattivarlo no.

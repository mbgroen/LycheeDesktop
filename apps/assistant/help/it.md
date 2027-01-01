# Aiuto di Pit Crew

## Chiedere qualcosa
<!-- pages: chat -->
Scrivi la domanda in basso e premi Invio; Maiusc+Invio inizia una nuova riga. La risposta appare mentre viene scritta, e **Ferma** la interrompe. A sinistra ci sono le tue conversazioni. **Nuova conversazione** (Ctrl+N) ne inizia una vuota; il cestino ne elimina una, ma i file nella tua cartella restano.

## Aggiungere file e immagini
<!-- pages: chat -->
Fai clic sulla graffetta, trascina dei file sulla conversazione o incolla un'immagine copiata. Li vedi sopra la tua domanda e li togli con la crocetta. Pit Crew riceve solo una copia di quei file, non la cartella in cui si trovano, e non può modificarli. Ciò che aggiungi va al fornitore del modello. Se elimini la conversazione, spariscono anche le copie.

## Consentire qualcosa
<!-- pages: chat -->
Pit Crew può creare e modificare file nella tua cartella ed eseguirvi comandi. Prima chiede e mostra esattamente che cosa vuole fare.

- **Consenti**: solo questa volta.
- **Consenti sempre in questa conversazione**: qui non lo chiede più, finché non fai clic su **Chiedi di nuovo**.
- **Rifiuta**: non succede.

Nel dubbio rifiuta e chiedi a Pit Crew a che cosa serve.

## Opzioni di una conversazione
<!-- pages: options -->
Con **Opzioni** scegli che cosa vale per questa conversazione. Una nuova conversazione inizia di nuovo con le scelte standard.

- **Modello**: il modello di questa conversazione. Non tutti i modelli possono guardare le immagini.
- **Internet**: **Disattivato**: niente nella conversazione può usarlo. **Solo estensioni**: la scelta standard; Pit Crew non ha internet. **Attivato**: anche i comandi possono usarlo, e potrebbero inviare ciò che Pit Crew può leggere. Guarda quindi bene che cosa chiede.
- **Riflessione**: più lunga aiuta con le domande difficili, ma richiede più tempo e può costare di più.
- **Estensioni**: quali partecipano.

Dopo una modifica Pit Crew chiede di nuovo il permesso per ciò che era sempre permesso.

## Ottenere una chiave
<!-- pages: setup -->
Scegli un fornitore e fai clic su **Crea una chiave…**. Sul sito crei un account e una chiave. Copia la chiave, incollala in Pit Crew e fai clic su **Controlla e salva**. Non dare mai una chiave ad altri.

- **OpenRouter** è gratis: basta un account. Hai circa 50 domande al giorno, e un compito può richiederne diverse. Il fornitore può cambiare questo numero.
- **Anthropic** e **OpenAI** fanno pagare ciò che usi. Un abbonamento alla loro app non vale per questo.

Un modello gratuito a volte è occupato o lento; scegline allora un altro. Alcuni funzionano solo se, nelle impostazioni della privacy sul sito di OpenRouter, permetti che le tue domande servano a migliorarli.

## Che cosa può vedere
<!-- pages: setup -->
Pit Crew vede solo i file nella cartella che scegli e quelli che aggiungi a una domanda, non gli altri tuoi file. Non ha internet, a meno che tu non lo attivi per una conversazione. Ciò che legge viene inviato al fornitore. Tieni quindi password e cose private di altri fuori da quella cartella, e conserva una copia dei file che non puoi perdere.

## Aggiungere un'estensione
<!-- pages: extensions -->
Un'estensione permette a Pit Crew di fare qualcosa di nuovo. Fai clic su **Aggiungi un'estensione** e incolla ciò che il suo sito web indica per altri assistenti: un comando, un indirizzo web o un pezzo di impostazioni. Inserisci la chiave se serve, scegli cosa può fare e fai clic su **Controlla e aggiungi**. Pit Crew la avvia una volta e mostra cosa sa fare. Se non riesce, non viene conservato nulla.

L'interruttore la attiva e la disattiva. Fai clic su un'estensione per modificarla o rimuoverla. Alcune hanno prima bisogno di un programma: per un comando che inizia con `npx`, installa il pacchetto `npm`.

## Aggiungere un file di estensione
<!-- pages: extensions -->
Alcune estensioni sono un file che finisce con `.mcpb`. Fai doppio clic su di esso in File, oppure fai clic su **Aggiungi un'estensione** e poi su **Scegli un file…**. Vedi chi dice di averla creata e che cosa può fare; nessuno l'ha controllato. Compila le impostazioni e fai clic su **Controlla e aggiungi**. Un file più recente della stessa estensione prende il posto del vecchio e mantiene le tue impostazioni.

Poi è un'estensione a sé nell'elenco. Fai clic su **Impostazioni** accanto per cambiare più tardi le sue impostazioni o rimuoverla. Il file non ti serve più.

Se serve Node, Pit Crew lo installa con un clic. Alcuni file sono solo per Mac o Windows; in quel caso Pit Crew lo dice. Se un'impostazione chiede un file nascosto, come una chiave per SSH, scrivi dove si trova, per esempio `~/.ssh/id_ed25519`: l'estensione può leggere solo quel file.

## Cosa può fare un'estensione
<!-- pages: extensions -->
Un'estensione è un programma di qualcun altro, perciò è isolata. Vede solo le cartelle che scegli e usa la rete solo se lo permetti. Le sue chiavi sono nel portachiavi. Pit Crew chiede prima di usare un'estensione; **Consenti sempre in questa conversazione** vale allora per una sola cosa che l'estensione sa fare, non per tutte.

Un'estensione con un indirizzo web funziona sul computer di qualcun altro, e ciò che Pit Crew chiede va lì. Aggiungi quindi solo un'estensione di cui ti fidi.

## Nel terminale
<!-- pages: terminal -->
Pit Crew funziona anche in un terminale, e da un altro computer tramite SSH: scrivi `pitcrew`. Le conversazioni, il modello e le estensioni sono gli stessi della finestra. `pitcrew -c` continua la tua ultima conversazione, e `pitcrew "la tua domanda"` chiede subito qualcosa. In basso ci sono i tasti che puoi usare. Sul Pi stesso si incolla con **Ctrl+V** o con un clic destro; via SSH, con i tasti del tuo programma di terminale. Con **F6** scegli le opzioni della conversazione, e con **Ctrl+O** aggiungi un file.

Quando Pit Crew chiede il permesso, premi **1** per consentire, **2** per consentire sempre in questa conversazione o **3** per rifiutare. Tramite SSH il portachiavi può essere bloccato: scrivi allora la sua password, di solito quella con cui accedi. Le estensioni si aggiungono nella finestra.

# Bacheca Dilettanti v1.5.0 — Master plan

**Stima centrale: 74 ore complessive**, di cui **62,5 ore Codex** per sviluppo e test, **3 ore** di attesa per quota e **8 ore** di revisione umana. **Con la moderazione facoltativa delle manifestazioni in Dashboard, circa 90 ore.**

Con **1–2 ore al giorno di supervisione** distribuite in più momenti, prevedere **14–20 giorni di sviluppo** per il rilascio base e **17–24 giorni** con la moderazione. Il calcolo assume circa tre pacchetti completati al giorno e Codex in esecuzione tra un controllo e l’altro. Con due pacchetti al giorno, i riferimenti diventano rispettivamente **23 e 28 giorni**.

Il [documento dei requisiti v1.5.0](archive/original-plan.md) definisce le otto modifiche. Schede pubbliche senza password, archivio societario, gestione dei referenti e nuovo modello dei tornei appartengono alla roadmap precedente. L’inserimento manuale dello storico WhatsApp è un’attività operativa separata.

## Interventi e sequenza

| Requisito | Stato attuale e modifica prevista |
| --- | --- |
| **1. Categorie sospese** | Campi e impianti è già modellata. Servizi e professionisti e Creators prevedono abilitazioni dedicate. Centralizzare la sospensione delle tre categorie in Web. Rimuoverle da menu, ricerche, filtri, risultati, correlati e sitemap. Applicare la stessa regola a dettagli diretti, API e media pubblici. Bloccare nuove selezioni in registrazione, nuovi sottoprofili e nuove pubblicazioni da Web. Conservare dati, configurazioni e operatività Admin. |
| **2. Registrazione più breve** | Il wizard consente di selezionare fino a cinque tipologie e chiede solo i campi obbligatori del profilo principale. Crea quel sottoprofilo e propone gli altri come promemoria privati nell’area personale. Il promemoria si completa alla creazione o riattivazione del sottoprofilo. Il flusso conserva i requisiti di età, i consensi, gli inviti e la conferma email. |
| **3. Gerarchia dei campi** | I form distinguono già campi obbligatori e facoltativi, ma l’ordine varia. Raggruppare per tipologia i campi principali in alto e gli aggiuntivi in basso, con etichette chiare. Usare i componenti e le validazioni esistenti anche dove i form sono condivisi con Admin. |
| **4. Contatti e manifestazioni d’interesse** | Oggi il recapito annuncio è facoltativo per i registrati e può essere mostrato nel dettaglio a chi ha effettuato l’accesso. Anche alcuni profili espongono recapiti. La manifestazione dispone già di dialog, consensi e notifica al destinatario, ma manca uno storico dedicato. Introdurre recapiti privati per sottoprofilo, dialog Bacheca, messaggio facoltativo e sezione **Manifestazioni d’interesse** con **Ricevute** e **Inviate**. |
| **5. Impostazioni e FAQ** | Sono già due sezioni in `/il-tuo-profilo`, il percorso reale dell’area personale. Unirle in **Impostazioni**, con FAQ in fondo. Mappare il vecchio `?sezione=info` alla nuova sezione e aggiornare le risposte sui recapiti e sulle candidature. |
| **6. Card risultati annunci** | La card ha puntini, autore nel footer e apertura del dettaglio. Rimuovere puntini, autore e badge **Gratuito** dove presente. Inserire l’azione principale a larghezza disponibile, con etichetta secondo il comportamento, e il pulsante icona `SquareArrowUpRightExit` per aprire il dettaglio in una nuova scheda. Riutilizzare lo stesso dialog del dettaglio, caricandolo all’apertura della card. |
| **7. Sponsor e partner** | «Ecosistema squadra» mostra un’immagine segnaposto della piattaforma. Aggiungere al sottoprofilo Squadra fino a **tre sponsor ordinabili**, ciascuno con nome, immagine e link facoltativo HTTP(S). Riutilizzare i controlli delle immagini annuncio, con PNG, JPEG o WebP fino a 5 MB per immagine. Mostrare gli sponsor del profilo in «Ecosistema squadra» e omettere il blocco se la squadra non ne ha. |
| **8. Manutenzione Dashboard** | Web ha già una modalità manutenzione. Admin oggi esegue il normale aggiornamento della sessione. Aggiungere `ADMIN_MAINTENANCE_MODE=true`, indipendente dal flag Web. Mostrare **Manutenzione in corso** e rispondere con `503` alle API e alle scritture, anche con sessione Admin già aperta. Lasciare accessibili gli asset della pagina di manutenzione. |

### Recapiti, candidature e permessi

- **Recapiti per sottoprofilo.** Inserire **Contatti annuncio (privati)** nello step **Dati profilo** del wizard. Richiedere almeno un’email o un telefono valido per pubblicare, con account o via OTP. Per il registrato precompilare dal sottoprofilo scelto. Salvare il recapito dell’invio sull’annuncio e aggiornare il predefinito del sottoprofilo quando l’utente sceglie di riutilizzarlo. Per chi pubblica via OTP, conservare il recapito sull’annuncio. Limitare la lettura al proprietario verificato e agli Admin autorizzati.
- **Visibilità.** Eliminare dai dettagli annuncio e profilo le query e le risposte pubbliche che includono recapiti personali. Adeguare anteprime pubbliche, link di contatto e template WhatsApp generati da Admin. Conservare i recapiti strutturati esistenti per gli usi riservati. Nei contenuti pubblici gestire anche eventuali ripetizioni riconoscibili degli stessi recapiti nei testi e nei link. La revisione editoriale dell’intero archivio è una lavorazione separata.
- **Azione di contatto.** Su un annuncio pubblico, il visitatore senza accesso vede **Contatti per questo annuncio**. Lo stesso vale per il visitatore autenticato se l’autore è senza account. Il dialog presenta email e telefono di Bacheca e **Copia messaggio**, con titolo e UUID dell’annuncio. Su un annuncio di autore registrato idoneo, il visitatore autenticato vede **Mi candido** in card e **Manifesta interesse** nel dettaglio. Un autore registrato con nome nascosto può ricevere candidature. Sulle pagine proprie, sospese o fuori pubblicazione, applicare gli attuali blocchi di idoneità.
- **Invio e storico.** Precompilare email e telefono dal sottoprofilo mittente selezionato e lasciarli modificabili per il singolo invio. Cambiare sottoprofilo ricarica i relativi predefiniti. Dopo i recapiti, aggiungere **Messaggio** facoltativo, massimo **300 caratteri**, validato anche lato server. L’invio conserva i recapiti effettivamente confermati e i consensi attuali. Mantenere la quota vigente di **10 invii al giorno** e la finestra di **60 giorni per destinazione**. In **Ricevute** e **Inviate**, mostrare soltanto le richieste dell’account autenticato, comprese quelle già esistenti. Conservare la notifica diretta nella versione base.
- **Moderazione Admin facoltativa `*`.** Stimarla come estensione separata. Aggiungere lista riservata, stato **In attesa**, **Approvata** o **Rifiutata**, decisione tracciata e motivazione obbligatoria per il rifiuto. Le richieste già consegnate restano visibili. Per le nuove richieste sottoposte a moderazione, il mittente vede subito lo stato in **Inviate**. Il destinatario vede la richiesta e riceve la notifica solo dopo l’approvazione. La decisione deve essere ripetibile in sicurezza e produrre una sola notifica.

## Stima per blocco

`S` indica un pacchetto GPT-6.2 Sol e `A` un pacchetto GPT-6.2 Astra. Le ore Codex includono implementazione e test del blocco. La revisione umana è conteggiata a parte.

| Blocco | Giornate tecniche umane | Ore di sviluppo e test Codex + attesa quota | Modello e reasoning consigliato | Stato di implementazione |
| --- | ---: | ---: | --- | --- |
| B0 — Baseline e verifica dei contratti | 0,5–1 | 2,5 + 0 = **2,5 h** · 2 S | Sol · Medium | concluso |
| B1 — Categorie sospese e guardie Web | 1,5–2,5 | 5,5 + 0 = **5,5 h** · 3 S, 1 A | Astra · High, Sol · High per implementazione Web | concluso |
| B2 — Registrazione e promemoria | 2–3,5 | 6,75 + 0 = **6,75 h** · 4 S, 1 A | Sol · High, Astra · High per il provisioning | concluso |
| B3 — Recapiti privati, predefiniti, dialog Bacheca e proiezioni pubbliche | 3–5 | 11,5 + 1,5 = **13 h** · 5 S, 3 A | Astra · High, Sol · High per l’integrazione UI | concluso |
| B4 — Messaggio e storico delle manifestazioni | 2,5–4 | 8,5 + 0 = **8,5 h** · 4 S, 2 A | Sol · High, Astra · High per scrittura e letture private | concluso |
| B5 — Card annunci e azioni contestuali | 1–1,5 | 3,75 + 0 = **3,75 h** · 3 S | Sol · Medium | concluso |
| B6 — Sponsor squadra, immagini e visualizzazione | 2,5–4 | 8,5 + 1,5 = **10 h** · 4 S, 2 A | Sol · High, Astra · High per Storage e salvataggio | concluso |
| B7 — Ordine dei campi, impostazioni e FAQ | 1,5–2,5 | 5 + 0 = **5 h** · 4 S | Sol · Medium | concluso |
| B8 — Manutenzione Dashboard | 0,75–1,5 | 2,5 + 0 = **2,5 h** · 2 S | Sol · High | concluso |
| B9 — Collaudo integrato, migrazioni, correzioni e rilascio | 2,5–4 | 8 + 0 = **8 h** · 5 S, 1 A | Astra · High, Sol · Medium per il collaudo | concluso |
| **Totale tecnico v1.5.0** | **17,75–29,5** | **62,5 + 3 = 65,5 h** · **36 S, 10 A** | Standard | |
| `*` Moderazione Admin facoltativa, collaudo incluso | **+4–7** | **+12,75 + 1,18 = 13,93 h** · **6 S, 3 A** | Astra · High, Sol · High per l’integrazione UI | concluso |
| **Totale tecnico con `*`** | **21,75–36,5** | **75,25 + 4,18 = 79,43 h** · **42 S, 13 A** | Standard | |

**Revisione umana rapida** da 6 a 11 ore nel rilascio base, con 8 ore come riferimento, e altre 2–4 ore per `*`. Il totale in sequenza è **56–91 ore** per il rilascio base, oppure **69–114 ore** con `*`, prima di eventuali attese settimanali o indisponibilità dei revisori.

**Calcolo Business.** OpenAI indica fasce di **17–180 messaggi locali per Sol** e **6–50 per Astra** ogni 5 ore, con consumo variabile e possibili limiti settimanali condivisi con Work. Per confrontare le stime con il piano precedente, il caso centrale usa un solo agente in modalità Standard, quota iniziale libera e nessun credito extra. I pacchetti Sol durano in media 75 minuti e usano 3 richieste su una capacità effettiva ipotizzata di 24 per finestra. I pacchetti Astra durano 105 minuti e usano 4 richieste su 8. La simulazione mantiene la quota residua fra blocchi e conteggia l’attesa dopo la saturazione della finestra. Gli estremi variano la durata dei pacchetti del 20% e la capacità a 32/12 oppure 17/6 richieste. [Limiti Business e prezzi](https://learn.chatgpt.com/docs/pricing#included-usage), [modelli e reasoning](https://learn.chatgpt.com/docs/models)

**Token e crediti indicativi.** Il caso centrale conta circa **148 richieste** e **9,5 quote equivalenti da 5 ore**. Riutilizzando le ipotesi sui token del piano precedente, sono circa **2,10 milioni di input senza cache**, **6,32 milioni in cache** e **0,94 milioni di output inclusi i token di reasoning**. A listino Standard equivalgono a **circa 790 crediti teorici**, o **1.000 con `*`**. Questi equivalenti servono a confrontare scenari di lavoro. Per ricalibrare la quota effettiva, misurare i primi tre pacchetti, includendo un intervento Sol e uno Astra, e aggiornare la previsione dai reset del workspace. [Tariffe dei token](https://learn.chatgpt.com/docs/pricing#token-rates)

## Avanzamento e chiusura dei blocchi

**Chiusura v1.5** — il 1° dicembre 2026 l’utente ha confermato il rilascio e richiesto di considerare concluso il piano, compresa la moderazione. Le checklist successive conservano le operazioni previste al rilascio. La conferma dell’utente è registrata separatamente dalle verifiche locali eseguite dall’agente e non specifica l’esito di ogni singola operazione.

- **da iniziare** — il lavoro di implementazione deve partire.
- **in corso** — implementazione o verifica tecnica in lavorazione.
- **da concludere** — implementazione completata, con una verifica obbligatoria, un’operazione manuale del blocco o un’accettazione ancora aperta.
- **concluso** — verifiche previste superate ed evidenze registrate. Le operazioni previste al rilascio passano alla checklist B9 e il resoconto del blocco le richiama.

Aggiornare lo stato all’avvio e a fine esecuzione. Per ogni blocco registrare le modifiche effettive, le verifiche eseguite con il loro esito, le operazioni manuali e il prossimo blocco con modello e reasoning. Per ogni operazione indicare ambiente, istruzione, responsabile ed esito atteso. Scrivere «Nessuna» se non ci sono operazioni e «Nessun blocco successivo» alla chiusura del percorso base.

| Blocco | Operazioni manuali da verificare a fine esecuzione | Prossimo blocco e impostazione |
| --- | --- | --- |
| B0 | Nessuna prevista | B1 · GPT-6.2 Astra · High |
| B1 | Sequenza Storage e verifica dei vecchi URL pubblici. Predisporre letture Web mediate e letture riservate per proprietari e Admin prima di rendere privato il bucket delle immagini profilo. | B2 · GPT-6.2 Sol · High |
| B2 | Migrazione applicata, come confermato dall’utente. In B9 confermare una registrazione avviata con il flusso precedente. | B3 · GPT-6.2 Astra · High |
| B3 | In B9 riconciliare lo storico dei recapiti privati prima del deploy Web e Admin. Verificare il dialog Bacheca e la copia di una vecchia bozza WhatsApp. | B4 · GPT-6.2 Sol · High |
| B4 | In B9 riconciliare la versione della migrazione e verificare invio, ricezione e notifica con due account. | B5 · GPT-6.2 Sol · Medium |
| B5 | In B9 verificare su mobile e desktop i pulsanti, i due dialog, la candidatura con messaggio e l’apertura in nuova scheda. | B6 · GPT-6.2 Sol · High |
| B6 | In B9 riconciliare la versione della migrazione, verificare il bucket privato e provare caricamento, riordino, sostituzione e rimozione. | B7 · GPT-6.2 Sol · Medium |
| B7 | In B9 verificare su desktop e mobile l’ordine dei form Web e Admin, il vecchio link `?sezione=info` e le FAQ in Impostazioni. Nessuna migrazione. | B8 · GPT-6.2 Sol · High |
| B8 | In B9 configurare `ADMIN_MAINTENANCE_MODE` nel progetto Vercel Admin. Ridistribuire per verificare attivazione e ripresa, anche da una scheda con sessione già aperta. Nessuna migrazione. | B9 · GPT-6.2 Astra · High |
| B9 | Riconciliare le quattro versioni nello storico Supabase, distribuire Web e Admin, chiudere il bucket delle foto profilo e verificare il ciclo di manutenzione Admin. Registrare l’accettazione della revisione rilasciata. | Nessun blocco successivo |
| Facoltativo `*` | Distribuire Web e Admin con la moderazione, applicare la migrazione dedicata e verificare con due account approvazione, rifiuto e notifica. | Nessun blocco successivo |

### B0 — Baseline e verifica dei contratti

- **Modifiche effettive** — aggiornate le fixture per la visibilità Admin di annunci e sottoprofili e per il controllo dei riferimenti prima della rimozione delle immagini. Il loader degli interessi risolve i moduli condivisi come sorgenti di test. Le verifiche delle interfacce Web e Admin seguono i comportamenti della versione in uso, inclusi i collegamenti della conferma pubblicazione, le azioni della Dashboard e i controlli di moderazione. Le modifiche applicative iniziano da B1.
- **Verifiche eseguite** — lo stesso campione di sei file locali è passato da 53 test riusciti e 36 falliti a **89 riusciti e zero falliti**. La suite completa è passata da 1.661 riusciti e 32 falliti durante il riallineamento a **1.693 riusciti e zero falliti** alla verifica finale. Entrambe le verifiche hanno usato soltanto fixture e servizi locali.
- **Operazioni manuali** — nessuna.
- **Prossimo blocco** — B1 con **GPT-6.2 Astra · High**.

### B1 — Categorie sospese e guardie Web

- **Modifiche effettive** — Campi e impianti, Servizi e professionisti e Creators sono sospesi sul Web. Le query escludono gli annunci prima della paginazione e della selezione dei sei più recenti. La sospensione comprende selettori, dettagli pubblici, media, sitemap, registrazione e pubblicazione con account o OTP. Il proprietario può consultare profili, annunci e immagini esistenti nella propria area. Può impostare come principale un altro sottoprofilo disponibile. Le abilitazioni Admin e i dati storici sono conservati.
- **Immagini** — Web e Admin servono gli oggetti gestiti tramite una route con controllo di accesso e risposta `private, no-store`. Per un profilo pubblico attivo che eredita la foto principale, il controllo usa il sottoprofilo richiesto. La foto di un sottoprofilo sospeso è consultabile dal proprietario e dalla Dashboard con sessione Admin verificata.
- **Verifiche eseguite il 28 novembre 2026** — suite completa su fixture locali: **1.695 test superati, zero falliti o saltati**. Verificati in PostgreSQL isolato il filtro prima del limite di sei annunci, il rifiuto delle pubblicazioni sospese, la sola lettura del proprietario e i permessi delle immagini. Verificati anche il typecheck Web e Admin e il lint dei file applicativi modificati, senza errori o avvisi.
- **Migrazione applicata** — la versione `20261127200822` è installata e registrata nello storico di Webapp Bacheca Dilettanti (`nsytraextbndfyprwzts`). Il controllo dei metadati dopo il rilascio ha confermato le policy, i permessi delle RPC immagini e le guardie delle due RPC di pubblicazione. [Migrazione B1](../../supabase/migrations/20261127200822_suspend_web_categories.sql)
- **Operazioni manuali al rilascio (B9)** — il responsabile del rilascio distribuisce Web e Admin compatibili. Prima di cambiare il bucket, verifica una foto gestita di un profilo attivo, una ereditata dalla foto principale e una sospesa dalle sessioni proprietario e Admin. Un visitatore o un altro account deve ricevere `404` dalla route della foto sospesa.
- **Chiusura Storage (B9)** — dopo queste verifiche, il responsabile Storage disattiva **Public bucket** per `immagini_profili`, invalida le copie CDN dei vecchi URL pubblici e verifica da una sessione nuova che un vecchio URL diretto non restituisca l’immagine. Ripete le verifiche Web e Admin sulle route mediate. I file già scaricati o conservati dal browser con il precedente TTL possono restare disponibili localmente. Queste operazioni erano previste nella checklist del rilascio v1.5.
- **Prossimo blocco** — B2, registrazione e promemoria, con **GPT-6.2 Sol · High**.

### B2 — Registrazione e promemoria

- **Modifiche effettive** — selezione da una a cinque tipologie disponibili e assegnazione automatica del principale quando la scelta è singola. Il wizard raccoglie i dati obbligatori del principale. Il provisioning crea quel sottoprofilo e salva le altre scelte come promemoria privati. Nell’area personale, **Completa profilo** apre l’editor ordinario. Creazione e riattivazione rimuovono il promemoria nella stessa transazione.
- **Compatibilità** — le nuove registrazioni usano `prepare_registration_v2`. Il trigger Auth e il completamento con email già verificata continuano a consumare gli intenti esistenti. La lettura dei promemoria è riservata al proprietario autenticato.
- **Verifiche eseguite il 28 novembre 2026** — **1.698 test superati**, zero falliti o saltati, su fixture locali. Verificati i cinque form con rendering React locale e il typecheck Web e Admin con generazione dei tipi delle route. Il lint dei file B2 è passato senza errori o avvisi. Il lint globale ha rilevato 6 errori e 8 avvisi in file identici a `HEAD`.
- **Migrazione B2** — l’utente ha confermato l’applicazione di `20261128004749`. [Migrazione B2](../../supabase/migrations/20261128004749_registration_profile_reminders.sql)
- **Operazioni manuali in B9** — il responsabile del rilascio conferma una registrazione avviata prima del deploy Web e verifica da mobile e desktop la selezione multipla e il completamento del promemoria.
- **Prossimo blocco** — B3, recapiti privati e azioni di contatto, con **GPT-6.2 Astra · High**.

### B3 — Recapiti privati e azioni di contatto

- **Verifiche locali del 29 novembre 2026** — suite completa con **1.701 test superati**, zero falliti o saltati. In PostgreSQL locale sono stati verificati la lettura riservata al proprietario, il reinvio della stessa pubblicazione, il rollback in caso di errore e il flusso OTP. Le fixture Web e Admin coprono anche il dialog Bacheca e i recapiti ripetuti nei testi e nei link. TypeScript superato per entrambe le applicazioni. Il lint globale riporta i 6 errori e gli 8 avvisi preesistenti in file invariati.
- **Pubblicazione** — nello step *Dati profilo* il registrato e chi usa il codice OTP devono inserire almeno un’email o un telefono valido. Ogni annuncio conserva i recapiti del proprio invio. Il registrato può aggiornare il predefinito del sottoprofilo selezionato. La pubblicazione e il salvataggio del predefinito avvengono nella stessa transazione. Cambiare sottoprofilo ricarica i suoi valori anche nel dialog *Manifesta interesse*.
- **Visibilità** — dettagli, elenchi e anteprime accessibili con link omettono i recapiti personali. Web ed esportazioni WhatsApp rimuovono anche email, telefoni e link di contatto riconoscibili nei testi. I dati storici originali restano disponibili per gli usi riservati. Nei dettagli di un annuncio pubblico, ospiti e visitatori di annunci di autori senza account possono copiare un messaggio per Bacheca con titolo e UUID. Per un autore registrato, il visitatore idoneo può manifestare interesse. L’azione è nascosta sul proprio annuncio e nelle anteprime fuori pubblicazione.
- **Operazione manuale in B9** — il responsabile del rilascio riconcilia la versione `20261128125412` seguendo la sequenza di B9 prima di distribuire Web e Admin. [Migrazione B3](../../supabase/migrations/20261128125412_private_publication_contacts.sql)
- **Accettazione in B9** — sul Web, il responsabile verifica da ospite i collegamenti a `info@bachecadilettanti.it` e `+39 344 532 5588` e incolla il testo di *Copia messaggio* per controllare titolo e UUID. Con due account controlla i predefiniti del mittente e l’assenza dei recapiti dell’autore nel dettaglio. In Admin verifica i recapiti editoriali proposti per un import senza contatto e copia una bozza WhatsApp precedente che conteneva un recapito. Il testo da distribuire deve ometterlo. La revisione dei messaggi già inviati resta editoriale.
- **Prossimo blocco** — B4, messaggio e storico delle manifestazioni d’interesse, con **GPT-6.2 Sol · High**.

### B4 — Messaggio e storico delle manifestazioni

- **Invio** — il dialog accetta un messaggio facoltativo fino a 300 caratteri. I recapiti confermati, i consensi e l’eventuale messaggio vengono salvati insieme. Il writer è condiviso dalle due versioni della RPC e conserva la quota di 10 invii al giorno, la finestra di 60 giorni per destinazione e la notifica diretta.
- **Storico** — l’area personale mostra **Ricevute** e **Inviate**, comprese le richieste storiche. La RPC ricava l’account dalla sessione. Le etichette e i link dei profili e degli annunci provengono dalle letture pubbliche. Le richieste restano consultabili anche quando il contenuto associato non è disponibile. Le notifiche di interesse rimandano a **Ricevute**.
- **Verifiche locali del 29 novembre 2026** — **1.705 test superati**, zero falliti o saltati. La fixture PostgreSQL verifica invio e notifica, accesso dei soli partecipanti, richieste storiche, oscuramento e paginazione a parità di orario. TypeScript superato per Web e Admin. Il lint globale riporta 6 errori e 8 avvisi preesistenti.
- **Operazioni manuali in B9** — il responsabile del rilascio riconcilia la versione `20261129113950` nello storico insieme a B3 prima del deploy Web. Con due account verifica su desktop e mobile l’invio con messaggio, la notifica al destinatario, il suo link a **Ricevute** e il recapito confermato in entrambe le schede. [Migrazione B4](../../supabase/migrations/20261129113950_interest_message_and_history.sql)
- **Prossimo blocco** — B5, card annunci e azioni contestuali, con **GPT-6.2 Sol · Medium**.

### B5 — Card annunci e azioni contestuali

- **Card** — risultati, simili, salvati e suggerimenti dopo la pubblicazione usano la card aggiornata. Il titolo apre il dettaglio e il footer ospita l’azione principale e il pulsante per aprire in una nuova scheda. Rimossi puntini, badge **Gratuito**, avatar e nome autore dal footer.
- **Azioni** — la lista carica in blocco la disponibilità di **Mi candido** e **Contatti per questo annuncio**. Al clic il server ricontrolla l’idoneità e il dialog condiviso carica i recapiti predefiniti solo quando servono. Se l’idoneità è cambiata, la card aggiorna l’azione. Il controllo del dettaglio resta disponibile.
- **Verifiche locali del 29 novembre 2026** — **1.707 test superati**, zero falliti o saltati. Le fixture coprono la matrice delle azioni, l’apertura al primo clic, il cambio di idoneità e il link in nuova scheda. TypeScript Web e lint dei file B5 superati. Il lint globale riporta 6 errori e 8 avvisi preesistenti.
- **Operazioni manuali in B9** — il responsabile del rilascio verifica da mobile e desktop le due azioni, il ritorno del focus dopo la chiusura, l’apertura in nuova scheda e l’invio della candidatura con un messaggio. B5 è un aggiornamento Web.
- **Prossimo blocco** — B6, sponsor e partner della squadra, con **GPT-6.2 Sol · High**.

### B6 — Sponsor e partner della squadra

- **Verifiche locali del 29 novembre 2026** — **1.712 test superati**, zero falliti o saltati. Le fixture coprono proprietà, limite di tre sponsor, rollback, revisione superata, riordino, sostituzione e risposta `404` della route dopo la rimozione. TypeScript Web e lint mirato superati. Il lint globale riporta i 6 errori e gli 8 avvisi preesistenti.

- **Editor e dettaglio** — il profilo Squadra supporta fino a tre sponsor ordinabili, con nome e immagine obbligatori e link facoltativo. Il dettaglio pubblico mostra gli sponsor salvati. Quando la lista è vuota, omette la sezione Ecosistema squadra.
- **Salvataggio** — il browser carica le immagini nel bucket privato `immagini_sponsor` con un URL firmato. Il server verifica PNG, JPEG o WebP fino a 5 MB e salva profilo, link social e sponsor in una transazione. La revisione blocca i salvataggi da schede superate e lo stesso invio può essere ritentato. La route media verifica l’associazione corrente a ogni richiesta. Le operazioni successive sugli sponsor riprovano la pulizia dei file scaduti o rimossi quando il token di upload è scaduto.
- **Operazioni manuali in B9** — il responsabile del rilascio riconcilia la versione `20261129130216` nello storico prima del deploy Web. Verifica che il bucket sia privato e che il limite Storage consenta 5 MB. Da mobile e desktop prova un file da 5 MB, il riordino, la sostituzione e la rimozione. Da ospite controlla che il vecchio URL restituisca `404` dopo la rimozione e dopo l’oscuramento della squadra. [Migrazione B6](../../supabase/migrations/20261129130216_team_sponsors.sql)
- **Prossimo blocco** — B7, ordine dei campi, impostazioni e FAQ, con **GPT-6.2 Sol · Medium**.

### B7 — Ordine dei campi, impostazioni e FAQ

- **Form** — i form condivisi di profilo e annuncio mostrano prima i campi principali e obbligatori per tipologia. La registrazione mantiene i campi previsti da B2. La pubblicazione Web mantiene i recapiti privati nei dati del profilo, mentre in Admin la scheda dedicata li mostra prima di link e immagine. Gli annunci per impianti usano il solo gruppo Regione, Città e Indirizzo.
- **Impostazioni** — le FAQ seguono le preferenze per le notifiche del browser. Il link `?sezione=info` apre Impostazioni mantenendo l’URL e funziona anche con Indietro e Avanti. Le risposte descrivono i recapiti privati, l’invio con messaggio e lo storico di candidature e manifestazioni di interesse.
- **Verifiche locali del 30 novembre 2026** — **1.715 test superati**, zero falliti o saltati. Le fixture verificano l’ordine dei campi per tipologia, i recapiti Admin, la compatibilità del vecchio link e la precedenza della conferma del cambio password. TypeScript Web e Admin e lint dei file B7 superati.
- **Operazioni manuali in B9** — verificare su desktop e mobile l’ordine e la navigazione da tastiera nei form Web e Admin. Aprire il vecchio link con un account autenticato, verificare le FAQ in fondo a Impostazioni e provare Indietro, Avanti e il rientro dopo il cambio password. B7 non richiede migrazioni.
- **Prossimo blocco** — B8, manutenzione Dashboard, con **GPT-6.2 Sol · High**.

### B8 — Manutenzione Dashboard

- **Attivazione** — `ADMIN_MAINTENANCE_MODE=true` ferma le richieste nella Proxy Admin prima del rinnovo della sessione. Il flag del Web è indipendente. Con il flag spento Admin usa il flusso ordinario.
- **Risposte** — le pagine mostrano **Manutenzione in corso** con stato HTTP `503`. Le API e le scritture, comprese le Server Actions con sessione già aperta, rispondono con `503` e codice `ADMIN_MAINTENANCE`. Le risposte di manutenzione usano `no-store` e lasciano raggiungibili gli asset statici.
- **Verifiche locali del 30 novembre 2026** — **1.719 test superati**, zero falliti o saltati. TypeScript Admin e lint mirato superati. La prova HTTP su Next.js locale ha verificato pagina, navigazione, API, Server Action, `HEAD` e logo con il flag acceso. La fixture Auth ha ricevuto zero richieste.
- **Operazioni manuali in B9** — impostare `true` nel progetto Vercel Admin per l’ambiente da verificare e ridistribuire. Controllare la pagina e il logo da ospite e da una scheda già autenticata. Verificare il `503` delle API e di una scrittura. Impostare `false`, ridistribuire e verificare la ripresa dei flussi Admin. B8 non richiede migrazioni. [Documentazione Vercel](https://vercel.com/docs/environment-variables/managing-environment-variables)
- **Prossimo blocco** — B9, collaudo integrato e rilascio, con **GPT-6.2 Astra · High**.

### B9 — Collaudo integrato e rilascio

La suite locale conta **1.719 test superati**, zero falliti o saltati. Il lint globale e i typecheck Web e Admin con generazione dei tipi delle route sono passati. Le prove funzionali usano fixture locali e credenziali sintetiche.

**Web, Chrome a 390 e 1440 px.** Su entrambi i viewport sono passati la selezione di due profili con Squadra come principale, la copia negli appunti di titolo e UUID dal dialog Bacheca e il ritorno del focus a entrambe le azioni della card. Il dialog di candidatura ha mostrato il recapito del mittente, segnalato il messaggio di 301 caratteri e inviato quello di 300 con i due consensi. Verificati anche limite di tre sponsor, selezione di un file da 5 MiB, riordino, sostituzione dell’anteprima e rimozione. Il vecchio parametro `?sezione=info` ha aperto le FAQ e Indietro/Avanti ha ripristinato la scheda corretta. Le prove browser hanno usato i componenti Web con dati e risposte server sintetici. Persistenza, permessi e rollback sono coperti dalle fixture PostgreSQL locali.

**Confronto Supabase.** Sul progetto `nsytraextbndfyprwzts` B1 era già registrato. Per B2, B3, B4 e B6 coincidono le 96 voci di metadati confrontate in sola lettura con PostgreSQL locale, inclusi corpi delle nuove funzioni, modifiche ai writer preesistenti, permessi dei ruoli applicativi, RLS, colonne, vincoli, indici e trigger. Il bucket `immagini_sponsor` è privato, ammette PNG, JPEG e WebP e ha limite di 5 MiB. Il 1° dicembre 2026 la CLI ha registrato le quattro versioni già installate come `applied`. Il successivo `migration list` ha confermato la corrispondenza tra le colonne locale e remota per tutte e cinque le versioni.

**Creazione Admin.** Dieci verifiche sono passate nel browser locale. Il vecchio percorso apre il wizard, la navigazione tra i passaggi mantiene la bozza e il doppio clic crea un solo annuncio. Ricaricare la ricevuta e analizzare un messaggio WhatsApp conserva il conteggio di un annuncio. L’import incompleto resta bloccato. Per ripetere la prova eseguire `npm run test:browser:admin:creation` dalla radice.

**Annunci Admin, 30 novembre 2026.** A 1440 px sono passati il controllo delle legende, l’apertura del dettaglio con ritorno del focus e il dialog WhatsApp nei temi chiaro e scuro. Il testo della vecchia bozza è rimasto leggibile e il recapito sintetico è stato rimosso. A 390 px sono passati la chiusura dell’avviso mobile, il controllo dell’assenza di overflow orizzontale della pagina e la lettura delle quattro voci della legenda distribuzione. Per ripetere il collaudo locale eseguire `node scripts/dashboard-browser/run.mjs --annunci-polish`. Dopo l’aggiornamento delle fixture sono passati anche i 19 test mirati e il lint globale.

**Checklist prevista per il rilascio**

1. **Riconciliazione completata il 1° dicembre 2026.** Il profilo CLI Bacheca ha registrato le quattro versioni già installate e confermato la corrispondenza nello storico. I comandi documentano l’intervento eseguito.

   ```powershell
   npx supabase@3.4.0 migration list --workdir . --remote=nsytraextbndfyprwzts
   npx supabase@3.4.0 migration repair 20261128004749 20261128125412 20261129113950 20261129130216 --status applied --workdir . --remote=nsytraextbndfyprwzts
   npx supabase@3.4.0 migration list --workdir . --remote=nsytraextbndfyprwzts
   ```

2. L’utente distribuisce manualmente Web e Admin dalla stessa revisione B1–B9. Annotare la revisione e i due deploy. Verificare da ospite, proprietario e Admin le foto attive, ereditate e sospese. Quindi rendere privato `immagini_profili`, invalidare le copie CDN dei vecchi URL e ripetere i controlli da una sessione nuova. Il vecchio URL diretto deve cessare di servire l’immagine e la route della foto sospesa deve rispondere `404` a ospiti e account estranei.
3. Impostare `ADMIN_MAINTENANCE_MODE=true` sull’ambiente Vercel Admin e ridistribuire. Verificare pagina, logo e risposta `503` delle API e delle scritture anche da una scheda autenticata, con Web disponibile. Impostare `false`, ridistribuire e verificare accesso, lettura e scrittura.
4. Completare l’accettazione manuale dei flussi B1–B8 elencati sopra e registrare data ed esito per questa revisione. Portare B9 a **concluso** dopo la conferma del rilascio.

**Prossimo blocco** — B9 chiude il piano base. Per eventuali correzioni B9 usare GPT-6.2 Astra · High e per il collaudo GPT-6.2 Sol · Medium.

### Moderazione Admin delle manifestazioni d’interesse

- **Dashboard** — la voce **Manifestazioni d’interesse** compare sotto **Contenuti**. La lista riservata raggruppa le richieste per stato. Ogni decisione è definitiva e registra l’Admin e l’ora. Il rifiuto richiede una motivazione di massimo 500 caratteri. Il testo viene salvato senza spazi ai bordi. Ripetere la stessa decisione mantiene l’esito originale.
- **Web** — il mittente vede lo stato e l’eventuale motivazione in **Inviate**. Il destinatario vede solo le manifestazioni consegnate. L’approvazione registra la notifica nella stessa transazione della decisione. Lo storico e le notifiche delle richieste consegnate prima dell’attivazione restano disponibili.
- **Verifiche locali del 1° dicembre 2026** — **1.720 test superati**, zero falliti o saltati. PostgreSQL locale ha confermato i limiti di invio, l’accesso Admin, la visibilità per mittente e destinatario, la motivazione, l’idempotenza e il rollback della decisione quando fallisce la scrittura della notifica. Chrome, con risposte Supabase simulate in locale, ha verificato l’accesso alla pagina e l’approvazione a 1440 px, il rifiuto con motivazione obbligatoria e i filtri di stato a 390 px. Typecheck Web e Admin e lint globale superati.
- **Operazioni manuali di rilascio** — distribuire Web e Admin con l’estensione, poi applicare il singolo file SQL sul progetto `nsytraextbndfyprwzts` e verificare la versione `20261130233759` nello storico. La migrazione attiva l’accodamento delle nuove richieste. Con due account e una sessione Admin verificare una richiesta approvata, una rifiutata, la motivazione in **Inviate**, le notifiche e una richiesta storica. [Migrazione della moderazione](../../supabase/migrations/20261130233759_interest_moderation.sql)
- **Prossimo blocco** — nessuno. Per il collaudo di questo blocco usare **GPT-6.2 Sol · High**.

## Verifica e rilascio

- **Compatibilità e migrazioni.** Prima espandere schema e RPC per promemoria, predefiniti privati, messaggi e sponsor, poi attivare Web e Admin compatibili. Conservare la conferma delle registrazioni già avviate e gli identificativi esistenti. Verificare i writer Web e Admin, compresi creazione manuale, dati importati e template WhatsApp. Applicare i limiti sugli sponsor lato server. Sostituzione, rimozione e salvataggi falliti devono mantenere coerenti profilo e file Storage.
- **Accettazione funzionale.** Verificare accessi diretti alle categorie sospese, registrazione singola e multipla, promemoria, obbligo del recapito anche via OTP, precompilazione per sottoprofilo, messaggio a 300 e 301 caratteri, visibilità di inviate e ricevute e accesso da account estraneo. Verificare la matrice visitatore/autore per card e dettaglio, copia di titolo e UUID, massimo tre sponsor e manutenzione con flag acceso o spento. Con `*`, verificare che rifiuto e approvazione governino visibilità e notifica.
- **Controlli finali.** Eseguire `npm test`, lint e typecheck Web/Admin, con fixture e servizi locali privi di credenziali remote. Collaudare i flussi principali da viewport mobile e desktop. Registrare separatamente l’accettazione umana e le operazioni di rilascio. La conferma dell’utente del **28 ottobre 2026** resta associata alla consegna precedente. [Chiusura Admin](../dashboard/steps/16-verifica-rilascio/chiusura-finale.md)

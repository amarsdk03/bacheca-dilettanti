# Rilascio 2.0.0 di Bacheca Dilettanti

## Prima di fissare la finestra

Il responsabile del rilascio conserva una copia del manifesto di consegna e compila il verbale in fondo a questa guida. Il manifesto identifica lo SHA comune dei sorgenti e il checksum del bundle Git. Le build B29 usano indirizzi di loopback, chiavi sintetiche e font di prova. Per la produzione costruire **entrambe le app da quello SHA** nei due progetti con le rispettive configurazioni.

1. Verificare il checksum del bundle e seguire le istruzioni di recupero incluse nel pacchetto. Controllare che la revisione Git proposta da entrambi i progetti corrisponda al manifesto. Preparare le build Web e Admin evitando che un push promuova automaticamente una delle due prima del turno previsto. Identificare i due deployment attualmente in esercizio e la procedura per riattivarli.
2. Registrare team e progetti di hosting, domini, progetto database, operatore SQL e finestra con fuso orario. Attestare data, posizione e accessibilità della copia di recupero del database e degli oggetti Storage interessati. Conservare segreti, credenziali e dati personali fuori dal verbale. [Backup e copertura Storage](../dashboard/integrazione/backup-free.md)
3. Confrontare lo storico migrazioni dell’ambiente con le versioni e gli oggetti effettivamente installati. Il manifest B04 elenca undici file utilizzati nel replay locale. La sequenza sotto parte dal checkpoint verificato `20261130233759`. Se una parte successiva risulta già applicata, riconciliare il prefisso e applicare solo il suffisso mancante. Se manca un prerequisito o divergono ordine, definizioni o privilegi, sospendere fino alla riconciliazione. Lo schema di bootstrap è destinato ai database sintetici. [Versioni e checksum SQL con fine riga LF](../../supabase/bootstrap/b04/manifest.json)
4. Verificare il collegamento al Supabase atteso per ciascuna app (`NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` e `SUPABASE_SECRET_KEY` lato server), l’origine Web `NEXT_PUBLIC_SITE_URL`, i bucket `immagini_annunci`, `immagini_profili`, `immagini_sponsor` e i relativi accessi. Controllare i template **Confirm signup** e **Magic Link** compatibili con il flusso OTP e il recupero dei link storici. [Configurazione Auth](../supabase-auth-setup.md) · [Accessi media](blocks/B10.md)
5. Ottenere l’approvazione per le soglie media e OTP, i cambi visibili e le regole Staff che entreranno in vigore. Raccogliere l’esito manuale di tastiera e lettori di schermo NVDA e VoiceOver sui flussi indicati in [B26](blocks/B26.md). Predisporre sul Web `ANNOUNCEMENT_DIRECTORY_READER=legacy`, `PROFILE_DIRECTORY_READER=legacy` e `REPORT_SOURCE_MODE=off`. Le attivazioni ulteriori hanno decisioni distinte. [Quote](blocks/B11.md) · [Reader annunci](blocks/B14.md) · [Reader profili](blocks/B15.md)

## Sequenza SQL, Web e Admin

Con approvazione registrata, l’operatore applica i file originali con il processo di migrazione dell’ambiente. Verificare l’avvenuto commit e il registro dopo ciascun file. A ogni errore fermare la sequenza, accertare l’ultima transazione conclusa e verificare lo stato prima di un nuovo tentativo.

| Ordine dal checkpoint | File in `supabase/migrations/` | Effetto da verificare |
|---|---|---|
| 1 | `20261204182637_media_integrity.sql` | Installa le operazioni atomiche per le foto e i controlli sulla forma delle chiavi delle immagini annuncio. Il vincolo del writer opera già dopo il commit. |
| 2 | `20261205105546_abuse_quotas.sql` | Rende disponibili contatori e RPC per i nuovi flussi. La quota per rete si attiva con configurazione Web separata. |
| 3 | `20261205125951_staff_publication_catalog.sql` | I writer Web e Admin applicano subito il catalogo ai nuovi annunci Staff. Le ricevute pregresse conservano la precedenza. |
| 4 | `20261206123100_announcement_directory.sql` | Installa la lettura SQL degli annunci accanto al reader precedente. |
| 5 | `20261206195447_profile_directory.sql` | Installa lettura e ranking SQL dei profili. Corrisponde al target validato in B28. |

1. Promuovere il **Web** dallo SHA approvato. Verificare la revisione nel pannello del deployment e svolgere i controlli Web seguenti. In caso di errore su accesso, visibilità dei dati o pubblicazione, interrompere la promozione.
2. Promuovere **Admin** dallo stesso SHA. Registrare anche il suo deployment ID e verificare ruoli, catalogo e ricevute. Registrare separatamente l’esito di ciascuna app.

| Verifica manuale dell’operatore | Esito atteso |
|---|---|
| Web, accesso e registrazione | L’account autorizzato accede. Il flusso registrazione arriva alla conferma email e apre il profilo dopo la verifica del codice. Il focus raggiunge il primo campo in errore. |
| Directory e visibilità | Un contenuto pubblico noto compare con i filtri previsti. Un contenuto già oscurato resta escluso dalle viste pubbliche previste. Le pagine filtrate mantengono il canonical della directory. |
| Pubblicazione | Su una pubblicazione concordata, la conferma produce la ricevuta e le regioni previste. Il recupero della stessa operazione restituisce gli stessi identificativi. Verificare anche la leggibilità di una ricevuta storica disponibile all’operatore autorizzato. |
| Media | Su risorse concordate verificare foto profilo, immagine annuncio e logo sponsor dal loro ingresso autorizzato. Una risorsa già revocata rimane inaccessibile. |
| Admin e catalogo | L’ospite viene indirizzato all’accesso. L’Admin vede `2.0.0` in `/versioni-sito-web`. Il ruolo Utente non può leggere la pagina. La conferma Web compare dopo l’acquisizione dell’attestazione nel catalogo Admin. |

## Ritorno e registrazione

- Per un problema circoscritto alla lettura SQL di una directory, riportare il relativo reader a `legacy` e ridistribuire il Web. Se entrambi erano già in modalità legacy, verificare gli artefatti applicativi. Se si attiva in seguito la quota per rete, il comando di ritorno è `REPORT_SOURCE_MODE=off`.
- In caso di regressione applicativa ripristinare, sulle app interessate, gli identificativi di deployment salvati prima del passaggio. Sospendere i salvataggi foto durante il ritorno al vecchio writer. Conservare schema espanso, dati e RPC precedenti. Verificare una risorsa aggiornata dopo il passaggio, una ricevuta storica e gli accessi per ruolo. La validazione SQL Staff resta operativa anche tornando alle vecchie app.
- Se il difetto riguarda dati già scritti o un vincolo SQL immediato, fermare il flusso interessato e preparare una correzione in avanti verificata sul checkpoint effettivo. Il responsabile decide separatamente sull’eventuale restore. La prova locale B28 ha verificato la persistenza di una modifica durante il ritorno a entrambe le vecchie app. [Prova di rollback](blocks/B28.md#prova-di-rollback-delle-due-app)
- Dopo la verifica in esercizio, il responsabile aggiunge al registro Web la versione confermata, lo SHA Git completo effettivamente servito, l’istante UTC e il proprio identificativo. Anche un rollback riceve una nuova attestazione. Se manca la corrispondenza fra revisione e versione, registrare il caso nel verbale e riconciliarlo prima dell’inserimento. Aggiornare le date di push e rilascio secondo le rispettive evidenze. Rigenerare e verificare il catalogo, poi ricostruire Admin per acquisire il registro. Tracciare questa revisione successiva nel verbale. [Procedura del catalogo](../../versions/README.md)

### Verbale da compilare nella finestra

**Punto di ritorno prima della 2.0.0.** Il 10 dicembre 2026 l’operatore ha riportato da Vercel il branch `main` e il commit `1fbebdd0e2fbf2b98f1046a67dcee4954dfb8146` per entrambe le app.

| App | Dominio di produzione | Riferimento del deployment precedente riportato dall’operatore |
|---|---|---|
| Web | `www.bachecadilettanti.it` | `bacheca-dilettanti-n30i7tq8i-amar-sidkirs-projects.vercel.app` |
| Admin | `dashboard-bacheca.vercel.app` | [Deployment Vercel del progetto bacheca-dilettanti-dashboard](https://vercel.com/amar-sidkirs-projects/bacheca-dilettanti-dashboard/61yL5oghFnar32g2h9Ua7Cctd78x) |

**Backup database.** Il 10 dicembre 2026 alle 12:57:31 UTC l’operatore ha completato la copia `20261210T125711247Z-0cfd7f21`, conservata sotto `%LOCALAPPDATA%\BachecaDilettanti\backups\nsytraextbndfyprwzts`. Tutti e sei i controlli in `summary.json` sono positivi. Codex ha confrontato dimensioni e SHA-256 di `database.dump` (4.038.979 byte) e `roles.sql` (6.229 byte) con il riepilogo. La prova integrale di ripristino resta separata. Il campo storico `after_M02_before_M03` è fisso nello script. Il checkpoint SQL effettivo è registrato qui sotto.

**Backup immagini omesso per questa finestra.** Il 10 dicembre l’operatore ha scelto di proseguire senza copiare il contenuto Storage. Alla data del dump risultano quattro oggetti correnti in `immagini_profili`, zero in `immagini_annunci` e zero in `immagini_sponsor`. Il dump conserva i metadati. I file delle quattro immagini restano fuori dalla copertura di recupero di questa copia.

**Prima riconciliazione SQL.** Il dump delle 12:57 UTC contiene 17 versioni. L’operatore ha confermato nel SQL Editor che l’ultima registrata è `20261129130216`, la moderazione `20261130233759` è assente dal registro e tutti e tre gli oggetti sondati sono presenti.

**Confronto della moderazione.** Su PostgreSQL 17 locale, dal bootstrap verificato e dalle sei migrazioni fino a `20261130233759`, Codex ha ricostruito lo schema atteso. Nel dump coincidono le definizioni delle sette funzioni, i proprietari e i sette blocchi di permessi associati, le quattro colonne, il vincolo di decisione, l’indice e i due trigger. Il confronto delle funzioni normalizza i fine riga. Il [controllo di sola lettura per l’operatore](verifica-moderazione-B29.sql) confronta anche gli accessi EXECUTE effettivi di anon, authenticated e service_role e gli stati di vincolo, indice e trigger. Sul riferimento locale ha restituito 22 corrispondenze. Una revoca di prova su una funzione ha prodotto una differenza. Il 10 dicembre l’operatore ha riportato dal SQL Editor di produzione `coincidenti = 22`, `differenze = 0`, `dettagli = []`. La moderazione corrisponde al checkpoint strutturale. L’operatore ha confermato il successo di `migration repair` per la sola versione `20261130233759`. La successiva lettura dello storico a partire da quella versione ha restituito una sola riga, `20261130233759`. Schema verificato e registro sono allineati per la moderazione.

**Cinque migrazioni successive.** Nel dump delle 12:57 UTC sono assenti tutte le 39 nuove tabelle e funzioni dichiarate dai file media, quote e directory. Nel writer media e nei due writer Staff compare una sola volta ciascun punto di modifica previsto dai file, con le nuove condizioni ancora assenti. Questi riscontri riguardano il dump pre-rilascio. Il primo file previsto dopo la riconciliazione è `20261204182637_media_integrity.sql`.

**Configurazione e prima migrazione.** L’operatore conferma Web e Admin OK su Vercel. Le tre variabili Web opzionali sono assenti e la release usa i default `legacy`, `legacy` e `off`. L’operatore ha confermato il salvataggio dei due template Auth, quattro controlli positivi dopo la migrazione media e la presenza nel registro delle versioni `20261130233759` e `20261204182637`.

**Seconda migrazione.** Verificato il checksum di `20261205105546_abuse_quotas.sql`. Il 10 dicembre 2026 l’operatore ha confermato i quattro esiti positivi del [controllo delle quote](verifica-quote-B29.sql) e le tre versioni attese nel registro, fino a `20261205105546`.

**Terza migrazione.** Verificato il checksum di `20261205125951_staff_publication_catalog.sql`. Il primo controllo, basato sulla corrispondenza esatta del testo, ha dato due falsi negativi. Il [controllo Staff aggiornato](verifica-staff-B29.sql) ha confermato in produzione la presenza del validatore e, per ciascuno dei due writer, una sola chiamata e una sola guardia nella posizione attesa. L’operatore ha confermato la voce Staff nello storico con la verifica successiva alla quarta migrazione.

**Quarta migrazione.** Verificato il checksum di `20261206123100_announcement_directory.sql`. L’operatore ha confermato i cinque esiti positivi del [controllo della directory annunci](verifica-directory-annunci-B29.sql) e le cinque voci attese nello storico a partire da `20261130233759`.

**Quinta migrazione.** Verificato il checksum di `20261206195447_profile_directory.sql`. L’operatore ha confermato i cinque esiti positivi del [controllo della directory profili](verifica-directory-profili-B29.sql) e le sei voci attese nello storico a partire da `20261130233759`. Le cinque migrazioni di rilascio sono applicate e registrate.

**Preparazione Vercel.** Il ramo locale `release/2.0.0` è pulito e punta a `90ce9564a8269791d19395f46dcf81725a87afd0`. L’albero Git verificato è `9ab20b31cf892363e1b942533aba637a2329bae5`. L’autore del commit è `Codex <codex@localhost>`. Se Vercel rifiuta l’autore sul repository privato, conservare il messaggio e riconciliare il riferimento prima della promozione. L’operatore verifica il tracciamento dei due ambienti Production, pubblica il ramo di rilascio e promuove il Web per primo.

**Riconciliazione dopo il push su main.** L’operatore ha riportato due build Production Ready da `2aca6c1df2a4aa764a6a92e572d956e2e37bb638`. Il confronto Git locale ha rilevato 17 differenze con la candidate, limitate alla documentazione e al catalogo delle versioni. Il commit su main manca del file di release 2.0.0 e contiene i sette frammenti da consolidare. Nel workspace Codex ha recuperato la release di 14 voci dalla candidate, verificato e consumato i sette frammenti e rigenerato il JSON Admin, identico byte per byte a quello collaudato. Verifica del catalogo, anteprima delle note e sei test mirati superati. Il commit correttivo e l’assegnazione dei domini restano da confermare. [Build Web riportata](https://vercel.com/amar-sidkirs-projects/bacheca-dilettanti-web/CP5qqDPQN7XZCtATqJNuDVXaQV9d) · [Build Admin riportata](https://vercel.com/amar-sidkirs-projects/bacheca-dilettanti-dashboard/EwfAup46a7GYLVv3CGjLCd4ZQ1Ah)

**Revisione correttiva.** Il commit `3ad74ecdb328bead9c018750ffe0f54f46baa200` su main coincide con la candidate per codice, SQL, configurazioni e catalogo delle versioni. Le otto differenze di albero sono tutte in `docs/v2.0/`. Verifica locale del catalogo superata. La versione nel catalogo è `2.0.0`. L’operatore ha confermato che entrambi i dettagli Vercel mostrano questo SHA. Il 10 dicembre 2026 l’operatore ha dichiarato entrambi i deployment Ready e assegnati ai rispettivi domini di produzione. La conferma dell’assegnazione è stata registrata alle 13:58 UTC. [Deployment Web](https://vercel.com/amar-sidkirs-projects/bacheca-dilettanti-web/5r6BRCxAZZNzze8TrdfVrddFdMPm) · [Deployment Admin](https://vercel.com/amar-sidkirs-projects/bacheca-dilettanti-dashboard/AouRxy9dj59kyXEyWQs7pHaKpbSc)

**Attestazione del rilascio.** Su indicazione dell’operatore, il registro conferma il deployment e la revisione del Web 2.0.0 alle `2026-12-10T14:03:02Z` a nome di `amarsdk03`. La data del push e quella di rilascio corrispondono al 10 dicembre 2026, giorno del push e del deploy riportati dall’operatore. L’operatore ha riportato collaudo Admin positivo e prove funzionali Web non eseguite. Gli esiti delle fixture locali restano nella scheda B29. [Registro Web](../../versions/web-deployments.json) · [Release 2.0.0](../../versions/releases/2.0.0.json)

**Decisione di chiusura.** Il 10 dicembre 2026 `amarsdk03` ha confermato il rilascio della 2.0.0 sui due domini e ha disposto la chiusura di B29 senza attendere la pubblicazione e la verifica dell’attestazione nella pagina Admin. L’operatore ha confermato che il commit con il registro e il catalogo rigenerato è ancora da pubblicare. Alla chiusura, l’ultima revisione confermata in esercizio per entrambe le app è `3ad74ecdb328bead9c018750ffe0f54f46baa200`.

| Campo | Valore da registrare |
|---|---|
| Decisione | Il 10 dicembre 2026 l’utente ha aperto la finestra e ha assunto il ruolo di operatore. Apertura registrata alle 14:11 CET (Europe/Rome). SHA Web e Admin previsto per la finestra `90ce9564a8269791d19395f46dcf81725a87afd0`. Impostazioni Production e salvataggio dei template Auth confermati dall’operatore. |
| Destinazioni e ritorno | Identificativi dei progetti, ambiente, deployment Web e Admin precedenti, riferimento backup DB e Storage |
| Database | Checkpoint iniziale `20261130233759`. Cinque migrazioni su cinque applicate, verificate e registrate. Checkpoint finale confermato dall’operatore `20261206195447`. |
| Web | Dominio `www.bachecadilettanti.it` assegnato al deployment `5r6BRCxAZZNzze8TrdfVrddFdMPm`, SHA `3ad74ecdb328bead9c018750ffe0f54f46baa200`. Conferma di `amarsdk03` alle 14:03 UTC. Prove funzionali e verifiche con lettori di schermo in produzione non eseguite. |
| Admin | Dominio `dashboard-bacheca.vercel.app` assegnato al deployment `AouRxy9dj59kyXEyWQs7pHaKpbSc`, stesso SHA. Collaudo complessivo OK secondo l’operatore. Il catalogo con l’attestazione è pronto localmente. |
| Decisione finale | B29 completato su decisione dell’operatore. La pubblicazione dell’attestazione nella dashboard e le prove funzionali Web in esercizio restano a carico del responsabile del rilascio. |

La conferma del 28 ottobre 2026 si riferisce al rilascio allora in esercizio. Restano separati l’attivazione del cestino, la retention audit/Cron e la prova integrale di restore. I casi finanziari Stripe legacy restano assegnati al responsabile pagamenti. [Runbook Dashboard](../dashboard/steps/16-verifica-rilascio/runbook-rilascio-recupero.md) · [Stripe legacy](blocks/B25.md)

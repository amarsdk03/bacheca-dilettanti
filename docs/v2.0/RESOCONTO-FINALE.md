# Bacheca Dilettanti 2.0 — Resoconto finale del refactoring

**10 dicembre 2026 · Valutazione complessiva 8,8/10 · 29 blocchi completati**

La 2.0 ha reso più chiaro dove risiedono le regole del prodotto, quali dati possono attraversare ogni ingresso e come verificare una modifica prima di pubblicarla. Web e Admin condividono più regole all’interno del monorepo. Continuano a distribuire le due app separatamente, con le loro sessioni, route e guardie. I risultati più solidi sono il bootstrap ripetibile del database, il controllo dei contratti e dei privilegi, la scomposizione dei flussi più grandi e il collaudo con possibilità di tornare agli artefatti precedenti. [Master plan](MASTER-PLAN.md) · [Decisione architetturale](ADR-001-architettura.md)

Per chi usa la piattaforma, i cambiamenti principali sono la conferma email con codice prima della compilazione del profilo, le regole più esplicite per immagini e nuove pubblicazioni Staff, il miglioramento del focus e degli errori dei form e la nuova pagina Versioni in Admin. I reader SQL delle directory sono installati come opzione di rilascio. Il Web continua a usare i reader precedenti nella configurazione attestata. [Note 2.0.0](../../versions/releases/2.0.0.json) · [Verbale di produzione](RILASCIO-2.0.0.md)

## Revisioni ed evidenze

| Riferimento | Uso nel resoconto |
|---|---|
| `1fbebdd0e2fbf2b98f1046a67dcee4954dfb8146` | Baseline Git della codebase 1.1.0, ritestata in B01. |
| `cdf18347fe0125282fc8615f715f97471377c877` | Candidate B28 con replay del database, parità, browser e prova di rollback locale. |
| `90ce9564a8269791d19395f46dcf81725a87afd0` | Revisione del pacchetto B29. Qui sono state ripetute suite, build, typecheck e controlli di catalogo e contratti. |
| `3ad74ecdb328bead9c018750ffe0f54f46baa200` | Revisione Web e Admin confermata in esercizio dall’operatore. Rispetto al pacchetto B29 il codice, le migrazioni e il catalogo coincidono. Le otto differenze Git riguardano la documentazione operativa. |

Il confronto strutturale usa gli alberi Git della baseline e della revisione distribuita. Le prove precedenti sono riportate con il loro ambiente. In questa revisione sono stati ripetuti i controlli locali di catalogo e contratti HTTP e sette test mirati su confini dei package e versioni. Per la produzione si usano le conferme dell’operatore nel verbale. [B01](blocks/B01.md) · [B28](blocks/B28.md) · [B29](blocks/B29.md) · [Verbale](RILASCIO-2.0.0.md)

## Come si è svolto il piano

| Fase | Cosa ha reso possibile |
|---|---|
| B01–B06 · Fondamenta | Baseline replicabile, controlli per le PR, schema sintetico, confronto dei privilegi e direzione degli import. |
| B07–B12 · Pilota e servizi | Gli interessi hanno validato il modello prima sulle letture, poi sulle scritture. Il piano ha poi esteso i controlli a HTTP, immagini, quote e pubblicazione. |
| B13–B16 · Prestazioni e letture | Fixture e benchmark hanno preceduto l’introduzione delle RPC directory. I dettagli hanno riusato le letture entro la richiesta. |
| B17–B23 · UI e consumer | Prima le primitive, poi form e wizard. Web e Admin hanno migrato i consumer mantenendo verifiche su payload, URL, bozze, sessioni e notifiche. |
| B24–B29 · Versioni e rilascio | Catalogo, caratterizzazione Stripe, accessibilità, cleanup, candidate integrata e passaggio operativo con rollback documentato. |

Il valore dell’ordine è aver costruito strumenti di confronto prima delle estrazioni e della riscrittura dei reader. I blocchi B28 e B29 hanno poi raccolto le evidenze sullo stesso insieme di artefatti, con un checkpoint SQL riconciliato e una revisione verificabile. [Roadmap](MASTER-PLAN.md#26-roadmap-complessiva) · [Collaudo integrato](blocks/B28.md) · [Rilascio](RILASCIO-2.0.0.md)

## Cosa cambia nella struttura

### Regole condivise e ingressi distinti

Il monorepo di partenza aveva già due app e due package. `announcements` raccoglieva cataloghi, modelli, servizi server e componenti React con responsabilità diverse. La 2.0 aggiunge tre package e lascia agli ingressi di ciascuna app l’adattamento al trasporto, i cookie, la sessione e l’autorizzazione. La separazione è più utile nei percorsi dove esistono consumer reali in entrambe le app. Il lavoro sui profili pubblici e quello sulle manifestazioni d’interesse rendono concreto questo modello. [ADR 001](ADR-001-architettura.md) · [Confini dei package](blocks/B06.md)

| Area | Responsabilità dopo la 2.0 |
|---|---|
| `apps/web` e `apps/admin` | Route Next.js, Server Actions, sessioni, UI e composizione dei flussi. Admin verifica il proprio contesto prima delle letture e delle mutazioni protette. |
| `@bacheca/domain` | Tipi, DTO e regole pure, come nomi pubblici dei profili e paginazione degli interessi. Importabile senza runtime React, Next.js o Supabase. |
| `@bacheca/backend` | Casi d’uso server con capacità esplicite e marker `server-only`. Il servizio riceve la lettura o la RPC necessaria a quella operazione. |
| `@bacheca/ui` | Skeleton, toggle, gruppi di toggle e utility comuni. Le primitive con integrazioni diverse conservano i propri ingressi locali. |
| `@bacheca/database` | Tipi e catalogo del database confrontabili con uno schema riprodotto localmente. Il catalogo rende verificabili anche ACL e policy RLS di isolamento delle righe. |
| `@bacheca/announcements` | Form e funzionalità condivise di pubblicazione, ingressi consumati dai due wizard e facciate di compatibilità ancora referenziate. |

Un esempio è lo storico degli interessi. La Server Action Web determina la sessione e passa al servizio la capacità tipizzata di chiamare la RPC dello storico. Il DTO valida righe, cursori e riferimenti pubblici. La coda Admin ha un ingresso distinto, con una proiezione che esclude email e telefono. Questo rende visibile il confine tra il dato necessario al servizio e il privilegio richiesto dall’ingresso. La moderazione rimane transazionale e la prova locale esercita decisioni simultanee, retry e notifiche duplicate. [Letture B07](blocks/B07.md) · [Scritture B08](blocks/B08.md)

### Misure prima e dopo

| Indicatore | 1.1.0 | 2.0.0 |
|---|---:|---:|
| File tracciati, inclusi asset, documentazione e tooling | 1.361 | 1.522 |
| Package condivisi | 2 | 5 |
| File TypeScript sotto `apps/web/src` | 448 | 436 |
| File TypeScript sotto `apps/admin/src` | 254 | 265 |
| File TypeScript sotto `packages` | 91 | 132 |
| File di primo livello `tests/*.test.mjs` | 141 | 148 |
| Test superati nelle suite locali di riferimento | 1.720 | 1.781 |
| File SQL di migrazione tracciati | 107 | 112 |
| Workflow GitHub Actions tracciati | 0 | 1 |
| Righe del coordinatore dell’area personale | 1.242 | 96 |
| Righe del coordinatore di registrazione | 893 | 333 |
| Righe del coordinatore del form profilo condiviso | 1.365 | 107 |
| Righe del coordinatore dei dettagli annuncio condivisi | 605 | 133 |

Il diff Git con rilevamento predefinito delle rinomine conta 439 file interessati, 52.261 righe aggiunte e 13.999 eliminate. Lo schema SQL di bootstrap, i generati, i test e la documentazione contribuiscono al volume. Le righe dei coordinatori misurano il codice da leggere nell’ingresso di un flusso. Le rispettive sezioni, transizioni e regole restano presenti nei moduli estratti. B27 ha ritirato 49 moduli privati. Il saldo totale dei file riflette quindi una codebase più esplicita, con un costo di navigazione distribuito tra package e documentazione. [Baseline](blocks/B01.md) · [Form profili](blocks/B18.md) · [Area personale](blocks/B19.md) · [Registrazione](blocks/B20.md) · [Wizard](blocks/B21.md) · [Cleanup](blocks/B27.md)

### Dati, compatibilità e prestazioni

- **Database riproducibile.** Il DDL senza dati parte dal taglio strutturale `20261116194901`, con ruoli sintetici. Il replay B28 ha verificato undici migrazioni fino al target su due PostgreSQL 17 temporanei, con impronte finali uguali, interruzione transazionale, ripresa e retry. In produzione, dal checkpoint riconciliato, l’operatore ha applicato e registrato le cinque nuove migrazioni della 2.0.0. Il taglio limita il perimetro di replay documentato. [Bootstrap](blocks/B04.md) · [Drift e permessi](blocks/B05.md) · [Collaudo](blocks/B28.md) · [Verbale](RILASCIO-2.0.0.md)
- **Contratti e compatibilità.** OpenAPI inventaria le 9 operazioni Web e le 21 Admin, con tipi e validatori sui consumer pertinenti. I controlli confrontano operazioni, generati e cambi strutturali rispetto alla base Git. La suite conserva casi con richieste d’interesse storiche, cursor bigint, bozze Admin v1, intenti di registrazione v1, ricevute regionali e pagamenti legacy. [Contratti HTTP](blocks/B09.md) · [Compatibilità registrazione](blocks/B20.md) · [Bozze e ricevute](blocks/B21.md) · [Stripe legacy](blocks/B25.md)
- **Meno dati fra database e applicazione nelle fixture.** A 1.600 account, il reader SQL per la ricerca filtrata degli annunci passa da 1.292.893 a 26.015 byte e da 15 a 5 richieste. La mediana locale scende da 52,2 a 49,1 ms, mentre il p95 sale da 56,6 a 60,9 ms. Il ranking profili passa da 2.649.487 a 9.571 byte e da 32 a 1 richiesta. La mediana resta vicina, da 193,8 a 195,5 ms, e la mediana del lavoro DB passa da 92 a 194 ms. Il vantaggio dimostrato riguarda soprattutto trasferimento e allocazioni applicative. Le misure usano un database sintetico e i reader SQL sono disattivati nella configurazione di produzione attestata. [Fixture deterministica](blocks/B13.md) · [Annunci](blocks/B14.md) · [Profili](blocks/B15.md)
- **Dettagli e immagini.** Il riuso delle letture nella singola richiesta porta le letture dei soli metadati Annuncio da 11 a 4 e quelle Profilo Staff da 11 a 5 nella prova locale. Alcuni scenari di pagina intera hanno una mediana più alta. Il PNG sorgente del banner passa da 8.590.216 a 355.960 byte. Le varianti WebP risultano di dimensioni simili nei campioni e il guadagno del sorgente riguarda soprattutto la decodifica e la trasformazione. Il collaudo B28 misura i chunk iniziali di alcune pagine, senza una misura comparabile che dimostri una riduzione generale del JavaScript. [Dettagli e banner](blocks/B16.md) · [Misura dei chunk](blocks/B28.md#browser-e-javascript-per-pagina)

## Perché è più adatta allo sviluppo con agenti AI

| Miglioramento | Effetto sul lavoro di un agente | Limite da rispettare |
|---|---|---|
| Mappa di navigazione, ADR, istruzioni e schede per feature | Permettono di partire dall’ingresso corretto e risalire a regole, test, dati e responsabilità di rilascio. I checkpoint conservano decisioni ed esiti quando cambia la sessione di lavoro. | La documentazione evolve con il codice. La scheda più vicina al dominio va confrontata con il sorgente effettivo. |
| Export espliciti e controlli di accesso nelle app e nel database | Una richiesta su una proiezione pubblica indirizza verso il dominio o verso una capacità di lettura. Una mutazione con ruolo specifico indirizza verso la guardia della sua app, il servizio e la RPC. Il test dei confini rileva import vietati e cicli dichiarati. | L’analisi statica ha un perimetro di risoluzione. Build, DTO e prove per ruolo restano necessarie. |
| Coordinatori piccoli, sezioni separate e modelli puri | Un cambiamento al payload o alla transizione di un wizard parte da un modulo circoscritto. L’agente può verificare le funzioni pure e poi provare l’ingresso reale. | Un form condiviso ha due app consumer. Il mantenimento della parità richiede entrambi i percorsi quando cambia il contratto. |
| Sorgenti e generati confrontabili | La specifica HTTP, i tipi DB e il catalogo versioni danno formati stabili alla revisione e segnali automatici quando un artefatto è obsoleto. | Modificare la fonte proprietaria, rigenerare e controllare il diff. Grant e RLS richiedono anche prove di comportamento. |
| Esecuzioni isolate e casi attesi versionati | Le fixture usano dati sintetici e servizi locali. L’agente può riprodurre problemi con seed, clock, ruoli e risposte noti anche senza accesso al database hosted. | Le fixture rappresentano i casi documentati. Dati reali, latenza, provider e comportamento hosted richiedono evidenze proprie. |
| Continuità del rilascio | SHA, manifest, verifica del checkpoint e procedura di ritorno rendono più facile riprendere operazioni interrotte. | L’assegnazione del dominio, l’accettazione di un rischio e le decisioni finanziarie restano del responsabile umano. |

Il ciclo di lavoro più verificabile oggi è **ingresso applicativo → contratto o servizio proprietario → fixture mirata → controlli del workspace**. Per esempio, un cambio al JSON di una route notifiche richiede il contratto HTTP, il DTO, la fixture e il controllo dell’autorizzazione nella route. Un cambio alla moderazione degli interessi richiede anche il caso concorrente e la prova del destinatario. Questo riduce le inferenze che un agente deve fare dal solo codice. La valutazione è qualitativa. Il piano non ha misurato tempo di sviluppo, uso del contesto o tasso di errori con confronti controllati fra agenti. [Guida 2.0](README.md) · [Istruzioni del repository](../../AGENTS.md) · [Grafo degli import](../../tests/package-boundaries.test.mjs)

## Valutazione dei 29 blocchi

Voti editoriali su 10 basati su impatto effettivo, qualità dell’implementazione e solidità delle evidenze. **9–10** indica un risultato durevole con verifiche forti. **8–8,9** indica un miglioramento sostanziale con limiti circoscritti. **7–7,9** indica un intervento utile con valore operativo ancora condizionato. Il voto complessivo è la media semplice dei 29 voti, arrotondata a un decimale. Le note utente sotto ricevono una valutazione separata e non entrano nella media.

| Blocco | Valutazione e motivazione | Voto |
|---|---|---:|
| [B01 · Baseline eseguibile](blocks/B01.md) | Ha fissato SHA, ambiente e matrice dei flussi. La ripetizione del medesimo commit in LF e CRLF ha isolato sette fallimenti di tooling. Riferimento solido per confronti successivi, con copertura browser inizialmente parziale. | 8,8 |
| [B02 · Standard e documentazione](blocks/B02.md) | ADR, mappa e modello di scheda riducono la ricerca dei riferimenti corretti. Il valore cresce quando le schede vengono aggiornate insieme ai contratti. | 8,9 |
| [B03 · CI e isolamento](blocks/B03.md) | Workflow, guardia per i file ambiente, scansione dei segreti e typecheck distinti danno un riscontro ripetibile. L’obbligatorietà dei check e il primo ciclo hosted vanno confermati nelle impostazioni GitHub. | 8,7 |
| [B04 · Bootstrap del database](blocks/B04.md) | Ha reso riproducibili schema, ruoli, upgrade e ripresa su PostgreSQL temporaneo. Checksum, guardia del cluster e prova negativa rafforzano il tooling. Il taglio del 16 novembre delimita la riproducibilità storica. | 9,5 |
| [B05 · Tipi, privilegi, RLS e drift](blocks/B05.md) | Ha dimostrato che una variazione dei grant può lasciare intatti i tipi. Il confronto del catalogo e le prove per identità riducono un rischio che TypeScript da solo lascia scoperto. | 9,6 |
| [B06 · Confini dei package](blocks/B06.md) | È il salto architetturale più netto. Export espliciti e direzione delle dipendenze hanno test negativi. Le facciate residue limitano la semplicità del grafo ma proteggono consumer effettivi. | 9,4 |
| [B07 · Lettura degli interessi](blocks/B07.md) | DTO e cursori vengono verificati per riga e per ruolo, con microsecondi e bigint preservati. La separazione delle proiezioni protegge i recapiti e conserva i dati storici. | 8,8 |
| [B08 · Invio e moderazione](blocks/B08.md) | Le scritture usano capacità ristrette. Due sessioni PostgreSQL hanno dimostrato idempotenza, conflitto e consegna singola. Il blocco rende verificabile una regola di moderazione già introdotta. | 9,1 |
| [B09 · Contratti HTTP](blocks/B09.md) | L’inventario copre tutte le 30 operazioni rilevate. Tipi, validatori, esempi e confronto con la base Git rendono più facili da verificare i payload, gli header e la compatibilità nei punti coperti. | 9,2 |
| [B10 · Media e consistenza](blocks/B10.md) | Legame fra risorsa, ricevuta e oggetto, revisione foto atomica e recupero dopo errori sono miglioramenti ad alto impatto. Il ciclo coinvolge ancora DB e Storage e il ripristino dipende dalla copertura del backup. | 9,3 |
| [B11 · Abusi, sessioni e logging](blocks/B11.md) | Quote nelle Server Actions, OTP anticipato, sessioni per operazione e log strutturati hanno prove su contesa ed esiti. La verifica della consegna reale OTP resta aperta e la quota per rete è disattivata. | 8,7 |
| [B12 · Servizi di pubblicazione](blocks/B12.md) | Separa il caso d’uso dalle Server Actions, preserva le ricevute e applica il catalogo Staff nei due writer. Le prove su ricevute pregresse riducono un rischio concreto del passaggio SQL. | 9,1 |
| [B13 · Fixture e benchmark directory](blocks/B13.md) | Seed, orologio e 27 risultati golden danno una baseline ripetibile. La variabilità dei tempi e il trasporto sintetico limitano le conclusioni sulla latenza. | 8,8 |
| [B14 · Reader SQL annunci](blocks/B14.md) | Forte riduzione delle righe e dei byte nelle ricerche filtrate, con parità locale di schede e faccette. I tempi dipendono dallo scenario e l’opzione è ancora inattiva sul Web. | 8,2 |
| [B15 · Reader SQL e ranking profili](blocks/B15.md) | Modellazione accurata di località, completezza, attività e spareggio, con riduzione del 99,64% dei byte nel ranking maggiore. Resta il costo DB e la doppia manutenzione delle regole. | 8,4 |
| [B16 · Dettagli, immagini e cache](blocks/B16.md) | Deduplicazione per richiesta e banner più leggero con misure specifiche. Alcuni tempi di pagina non migliorano e il caching persistente ha una verifica separata di freschezza. | 8,1 |
| [B17 · Primitive UI condivise](blocks/B17.md) | Consolidamento della duplicazione effettiva con prove in browser su tastiera, tema e stato disabilitato. L’estrazione mirata mantiene basso il rischio di uniformare componenti con contratti diversi. | 8,5 |
| [B18 · Form profili](blocks/B18.md) | Otto sezioni tipizzate e 48 confronti su markup, errori e payload. Ottimo miglioramento della leggibilità nei flussi che condividono il form. | 9,2 |
| [B19 · Area personale](blocks/B19.md) | Il coordinatore si riduce da 1.242 a 96 righe. URL, storico del browser, bozze e azioni del titolare hanno riscontri locali. | 8,8 |
| [B20 · Registrazione e provisioning](blocks/B20.md) | Passi, intenti e sessione sono più leggibili. Verificati retry, inviti, promemoria e intenti v1. Le prove browser usano Auth sintetica. | 8,8 |
| [B21 · Wizard e dettagli annuncio](blocks/B21.md) | Bozza pura, transizioni e form per tipologia riducono l’accoppiamento. Parità per 22 payload Web e 33 render, con prove di doppio invio, ripristino bozza e ricevuta. | 9,1 |
| [B22 · Consumer e workspace Admin](blocks/B22.md) | Trasporti tipizzati e gestione delle letture fuori ordine migliorano Distribuzione e liste. Le prove browser coprono anche revoca sessione, CSV e audit con identità sintetiche. | 8,7 |
| [B23 · Interazioni e notifiche](blocks/B23.md) | Servizi distinti per follow, salvataggi e notifiche, con DTO controllati e identità da sessione. Conserva idempotenza, paginazione e consegne pregresse. | 8,6 |
| [B24 · Versioni e dashboard](blocks/B24.md) | Sostituisce un placeholder con cronologia filtrabile e registro verificabile. Il catalogo incorporato rende necessario un nuovo deploy Admin per acquisire un’attestazione. | 8,4 |
| [B25 · Stripe legacy](blocks/B25.md) | Buona caratterizzazione di duplicati, ordine degli eventi, retry e rimborsi. I casi su riconciliazione finanziaria e consegna dal proxy hanno decisioni aperte. Il voto riguarda la copertura aggiunta e il rischio residuo. | 7,7 |
| [B26 · Accessibilità, SEO e resilienza](blocks/B26.md) | Correzioni direttamente percepibili, con dieci prove Chromium e casi su sitemap e JSON-LD. Riscontri con NVDA e VoiceOver e indicizzazione live restano da accertare. | 8,6 |
| [B27 · Cleanup e compatibilità](blocks/B27.md) | Quarantanove moduli ritirati con inventario dei consumer. Le facciate e le dipendenze ancora usate restano motivate, così il cleanup evita costi di migrazione senza beneficio provato. | 8,4 |
| [B28 · Collaudo integrato](blocks/B28.md) | Candidate identificata, replay, due build, 1.781 test e ritorno alle vecchie app con persistenza di una scrittura. Il perimetro è locale e sintetico, con evidenze esplicite. | 9,5 |
| [B29 · Rilascio e rollback](blocks/B29.md) | Cinque migrazioni registrate e SHA comune confermato dall’operatore. Il catalogo mancante sul primo push ha richiesto una correzione. Chiusura autorizzata con prove Web in produzione non eseguite, copia Storage omessa e attestazione ancora da pubblicare in Admin. | 7,5 |

## Valutazione dei 14 cambiamenti nelle note di rilascio

Questi voti guardano all’effetto percepibile sul prodotto e alle prove disponibili. Le note nominano ciò che è cambiato per chi usa il Web. La valutazione dei refactor interni resta nei blocchi sopra. [Catalogo 2.0.0](../../versions/releases/2.0.0.json)

| Cambiamento | Valutazione | Voto |
|---|---|---:|
| File originale per le immagini annuncio | Conserva fedeltà e orientamento. I byte originali possono contenere dati EXIF di posizione, un compromesso del contratto scelto. | 8,0 |
| Assistenza per checkout non disponibile | Fornisce una destinazione chiara quando il flusso legacy è indisponibile. | 7,8 |
| Tipo e URL dell’autore nei dati strutturati | Rende più precisa l’identità pubblica degli autori identificabili e conserva il trattamento degli annunci anonimi. | 8,3 |
| Limiti di richiesta e reinvio OTP | Riduce abusi e rende esplicito il tempo di attesa. La consegna effettiva delle email richiede riscontri sul dominio live. | 8,6 |
| Errori associati ai campi | Migliora il percorso di correzione e la navigazione da tastiera in accesso e registrazione. | 8,9 |
| Foto profilo WebP orientate e ritagliate | Rende uniforme l’output a 1024 × 1024 e limita il peso dei nuovi file. L’effetto sulle foto storiche dipende dal loro ciclo di aggiornamento. | 8,4 |
| Revoca del collegamento a un logo sponsor rimosso | Allinea la disponibilità pubblica all’associazione corrente dello sponsor. | 8,8 |
| Soglie e formati immagini | Regole omogenee sui nuovi upload di foto, annunci e sponsor. I limiti sono prevedibili per utenti e operatori. | 8,6 |
| Movimento ridotto sulla home | Rispetta la preferenza di sistema ed è verificato in Chromium anche dopo idratazione. | 8,8 |
| Riprova dopo errore della pagina | Offre un recupero esplicito dopo un guasto temporaneo. L’esito del retry dipende dalla disponibilità del servizio. | 8,1 |
| Salta al contenuto e focus dopo navigazione | Beneficio diretto per la tastiera. Il riscontro con lettori di schermo in produzione resta aperto. | 8,9 |
| Sitemap su errori e date facoltative | Evita la pubblicazione silenziosa di una sitemap incompleta e conserva URL con date facoltative mancanti. | 8,6 |
| Categorie e disponibilità del catalogo Staff | Allinea le nuove pubblicazioni Web e Admin alla stessa regola DB. Le ricevute pregresse sono state provate in upgrade. | 9,1 |
| Conferma email prima del profilo | Rende esplicito il possesso dell’indirizzo prima della compilazione. Le fixture coprono anche retry e compatibilità con intenti precedenti. | 8,9 |

## Giudizio conclusivo e attività residue

**8,8/10.** Il risultato più importante è la capacità di verificare nel repository ipotesi che prima richiedevano di ricostruire il flusso o lo stato del database a mano. I voti più alti vanno a bootstrap e drift, confini dei package e collaudo integrato. La struttura è più adatta allo sviluppo assistito perché una modifica può partire da un ingresso esplicito, avere un responsabile chiaro e produrre riscontri ripetibili. La complessità rimane visibile nei punti dove serve davvero, come transazioni, permessi, doppio reader e compatibilità con i dati preesistenti.

- **Rilascio.** B29 è completato per decisione di `amarsdk03`. Web e Admin sono attestati sul commit comune e il collaudo Admin è riportato positivo. La conferma Web con ora UTC è nel registro locale, mentre il push del catalogo aggiornato e la sua verifica nella build Admin sono ancora operazioni del responsabile. Le prove funzionali Web e le verifiche con lettori di schermo in produzione risultano non eseguite. [Verbale B29](RILASCIO-2.0.0.md)
- **Continuità operativa.** La copia del database è verificata con checksum. La copia dei file Storage è stata omessa su decisione dell’operatore. Restano separati la prova integrale di ripristino, l’attivazione del cestino e retention audit/Cron. Il rollback provato in B28 riguarda gli artefatti applicativi sullo schema espanso. [Rollback locale](blocks/B28.md#prova-di-rollback-delle-due-app) · [Runbook Dashboard](../dashboard/steps/16-verifica-rilascio/runbook-rilascio-recupero.md)
- **Attivazioni future.** I due reader SQL e la quota per rete delle segnalazioni sono opzioni già predisposte. L’attivazione dei reader richiede una decisione sulla base del costo DB e dei risultati nell’ambiente scelto. I casi finanziari Stripe restano assegnati al responsabile pagamenti. Cache persistente e nuovi servizi esterni restano fuori dal perimetro operativo della 2.0. [Annunci](blocks/B14.md) · [Profili](blocks/B15.md) · [Quote](blocks/B11.md) · [Pagamenti](blocks/B25.md) · [Interventi futuri](MASTER-PLAN.md#36-interventi-opzionali-o-futuri)

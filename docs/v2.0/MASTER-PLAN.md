# Bacheca Dilettanti 2.0 — Master plan del refactoring architetturale

## 1. Metadati del piano

| Voce | Valore |
|---|---|
| Prodotto | Bacheca Dilettanti · Web e Dashboard Admin |
| Documento | `docs/v2.0/MASTER-PLAN.md` |
| Data della ricognizione | 1 dicembre 2026 |
| Repository | [amarsdk03/bacheca-dilettanti](https://github.com/amarsdk03/bacheca-dilettanti) |
| Baseline applicativa | `main` · `1fbebdd0e2fbf2b98f1046a67dcee4954dfb8146` |
| Architettura concordata | Monolite modulare TypeScript condiviso, ospitato nei due deploy Next.js esistenti |
| Strategia | 29 blocchi, eseguiti da Codex uno alla volta, con integrazione progressiva e un solo rilascio finale |
| Primo blocco | [B01 — Baseline eseguibile](#b01) · GPT-6.2 Sol, reasoning medio |

**Indice**

| Sezioni | Percorso di lettura |
|---|---|
| 2–8 | [Approvazione](#2-stato-e-approvazione) · [Baseline Git](#3-baseline-git) · contesto, obiettivi, ambito, esclusioni e [metodo](#8-metodologia-di-analisi) |
| 9–11 | [Inventario e flussi](#9-fotografia-della-codebase) · [finding](#10-finding-confermati) · [audit precedenti](#11-riconciliazione-degli-audit) |
| 12–15 | [Bulletproof React](#12-bulletproof-react) · [alternative](#13-alternative-architetturali) · decisioni concordate e aperte |
| 16–19 | [Architettura di destinazione](#16-architettura-di-destinazione) · struttura, dipendenze e migrazione |
| 20–24 | [Database e API](#20-database-e-api) · [sicurezza](#21-sicurezza) · [testing](#22-testing-e-ci) · [documentazione](#23-documentazione-e-standard) · [versioni](#24-versionamento-della-piattaforma) |
| 25–30 | [Valutazioni](#25-valutazione-degli-interventi) · roadmap · [tabella dei blocchi](#27-tabella-dei-blocchi) · [schede](#28-schede-implementative) · dipendenze · modelli |
| 31–37 | [Checkpoint](#31-checkpoint-e-stati) · [Definition of Done](#32-definition-of-done) · [rilascio e rollback](#33-rilascio-e-rollback) · metriche · rischi · opzioni future · [istruzioni per gli agenti](#37-istruzioni-operative-per-gli-agenti) |

## 2. Stato e approvazione

**Piano approvato.** L’utente assegna un blocco alla volta. Codex segue l’intero ciclo del blocco, dalla scheda alla chiusura, ed esegue anche le verifiche di revisione. La tabella §27 riporta lo stato corrente.

## 3. Baseline Git

`main` e il riferimento locale `origin/main` puntavano a `1fbebdd0e2fbf2b98f1046a67dcee4954dfb8146`. Il commit ha per oggetto `v1.1.0 - Ultime modifiche pre-release a livello codebase`. I tag locali osservati sono `v0.8.0` e `v1.0.0`. Il nome `docs/v1.5/`, la versione dei manifest npm, l’oggetto del commit e la versione Web pubblicata hanno provenienze distinte.

Prima della stesura, il solo diff locale era [maintenance-response.ts](../../apps/admin/src/lib/maintenance-response.ts). Cambia l’immagine da `/logo.png` a `/apple-touch-icon.png` e il testo della pagina di manutenzione. Il matcher del proxy Admin contempla già l’asset. Rileggere il diff prima di un incarico in quest’area e rispettare il lavoro dell’utente. Il presente Markdown si aggiunge alla baseline come deliverable documentale.

## 4. Contesto

Il monorepo npm ospita due app Next.js e due package condivisi. La Web pubblica e visualizza annunci e profili, gestisce l’area personale e le interazioni. Admin gestisce moderazione, distribuzione, utenti, profili, inviti, segnalazioni e audit. Supabase fornisce Auth, PostgreSQL, Data API e Storage. Alcune operazioni delicate sono già transazionali in SQL. La presenza di due interfacce che operano sulle stesse entità rende prioritari contratti di privilegio espliciti e compatibilità tra release.

## 5. Obiettivi

1. Rendere riproducibili schema, permessi, tipi e verifiche da un checkout pulito.
2. Condividere i casi d’uso che oggi attraversano Web e Admin, preservando il contesto di sessione appropriato.
3. Ridurre i dati trasferiti e il lavoro applicativo delle directory pubbliche a parità di risultati.
4. Rendere form, componenti e feature modificabili per responsabilità, con test mirati e contesto ridotto per ogni agente.
5. Rendere verificabili i contratti HTTP esposti, le note di versione e le condizioni del rilascio.

## 6. Ambito

Architettura applicativa dei due workspace, package, tipi e adapter Supabase, SQL additivo, UI condivisa, sicurezza, accessibilità, SEO, errori, CI, documentazione tecnica e cronologia piattaforma. La pagina `/versioni-sito-web` è l’ampliamento funzionale Admin richiesto. Le correzioni che cambiano l’esperienza passano per i blocchi dedicati e la relativa decisione.

## 7. Interventi esclusi

Restyling, nuove applicazioni o API per partner, terzo deploy backend, riattivazione delle categorie o priorità sospese, modifiche distruttive allo storico SQL, migrazioni intermedie in produzione e nuovi costi impliciti. Cestino, retention/Cron e prova completa di restore mantengono il proprio iter manuale. Preservare URL, flussi Auth, UX, ranking, filtri, conteggi, temi, permessi, dati storici e integrazioni salvo variazione approvata. I test degli agenti usano esclusivamente fixture e servizi locali con credenziali sintetiche.

## 8. Metodologia di analisi

Lette le istruzioni [root](../../AGENTS.md), [Web](../../apps/web/AGENTS.md) e [Admin](../../apps/admin/AGENTS.md), manifest, lockfile, guide Next installate, sorgenti applicativi, import, route, query, migrazioni, tipi, fixture, runner, audit e resoconti di rilascio. Il perimetro numerico usa `git ls-files` sulla baseline applicativa. Il grafo usa il parser TypeScript installato e risolve sorgenti locali, alias delle app, subpath dei workspace e import dinamici letterali. I confronti di duplicazione normalizzano i fine riga. L’inventario dei tipi descrive il contratto TypeScript versionato.

**Verifiche eseguite durante la ricognizione:** ESLint globale terminato con codice 0 senza diagnostiche. Tutti i 10 test di [interessi-database.test.mjs](../../tests/interessi-database.test.mjs) superati su PGlite in memoria, con ambiente del processo privo di credenziali remote. Suite completa, typecheck Web/Admin, browser, build e benchmark della 2.0 sono verifiche future. Distinguere questi risultati dalle attestazioni umane e dalle esecuzioni storiche.

## 9. Fotografia della codebase

| Area | Misura iniziale | Significato |
|---|---:|---|
| Repository | 1.361 file tracciati | Inclusi asset, documentazione, tooling e istruzioni agent, prima della creazione del master |
| Web | 505 file, 448 TS/TSX sotto `src` | 27 file `page.tsx`, 9 Route Handler |
| Admin | 276 file, 254 TS/TSX sotto `src` | 13 file `page.tsx`, 21 Route Handler. La pagina dinamica serve più sezioni |
| Package | 94 file, 91 TS/TSX sotto `src` | `@bacheca/database` e `@bacheca/announcements` |
| Confini React | 793 sorgenti TS/TSX nelle tre aree, 199 direttive iniziali `use client`, 22 `use server`, 86 moduli marcati `server-only` | Conteggio di file. Dimensione dei bundle e numero di action sono metriche distinte |
| Database | 134 file in `supabase`, 107 migrazioni | PostgreSQL 17 configurato, schemi Data API locali `public` e `graphql_public` |
| Tipi DB | 36 tabelle e 81 funzioni nominate in `Database["public"]` | I 39 nomi distinti di RPC `.rpc("letterale")` rilevati hanno una voce nei tipi. Verificare anche firme, grant, chiamate indirette e risultati JSON |
| Verifiche | 164 file in `tests`, 141 `*.test.mjs` scoperti dal runner, 46 file in `scripts` | Node, SQL in memoria e browser con servizi sintetici |
| Documentazione | 84 file in `docs`, 40 sotto `.agents` | Documentazione tecnica corrente, skill e fonti storiche da distinguere |
| Toolchain | Node locale `24.19.0`, Next risolto `16.4.5` in entrambe le app, React dichiarato `19.2.4`, `eslint-config-next` `16.2.10` | Il range Next nei manifest parte da `16.2.10`. Consultare le guide corrispondenti al modulo installato |
| CI | Flat config ESLint, `qodana.yaml`, nessun workflow GitHub Actions tracciato | Regole GitHub e Vercel esterne da attestare separatamente |

**Flussi da seguire quando si modifica un dominio**

| Flusso | Percorso e invariante |
|---|---|
| Interessi | Card/dettaglio → dialog → `submitInterest` → identità verificata → `submit_manifestazione_interesse_v2` → tabella privata. Per la decisione Admin usa la sessione verificata e `admin_decide_interest_v1`. Decisione e notifica di approvazione sono transazionali. Lo storico usa un client di sessione e `my_interest_history` |
| Pubblicazione | Wizard → validazione condivisa → sessione oppure OTP → verifica immagine/upload → RPC → ricevuta → invalidazione. Un retry conserva identità dell’invio, esito e proprietà degli oggetti Storage |
| Creazione Admin | Wizard/import WhatsApp → normalizzazione bozza → servizio e guardie → RPC → ricevuta. Cataloghi e form condivisi devono accettare anche dati e abilitazioni specifici di Admin |
| Profili/media | Editor → controllo proprietario → decodifica/ottimizzazione → Storage → metadati. I reader Web/Admin autorizzano lo scope e servono l’immagine con cache privata. Il profilo principale ha anche un riferimento aggiornato separatamente |
| Directory | Parametri URL → normalizzazione → selezione candidati → visibilità → filtri/faccette → ordine → pagina → arricchimenti. Alcuni annunci non elencati sono accessibili tramite link diretto |
| Interazioni/notifiche | Follow o salvataggio → action con identità verificata → persistenza/RPC → attività e notifiche → lettura paginata dell’account. La route notifiche imposta `private, no-store` |
| Stripe storico | Checkout, completamento e webhook sono ingressi distinti. Il webhook verifica la firma sul payload e sincronizza tramite RPC. La sospensione delle nuove priorità coesiste con ricevute e rimborsi storici |
| Editoriale | `apps/web/public/aggiornamenti` → front matter → articolo, metadata e sitemap. I dodici Markdown tracciati sono contenuti del prodotto |

## 10. Finding confermati

| Evidenza | Conseguenza progettuale |
|---|---|
| [Directory annunci](../../apps/web/src/features/annunci/server/queries.ts), `loadPublicAnnouncementDirectory`, righe 811–912. Conteggio e `range` nel percorso semplice. Ricerca e filtri avanzati raccolgono batch, calcolano conteggi regionali e applicano `slice` | Ottimizzare il secondo percorso conservando il primo come riferimento di parità |
| [Directory profili](../../apps/web/src/features/profili/server/queries.ts), `getProfileDirectory`, righe 584–627. Batch da 500, conteggio esatto, immagini, highlights e attività sui candidati prima della pagina | Separare costo del ranking, faccette e arricchimenti. Restituire proiezioni card e i soli aggregati necessari |
| [Ranking](../../apps/web/src/features/profili/profile-directory-ranking.ts), `sortRankedDirectoryProfiles`. Ordine per completezza, attività, hash con seed, identità finale | Congelare seed e clock. Verificare confronto testuale, valori nulli e parità anche sul valore finale |
| [Export announcements](../../packages/announcements/package.json). Il package contiene cataloghi, profili, registrazione, validazione, servizi con Supabase e componenti React. [La ricerca squadre](../../packages/announcements/src/features/profilo/server/public-team-profiles.ts) già riceve il client | Estrarre responsabilità e mantenere temporaneamente i subpath consumati |
| Import/export risolti: `dettagli-profilo → profilo` 43, `pubblica-annuncio → profilo` 25, direzione inversa 8. Nessun ciclo fra i singoli moduli risolti | Il ciclo logico fra feature giustifica regole incrementali. Import calcolati ed entry esterni restano fuori dal grafo |
| Dalle entry client, fermando la traversata alle action, nessun percorso rilevato verso `server-only`. Alcuni figli client accettano callback ordinarie | Analizzare anche moduli privi di marker, dati serializzati e bundle, evitando false segnalazioni sui figli già interni a un albero client |
| [ProfileDetailsForm condiviso](../../packages/announcements/src/ui/publication/features/profilo/ProfileDetailsForm.tsx) 1.365 righe, `IlTuoProfilo` 1.242, `Registrati` 893, [AnnouncementDetailsForm condiviso](../../packages/announcements/src/ui/publication/features/pubblica-annuncio/components/AnnouncementDetailsForm.tsx) 605. Il wrapper Web di `ProfileDetailsForm` ha due righe | Separare transizioni, sezioni e validatori nell’implementazione condivisa e verificare entrambi i consumer |
| Query annunci 1.091 righe, action profilo 654. Admin `TechText` 1.075 e `GradientASCII` 917. [DistributionWorkspace](../../apps/admin/src/features/distribution/components/DistributionWorkspace.tsx) combina fetch, URL, selezione, rendering e azioni | Intervenire in base a coesione e rischio operativo. La lunghezza degli effetti grafici da sola non giustifica la riscrittura |
| Otto gruppi di sorgenti identici dopo normalizzazione dei fine riga con almeno un percorso sotto `ui`, inclusi skeleton, toggle e utility `cn` | Consolidare i contratti equivalenti dopo confronto di CSS, temi e focus |
| [Reader immagine annuncio](../../apps/web/src/app/api/metadata/annuncio-immagine/route.ts), riga 34. Download privilegiato da percorso persistito, con controlli accesso, allowlist MIME e `nosniff`. [Action profilo](../../apps/web/src/features/profilo/server/actions.ts), `saveProfileImage`, aggiorna due riferimenti DB separatamente | Verificare legame risorsa/oggetto su lettura e scrittura. Rendere atomici i riferimenti e recuperabile il cleanup. Esposizione live non attestata |
| [Storico interessi](../../apps/web/src/features/interessi/server/history.ts), riga 56. Il reader controlla contenitore, lunghezza e cursore, poi converte con `as unknown as InterestHistoryPage` | Validare i campi usati di ogni elemento prima della proiezione |
| `apps/web/public/banner-pubblicita/placeholder.png` pesa 8.590.216 byte. Le due directory lo referenziano tre volte ciascuna | Misurare trasferimento reale e resa. Il numero di riferimenti DOM da solo non misura il traffico |
| [Registro sezioni](../../apps/admin/src/features/dashboard/sections.ts), riga 35. `/versioni-sito-web` usa la route dinamica protetta con `ComingSoon` | Creare la pagina dedicata mantenendo URL, registrazione e guardia |
| [Prima migrazione](../../supabase/migrations/20260823154343_registration_profile_provisioning.sql), riga 159 e seguenti. Usa `public.utente` e `public.profilo` preesistenti. Il [runbook 03B.2](../dashboard/steps/03b2-ripristino-locale.md) distingue snapshot post-foundation e baseline antecedente | Definire un bootstrap con punto di taglio verificato. Il replay anteriore dipende dalla disponibilità della relativa base |

## 11. Riconciliazione degli audit

I riferimenti numerici sono quelli del [master audit](../audit/AUDIT-MASTER.md). I percorsi di settembre precedono il monorepo. Classificare separatamente evidenza nel codice, configurazione hosted e impatto misurato. Per le verifiche media successive alla ricognizione, vedere il [checkpoint B10](blocks/B10.md#evidenze-e-checkpoint-finale). Quote, risposte prima della verifica email e diagnostica successive sono documentate nella [scheda B11](blocks/B11.md).

| Finding storici | Esito e blocco di destinazione |
|---|---|
| [01-F01, F02](../audit/01-segreti-git.md) | **Non verificabile** la modalità effettiva delle credenziali locali senza leggerle. **Ancora presente** l’assenza di secret scanning versionato in Actions. B03 distingue scanning CI, impostazioni esterne e segreti sintetici |
| [02-F01–F04](../audit/02-sicurezza-server-auth.md) | **Ancora presenti nel codice** risposte distinte sullo stato email, percorsi OTP differenti, identità anonima delle segnalazioni basata su cookie e lavoro Storage prima dell’esito finale di pubblicazione. Efficacia delle difese perimetrali non verificata. B11/B12 |
| 02-F05, F06 | **Risolto nel codice** il redirect del gate tramite [sanitizeSiteAccessNextPath](../../apps/web/src/lib/site-access.ts). **Non verificabile integralmente** la difesa CSRF dei POST checkout sull’intera catena. Distinguere Server Actions, POST browser e webhook. B11/B25 |
| [03-F01, F02](../audit/03-autorizzazioni-supabase.md) | **Parzialmente risolto** il quadro media con guardie, MIME e cache privata. Resta il download da percorso persistito. **Non verificabile** la fotografia completa dei permessi hosted. B04/B05/B10 |
| [04-F01–F03](../audit/04-consistenza-database.md) | Il replay [B12](blocks/B12.md) ha confermato il validatore Staff privo di chiamanti in B11. La migrazione B12 lo applica ai nuovi invii Web e Admin. **Ancora presente** la scrittura separata della foto. **Non verificabile** il beneficio di un ulteriore indice inviti dai soli file SQL. B05/B10/B12 |
| [05-F01–F04](../audit/05-pagamenti-stripe.md) | **Ancora presenti nel sorgente** i rami rilevanti per ricevuta non ancora disponibile, importo del singolo rimborso, gate/manutenzione e controllo protocollo che costruisce un errore senza lanciarlo. Impatto sui pagamenti reali non verificato. B25 |
| [06-F01, F02](../audit/06-privacy-dati.md) | **Risolto** il default newsletter, ora `false` in registrazione e conferma pubblicazione. **Ancora presente** l’upload dei byte originali per l’immagine annuncio dopo controllo MIME. B10 verifica orientamento e metadata sui nuovi upload |
| 06-F03–F07 | **Non verificabili** retention esterna, processi effettivi di export/cancellazione e archivio legale del fornitore. **Parzialmente risolta** la minimizzazione dei log. La fotografia privacy di settembre è **superata** come descrizione corrente. Conservare l’evidenza datata. B02/B11 |
| [07-F01–F04](../audit/07-qualita-react-typescript.md) | **Parzialmente risolto** il tema boundary, presente nel segmento Admin e assente come `error.tsx` nel Web. **Parzialmente presente** il tema callback client. **Superato** il conteggio storico di otto warning dall’esecuzione lint della ricognizione. Clock e ID da isolare dove influiscono sui test. B13/B18–B21/B26 |
| [08-F01–F06](../audit/08-performance.md) | **Parzialmente risolto** F01 negli annunci semplici. **Ancora presenti** arricchimenti multipli, invalidazioni locali e asset pesante. **Non verificabile** il costo attuale di dettagli, immagini responsive, JS globale e cache senza misure. B13–B16/B26 |
| [09-F01–F05](../audit/09-seo-indicizzazione.md) | **Non verificabile** l’indice pubblico odierno. **Parzialmente presente** la sitemap incompleta su errore, ora `force-dynamic`. **Presenti** le faccette esplorabili e `Person` per l’autore registrato dell’annuncio. **Non verificabile** l’origine hosted. B26 |
| [10-F01–F04](../audit/10-accessibilita.md) | **Presenti nel sorgente** il colore dei link già segnalato, l’animazione del titolo senza guardia locale rilevata e il problema strutturale del salto della navigazione. **Parzialmente verificato** il tema associazione errori/focus nei form attuali. B26 verifica CSS computato, tastiera, preferenze e tecnologie assistive |
| [11-F01–F03](../audit/11-gap-roadmap.md) | **Superati** dalla sospensione esplicita sul Web delle tre categorie e dall’introduzione della moderazione Admin. Preservare abilitazioni Admin e consultazione dei dati storici |
| 11-F04, F05 | **Non verificabili** configurazione/consegna SMTP hosted e gestione esterna delle campagne newsletter. Conservare template e consensi |
| [12-F01–F04](../audit/12-pulizia-tooling.md) | B27 ritira le entry Web legacy senza ingressi nel repository e aggiorna il riferimento obsoleto del checkout. B24 registra la data di push 1.0. Il contatore editoriale deriva ancora dallo slug e la sua eventuale variazione richiede una decisione editoriale. [Inventario B27](blocks/B27.md) |

**Dashboard.** La consegna del 28 ottobre e l’accettazione live sono conferme storiche dell’utente, distinte dal collaudo locale dell’agente. I runbook conservano le operazioni dedicate per cestino, retention e restore. La 2.0 riusa queue, audit, guardie e servizi Admin. [Chiusura Dashboard](../dashboard/steps/16-verifica-rilascio/chiusura-finale.md)

**v1.5.** Sospensioni, promemoria di registrazione, contatti privati, storico interessi, sponsor, manutenzione e moderazione risultano implementati. Il piano registra la riconciliazione di quattro versioni nel migration ledger il 1° dicembre e, nell’ultima verifica documentata del blocco moderazione, 1.720 test superati. L’utente ha confermato durante la pianificazione 2.0 il rilascio delle due app con moderazione e l’applicazione di `20261130233759`. Lo stato del bucket foto, della cache CDN e degli altri adempimenti manuali ha evidenze distinte. [Piano storico v1.5](../v1.5/master-plan.md)

## 12. Bulletproof React

| Principio | Applicazione a Bacheca |
|---|---|
| Colocation e feature-based architecture | UI, stato URL, validazione specifica e test vicini alla feature. La route compone i moduli. Promuovere a package una responsabilità condivisa o un confine concreto di privilegi |
| Architettura unidirezionale | Regole automatiche ai package e ai nuovi import. Per le feature esistenti, lista decrescente di eccezioni verificate |
| Component composition | Estrarre sezioni e controlli con contratto riconoscibile. Una primitive UI ignora RPC, profili sportivi, stato della sessione e navigazione dell’app |
| API layer | L’esempio App Router prefetch di `discussions` usa client HTTP e hydration React Query. Bacheca può chiamare direttamente il servizio dal Server Component. I client browser tipizzati servono gli endpoint realmente consumati |
| Stato | URL per filtri, pagina e navigazione condivisibile. Stato del form vicino al wizard. Stato server letto sul server. Zustand resta per i consumer che giustificano condivisione client |
| Errori e sicurezza | Boundary per segmento, risultati attesi tipizzati, autorizzazione effettiva lato server e DB. Conservare cookie SSR, verifica sessione Admin e distinzione dei client Supabase |
| Test e performance | Combinare funzioni pure, test di integrazione e pochi E2E rappresentativi. Mantenere Node/PGlite. Splitting e lazy loading guidati dai bundle effettivi |
| Standard | Lint, convenzioni e formattazione incrementale. L’esempio dichiara Next 14, React 18 e `next lint`. Le guide installate con Next 16.4.5 governano questa repository |

Riferimenti primari: [struttura e import](https://github.com/alan2207/bulletproof-react/blob/master/docs/project-structure.md), [esempio App Router](https://github.com/alan2207/bulletproof-react/blob/master/apps/nextjs-app/src/app/app/discussions/page.tsx), [API layer](https://github.com/alan2207/bulletproof-react/blob/master/docs/api-layer.md), [componenti](https://github.com/alan2207/bulletproof-react/blob/master/docs/components-and-styling.md), [stato](https://github.com/alan2207/bulletproof-react/blob/master/docs/state-management.md), [errori](https://github.com/alan2207/bulletproof-react/blob/master/docs/error-handling.md), [sicurezza](https://github.com/alan2207/bulletproof-react/blob/master/docs/security.md), [testing](https://github.com/alan2207/bulletproof-react/blob/master/docs/testing.md), [performance](https://github.com/alan2207/bulletproof-react/blob/master/docs/performance.md), [standard](https://github.com/alan2207/bulletproof-react/blob/master/docs/project-standards.md).

## 13. Alternative architetturali

| Alternativa | Beneficio | Costo, rischio e scelta |
|---|---|---|
| Servizi interni a ciascuna app Next | Cambiamento iniziale minimo, cookie e deploy già disponibili | Aumenta il coordinamento tra implementazioni equivalenti. Adatto alle feature esclusive di una sola app |
| **Package backend TS condiviso** | Un’implementazione per caso d’uso condiviso, chiamate in-process, test locali, riuso RPC, nessun servizio aggiuntivo | Richiede export controllati, gestione esplicita del privilegio e compatibilità dei due deploy. **Scelta concordata** |
| Express autonomo | Runtime Node utile per SDK e dipendenze native, deploy e scaling indipendenti | Terzo deploy, rete, autenticazione tra processi, timeout, tracing e costi operativi. Nessun consumer esterno previsto nella 2.0. [Express su Vercel](https://vercel.com/docs/frameworks/backend/express) |
| Hono autonomo | API basata sugli standard Web e più runtime disponibili | Separazione HTTP e trust boundary hanno gli stessi costi applicativi. Compatibilità di `sharp`, Node e cookie da dimostrare. Rinviare fino a un consumer indipendente. [Runtime Hono](https://hono.dev/docs/concepts/routers) |

| Infrastruttura valutata | Condizioni e limiti consultati il 1° dicembre 2026 | Decisione |
|---|---|---|
| Vercel esistente | Hobby destinato all’uso personale non commerciale. Il listino mostra Pro da USD 20/mese e consumi ulteriori secondo piano. [Prezzi](https://vercel.com/pricing) · [Fair use](https://vercel.com/docs/limits/fair-use-guidelines) | Mantenere i due deploy. L’utente conferma un piano idoneo all’uso commerciale. Nessun nuovo canone previsto |
| Cloudflare Workers | Free indica 100.000 richieste/giorno e 10 ms CPU per invocazione. Paid parte da USD 5/mese. Compatibilità Node e termini Free richiedono verifica per il carico concreto, in particolare pagamenti e media. [Prezzi](https://developers.cloudflare.com/workers/platform/pricing/) · [Compatibilità Node](https://developers.cloudflare.com/workers/runtime-apis/nodejs/) · [Termini](https://www.cloudflare.com/terms/) | Possibile destinazione futura per un adapter HTTP leggero |
| Supabase Edge Functions | Quota Free indicata di 500.000 invocazioni, memoria 256 MB, CPU 2 s e durata Free 150 s. L’accordo contempla usi aziendali nei limiti del piano e dell’ordine. [Prezzi](https://supabase.com/docs/guides/functions/pricing) · [Limiti](https://supabase.com/docs/guides/functions/limits) · [Termini](https://supabase.com/terms) | Valutare per una funzione autonoma vicina ai servizi Supabase. Trasferire l’intero backend aggiunge runtime, gestione e latenza |

I listini sono riferimenti di pianificazione. Volumi effettivi, posti fatturati, regioni e fattura dell’account non sono stati ispezionati.

## 14. Decisioni concordate

- Web e Admin come soli consumer previsti. Moduli TS condivisi con adattatori Next nelle app.
- Vercel già idoneo secondo l’utente. Preferenza per limiti e servizi gratuiti. Segnalare e approvare eventuali nuovi costi prima dell’attivazione.
- Integrazione e collaudo progressivi, un solo rilascio finale.
- Baseline solo schema versionata e job DB isolato dedicato. Node/PGlite per il lavoro quotidiano.
- Pilota Manifestazioni d’interesse in due passi, prima letture/DTO e poi invio/moderazione.
- Versione Web deployata su conferma del responsabile, distinta dalla versione presente nel repository.
- Provenienza tramite Git e checkpoint. Commenti per le invarianti non evidenti.
- Correzioni con effetto sulla UX in blocchi dedicati e attivazione dopo approvazione esplicita del comportamento.

## 15. Decisioni aperte e condizioni per risolverle

| Decisione rinviata | Evidenza necessaria | Punto di decisione |
|---|---|---|
| Soglie antiabuso e risposte osservabili | Quote esistenti, costo per operazione, identità affidabili, comportamento legittimo e su indisponibilità | B11, approvazione prima di attivare |
| Indici, FTS, cache persistente | Fixture rappresentative, benchmark, `EXPLAIN` e prova di invalidazione | B13–B16 |
| Rimedi finanziari per Stripe legacy | Matrice degli eventi sintetici, conferma del perimetro operativo e dell’esito atteso | B25 |
| Costi incrementali | Quota disponibile, volume previsto e costo del job/servizio | Prima dell’attivazione |
| Stato bucket foto/CDN e dettagli residui hosted | Attestazione manuale del responsabile, separata dalla conferma sulla moderazione | Prima del rilascio di cambi che ne dipendono |

## 16. Architettura di destinazione

```mermaid
flowchart TD
  W[Web: route, RSC, action] --> B[Backend per dominio]
  A[Admin: route, RSC, action] --> B
  W --> U[UI condivisa]
  A --> U
  U --> D[Domain]
  B --> D
  B --> T[Database: tipi]
  B --> S[Supabase: sessione o capacità privilegiata esplicita]
  S --> P[PostgreSQL: RLS, RPC e transazioni]
  S --> M[Storage e Auth]
  H[Specifica HTTP Web o Admin] --> C[Tipi e contract test]
```

L’identità proviene dalla sessione dell’app chiamante. Il servizio riceve capacità adatte all’operazione, restituisce un risultato di dominio e delega all’adattatore il trasporto HTTP o la risposta della Server Action. Una sola transazione governa le scritture che devono riuscire o fallire insieme.

## 17. Struttura proposta

```text
apps/web             Route, RSC, action, cookie Web, UX pubblica e area personale
apps/admin           Route, RSC, action, sessione Admin e workspace amministrativi
packages/domain      Modelli puri, cataloghi, invarianti e trasformazioni condivise
packages/backend     Casi d’uso e accesso server per dominio e livello di privilegio
packages/database    Tipi Supabase generati e API di tipo stabili
packages/ui          Primitive e form condivisi, mediante export distinti
contracts/http       Specifiche Web e Admin, schemi HTTP ed esempi sintetici
supabase             Migrazioni storiche, nuove migrazioni e bootstrap verificato
versions             Cronologia piattaforma e conferme di release
```

`domain`, `backend` e `ui` nascono con il primo consumer migrato. `@bacheca/announcements` diventa una facciata di compatibilità a tempo. I form di pubblicazione hanno un subpath esplicito distinto dalle primitive. `contracts/http` parte come directory. Configurazioni condivise, SDK esterno e package API client separato richiedono consumer o cicli di distribuzione indipendenti.

## 18. Regole architetturali

1. `domain` espone funzioni pure e tipi di prodotto. Un DTO pubblico è un’allowlist intenzionale. Relazioni PostgREST e righe complete del DB restano nel backend.
2. `backend` riceve il minimo necessario al caso d’uso. Distinguere lettura pubblica, operazione con sessione e operazione privilegiata. Vietare un contesto universale con accesso indiscriminato a `service_role`.
3. Cookie, `FormData`, `NextRequest`, `redirect`, `revalidatePath` e rendering rimangono negli adattatori Next. Dichiarare la dipendenza da Node quando un servizio la richiede. Le funzioni pure sono importabili senza Next.
4. Le feature Admin esclusive, ad esempio presentazione del registro e composizione delle tabelle, rimangono nella dashboard. I controlli di accesso valgono per ogni ingresso anche dopo l’estrazione.
5. Le app possono dipendere dai package. I package non importano app. UI e client non importano backend. Le primitive UI non importano i form di dominio. Vietare subpath interni fuori dagli export dichiarati.
6. Comporre le feature nell’app evitando dipendenze circolari. All’inizio consentire solo gli accoppiamenti preesistenti inventariati. Ridurre l’elenco a ogni estrazione.

## 19. Strategia di migrazione progressiva

Per ogni dominio caratterizzare il vecchio ingresso, estrarre l’implementazione, mantenere il vecchio subpath come re-export e migrare i consumer un gruppo alla volta. Eliminare l’adattatore dopo controllo di import statici/dinamici, script, fixture e typecheck delle due app. Separare le revisioni di comportamento dalla riformattazione estesa. Lavorare su un branch di integrazione 2.0 e PR piccole, verificando prima che i merge intermedi non causino deploy di produzione. Il doppio reader nelle directory serve il confronto su fixture locali. La strategia di cutover mantiene le vecchie letture disponibili durante la finestra di rollback.

## 20. Database e API

**Catena delle fonti.** Baseline verificata al suo punto di taglio + migrazioni successive → schema locale → tipi generati. Uno snapshot post-foundation può inizializzare una nuova installazione al suo punto di taglio. Registrare separatamente il periodo storico di cui si può provare l’upgrade. Nel manifest del bootstrap riportare versione PostgreSQL, estensioni, origine, data, checksum, ultima migrazione inclusa, oggetti gestiti da Supabase e limiti di provenienza.

Separare bootstrap e upgrade di un database esistente. Provare installazione pulita dal punto supportato e aggiornamento da una baseline precedente disponibile. Per il periodo non ricostruibile registrare il limite. Rigenerare su ambiente locale i tipi pubblici con CLI fissata, confrontare con [il contratto attuale](../../packages/database/src/index.ts), localizzare le eventuali aggiunte manuali e spostare gli override motivati in un file distinto. La CI fallisce su diff inatteso dopo la generazione.

Inventariare dal catalogo locale schemi, tabelle, viste con modalità invoker, enum e check, FK e azioni di cancellazione, indici e predicati, trigger e ordine, overload RPC, proprietari, `search_path`, RLS, grant di tabella/colonna/funzione e privilegi impliciti di `PUBLIC`. Tenere separati schema gestito, oggetti applicativi e configurazione dei bucket. I modelli di dominio codificano le invarianti, i mapper proiettano verso DTO specifici e il compilatore verifica i consumer. Testare la forma runtime dei JSON restituiti.

**OpenAPI.** Usare **3.1.2**, coperta dalla famiglia 3.1 supportata da `openapi-typescript`. Due entry YAML, Web e Admin, distinguono anche le route omonime con autorizzazioni diverse. File per dominio via `$ref`. Ogni operation descrive metodo, path, input, risposta, errori, sicurezza, autorizzazione, limiti effettivi, cache ed esempio sintetico. Includere stream/binari, redirect, CSV, firma webhook e risposte vuote dove effettivi. Le action interne e le RPC sono documentate nelle schede feature. [Specifica OpenAPI](https://spec.openapis.org/oas/v3.1.2.html) · [Generazione TypeScript](https://openapi-ts.dev/introduction)

Generare tipi HTTP, validatori degli schemi esposti e documentazione statica interna. Collegare l’adattatore al DTO HTTP tramite mapper quando il dominio differisce. Validare input non fidati e payload JSON non garantiti dal DB. Conservare status code, cookie, header e comportamento dei consumer. Rendere obbligatori lint della specifica, risoluzione dei riferimenti, diff dei generati, confronto breaking con la base e contract test sui veri handler locali. Nessun nuovo prefisso URL necessario per la 2.0. Versionare esplicitamente un nuovo contratto davanti a una modifica incompatibile approvata.

## 21. Sicurezza

- **Sessione e autorizzazioni.** Conservare `getClaims`/verifica utente secondo il flusso Web, buffer cookie Admin e [verifyAdminContext](../../apps/admin/src/features/auth/server/context.ts) con `admin_get_context_v1`. Derivare l’ID attore dalla sessione verificata. Ogni action e handler autorizza risorsa e operazione. Testare anonimo, proprietario, altro utente, Admin, sessione revocata ed errore del servizio.
- **Privilegi SQL.** Preservare revoche, grant minimi, proiezioni, ownership, lock e `SECURITY DEFINER` necessari. Revisionare ogni funzione privilegiata insieme a proprietario, esecutori, schemi esposti e `search_path`. Verificare insieme RLS e grant. Query parametrizzate e allowlist per chiavi di ordinamento.
- **Media.** Distinguere discovery, dettaglio tramite link, proprietario e Admin. Validare formato canonico del riferimento, bucket e legame con la risorsa. Controllare dimensione, byte effettivi, limite pixel, MIME in risposta e accesso a oggetti privati. Migrare i riferimenti DB in transazione e ritentare il cleanup dopo commit. Approvazione separata per cambiare oggetti già pubblicati o intervenire su bucket/CDN.
- **Abusi.** Riutilizzare quote e lock PostgreSQL. Per nuove difese serverless usare contatori atomici condivisi con scadenza, prima di lookup costosi, upload o invio. Distinguere tentativi OTP per identità verificabile, chiamante e flusso, pubblicazione per account, segnalazioni per sorgente/risorsa e interessi per mittente/destinazione. Per IP usare solo provenienza documentata dal proxy fidato, HMAC con finestra e retention minima. Stabilire comportamento in caso di indisponibilità e `Retry-After` per HTTP. Un contatore in RAM ha portata di singola istanza. Preservare 10 interessi/giorno e 60 giorni per destinazione.
- **Browser e webhook.** Conservare validazione origine dei redirect, cookie appropriati e firma Stripe sul corpo originale. Accessi browser same-origin, CORS chiuso salvo necessità documentata. Verificare CSRF sulle mutazioni con cookie, escaping JSON-LD, rendering Markdown e CSS dinamico. Valutare CSP in modalità di sola segnalazione su fixture compatibili con LegalBlink e analytics prima di proporre enforcement.
- **Diagnostica.** Errori attesi tipizzati, errori inattesi redatti. Log strutturati con operazione, esito, codice e correlation ID generato/validato al confine. Escludere token, recapiti, messaggi, file, payload e indirizzi IP in chiaro. Separare telemetria tecnica dall’audit amministrativo persistente.
- **Remoto.** Se il catalogo locale lascia dubbi materiali, aprire un’operazione separata per confronto **di soli metadati**, con progetto, scopo, campi, responsabile e autorizzazione specifici. Registrare diff minimizzato. Test, tentativi di accesso, restore e benchmark degli agenti usano esclusivamente servizi locali e identità sintetiche.

## 22. Testing e CI

Mantenere `node:test`, PGlite e fixture esistenti. I test basati sulla lettura del sorgente coprono alcuni vincoli strutturali. Affiancarli a prove di comportamento per transazioni, filtri e serializzazione. Job PostgreSQL/Supabase isolato per replay, grant, PostgREST e tipi. Usare copie prive di env reali per processi Next e browser. Gli script Admin `--production` eseguono il profilo di build **locale** del runner. Lo script che carica `apps/admin/.env.local` non è un entry point generico per la CI.

| Quando | Verifiche |
|---|---|
| Sviluppo del blocco | Test di caratterizzazione prima della modifica, test mirati dopo, lint e typecheck pertinenti, confronto delle evidenze |
| Pull request | `npm ci`, lint, entrambi i typecheck per codice condiviso, test pertinenti, import, generati/contratti, release notes. Suite completa sui cambi trasversali |
| Cambi SQL | Job DB isolato per bootstrap, upgrade, catalogo, permessi, firme e diff dei tipi |
| Release candidate | Suite completa, build isolate Web e Admin, QA browser 390/1440, test accessibilità e regressione visiva mirata, benchmark e prova di rollback locale |
| Packaging/runtime/tracing | Build delle app interessate anche durante l’integrazione. Evitare build di produzione ripetute per modifiche marginali |

Eseguire audit dipendenze e secret scanning con output redatto, distinguendo advisory, raggiungibilità e mitigazione. Le impostazioni di branch protection e i minuti Actions appartengono al responsabile repository. I comandi centrali partono dagli [script npm root](../../package.json) e dal [runner dei test](../../scripts/run-tests.mjs).

## 23. Documentazione e standard

Il README orienta verso app, comandi e documentazione corrente. Gli `AGENTS.md` contengono istruzioni locali effettivamente diverse. I README delle feature significative descrivono obiettivo, responsabilità, ingressi, file e componenti principali, flusso e transizioni, DTO, RPC/tabelle, ruoli, invarianti, dipendenze, casi limite e test. Gli ADR registrano decisioni trasversali e alternative. Audit e piani storici conservano data e stato originari. Le schede linkano fonti e test evitando copie di contratti e cataloghi. Aggiornare la scheda nella stessa PR che cambia un’interfaccia, una guardia o un’invariante.

**Convenzioni.** TypeScript strict è già attivo. Mantenere nomi e URL di prodotto in italiano. Per nuovi moduli tecnici usare inglese coerente, componenti `PascalCase`, hook `useX`, funzioni `camelCase`, costanti di configurazione `UPPER_SNAKE_CASE`, nuovi moduli non-componenti `kebab-case`. Conservare nomi DB/URL storici. Export espliciti per subpath. Applicare la formattazione secondo la [guida 2.0](README.md#formattazione-incrementale). ESLint per divieti puntuali, controllo del grafo per cicli. Knip come analisi assistita di cleanup. Valutare dependency-cruiser rispetto al controllo già scelto prima di aggiungere una seconda dipendenza per la stessa regola. Husky/lint-staged opzionali dopo misura del tempo locale.

**Header e provenienza.** Commentare in italiano o nella lingua già adottata dal modulo la responsabilità o l’invariante non ovvia. Ricavare date e storia da Git con i limiti di rename e import iniziale. Il checkpoint raccoglie autore, agente e modello solo quando conosciuti. File generati riportano comando/fonte. Asset, lockfile, migrazioni storiche e formati privi di commenti sono esclusi dal lavoro sugli header.

## 24. Versionamento della piattaforma

Usare JSON validato da JSON Schema, leggibile direttamente da Node e Next. Prevedere `versions/unreleased/` con un frammento per modifica, `versions/releases/<semver>.json` per la release consolidata e un registro separato delle conferme di deploy Web. Ogni voce ha ID stabile, categoria, tipo, scope `frontend`, `backend` o entrambi, e una sola frase italiana. Tipi ammessi: aggiunta, modifica, miglioramento, correzione, deprecazione, rimozione. Validare ID univoci nell’intera storia, frasi duplicate nella stessa release, formato versione e ordinamento. Il consolidamento consuma i frammenti una volta. Una modifica esclusivamente Admin non genera una voce piattaforma.

`/versioni-sito-web` legge il catalogo incluso nell’artefatto Admin, dietro guardia Admin. Mostra unreleased separato, versioni per SemVer decrescente e modifiche raggruppate per categoria. Ricerca e filtri per scope/tipo operano localmente. Mostrare **ultima release Web confermata**, con revisione e data fornite dal responsabile, anche in caso di rollback a una versione precedente. In assenza di attestazione mostrare «Deploy Web da confermare». Documentare quando l’artefatto Admin ha acquisito il registro, così è chiaro quanto sia aggiornato. Per lo storico README conservare le date di *push* con tale significato. Date di rilascio non documentate rimangono sconosciute. I progetti futuri del README restano roadmap.

## 25. Valutazione degli interventi

La tabella e la corrispondente scheda formano un unico record. **P0** è prerequisito o rischio da chiudere prima della release, **P1** obiettivo principale, **P2** intervento rinviabile. **O** obbligatorio per il percorso scelto, **R** raccomandato, **C** condizionato all’evidenza o ad approvazione. Impatto netto, complessità e rischio sono giudizi da 1 a 10, motivati dal problema e dai criteri della rispettiva scheda. Numeri alti per complessità/rischio indicano maggiore costo e cautela. **M/A/S/P/Sc** significa manutenibilità, produttività agenti, sicurezza, performance e scalabilità. **DT** significa riduzione del debito tecnico.

Il costo continuativo maggiore è verificare schema, tipi, permessi e contratti quando cambiano. È giustificato dalla divergenza possibile fra due app e dal ricorso a client privilegiati. Le directory richiedono il maggiore investimento SQL perché il costo attuale cresce con il dataset. La mancata estrazione dei componenti incide soprattutto sul costo delle modifiche future. Gli interventi condizionati includono il costo di misurare e confrontare un’alternativa prima di attivarla.

## 26. Roadmap complessiva

| Tratto | Risultato atteso | Checkpoint |
|---|---|---|
| Fondamenta B01–B06 | Gate riproducibili, schema inizializzabile, autorizzazioni e direzione degli import verificabili | Un clone pulito esegue il percorso supportato |
| Pilota e servizi B07–B12 | Il primo dominio attraversa Web, Admin e SQL preservando autorizzazioni e notifiche | Letture prima delle scritture; decisione sul pilota prima di estendere il modello |
| Performance B13–B16 | Risultati pubblici equivalenti con meno righe/byte trasferiti | Golden result e piani prima/dopo, reader precedente disponibile |
| UI e consumer B17–B23 | Form e workspace migrati per responsabilità e con parità comportamentale | Entrambe le app verificate per ogni superficie condivisa |
| Versioni e chiusura B24–B29 | Catalogo versioni, legacy caratterizzato, candidate verificata e rilascio unico | Attestazione Web distinta dall’artefatto Admin e dai test agent |

L’ordine operativo segue la numerazione dei blocchi. Le dipendenze in tabella indicano i prerequisiti tecnici da verificare prima di iniziare ciascun blocco.

## 27. Tabella dei blocchi

I numeri nella colonna dipendenze sono ID Bxx. **Op** indica modalità operativa con blocco autorizzato. **P→Op** comprende una breve verifica progettuale prima delle modifiche. I profili modello sono raccomandazioni, vedi §30.

| ID | Blocco | Priorità | Impatto | Complessità | Rischio | M/A/S/P/Sc | DT | Dipendenze | Modello consigliato | Reasoning | Modalità | Stato |
|---|---|---|---:|---:|---:|---|---:|---|---|---|---|---|
| [B01](#b01) | Baseline eseguibile | P0 O | 9 | 4 | 2 | 8/10/7/5/5 | 7 | — | Sol | medio | Op | Completato |
| [B02](#b02) | Standard e mappa documentale | P1 O | 8 | 4 | 2 | 9/10/4/2/5 | 8 | 01 | Sol | medio | Op | Completato |
| [B03](#b03) | CI e isolamento | P0 O | 9 | 5 | 4 | 8/9/9/4/7 | 8 | 01 | Sol | alto | Op | Completato |
| [B04](#b04) | Bootstrap DB solo schema | P0 O | 10 | 9 | 8 | 9/9/10/4/7 | 10 | 01,03 | Astra | molto alto | P→Op | Completato |
| [B05](#b05) | Tipi, grant, RLS e drift | P0 O | 10 | 8 | 8 | 9/9/10/4/7 | 9 | 04 | Astra | alto | P→Op | Completato |
| [B06](#b06) | Confini dei package | P0 O | 9 | 6 | 5 | 10/10/8/4/7 | 9 | 02,03 | Astra | alto | P→Op | Completato |
| [B07](#b07) | Pilota interessi in lettura | P1 O | 8 | 5 | 5 | 9/9/8/5/6 | 8 | 05,06 | Sol | alto | Op | Completato |
| [B08](#b08) | Invio e moderazione interessi | P0 O | 9 | 7 | 8 | 9/9/10/5/7 | 8 | 07 | Astra | alto | P→Op | Completato |
| [B09](#b09) | Contratti HTTP e generazione | P1 O | 8 | 6 | 5 | 9/9/8/3/7 | 8 | 03,06,07 | Sol | alto | Op | Completato |
| [B10](#b10) | Sicurezza media e consistenza | P0 O | 9 | 8 | 8 | 8/7/10/5/7 | 9 | 05,06 | Astra | molto alto | P→Op | Completato |
| [B11](#b11) | Abusi, sessioni e logging | P0 O/C | 9 | 8 | 8 | 8/7/10/7/8 | 8 | 05,08 | Astra | molto alto | P→Op | Completato |
| [B12](#b12) | Pubblicazione e servizi server | P1 O | 9 | 8 | 8 | 10/9/9/6/7 | 9 | 06,08,10 | Astra | alto | P→Op | Completato |
| [B13](#b13) | Fixture e benchmark directory | P0 O | 9 | 5 | 3 | 8/9/7/9/8 | 7 | 01,05 | Sol | alto | Op | Completato |
| [B14](#b14) | Query directory annunci | P1 O | 9 | 8 | 8 | 8/7/8/10/10 | 8 | 06,13 | Astra | alto | P→Op | Completato |
| [B15](#b15) | Query e ranking directory profili | P1 O | 10 | 9 | 9 | 8/7/8/10/10 | 9 | 06,13 | Astra | molto alto | P→Op | Completato |
| [B16](#b16) | Dettagli, immagini e cache | P1 R/C | 7 | 6 | 7 | 7/6/8/9/8 | 7 | 10,14,15 | Sol | alto | P→Op | Completato |
| [B17](#b17) | Primitive UI condivise | P1 O | 8 | 5 | 5 | 9/9/4/4/6 | 9 | 06 | Sol | medio | Op | Completato |
| [B18](#b18) | Form condiviso dei profili | P1 O | 9 | 7 | 7 | 10/9/6/5/6 | 9 | 17 | Sol | alto | Op | Completato |
| [B19](#b19) | Area personale | P1 O | 8 | 7 | 7 | 9/9/7/5/6 | 9 | 07,10,18 | Sol | alto | Op | Completato |
| [B20](#b20) | Registrazione e provisioning | P1 O | 9 | 7 | 8 | 9/9/9/5/6 | 8 | 05,06,18 | Astra | alto | P→Op | Completato |
| [B21](#b21) | Wizard e dettagli annuncio | P1 O | 9 | 7 | 8 | 10/9/7/6/6 | 9 | 12,17,18 | Sol | alto | Op | Completato |
| [B22](#b22) | Consumer e workspace Admin | P1 O | 8 | 6 | 7 | 9/8/8/5/6 | 8 | 08,09,21 | Sol | alto | Op | Completato |
| [B23](#b23) | Interazioni e notifiche | P1 O | 8 | 6 | 7 | 8/8/9/6/7 | 8 | 08,09 | Sol | alto | Op | Completato |
| [B24](#b24) | Versioni e pagina dashboard | P1 O | 8 | 5 | 3 | 8/9/5/3/5 | 7 | 02,03 | Sol | medio | Op | Completato |
| [B25](#b25) | Stripe legacy | P0 O/C | 8 | 7 | 9 | 7/6/9/3/6 | 8 | 05,09 | Astra | molto alto | P→Op | Completato |
| [B26](#b26) | Accessibilità, SEO e resilienza Web | P1 O/C | 8 | 6 | 6 | 7/7/6/7/6 | 7 | 16,19,20,21 | Sol | alto | Op | Completato |
| [B27](#b27) | Cleanup e uscita dalla compatibilità | P2 R | 8 | 6 | 6 | 10/10/6/5/6 | 10 | 12,17–23,25 | Sol | medio | Op | Completato |
| [B28](blocks/B28.md) | Collaudo integrato della candidate | P0 O | 10 | 7 | 4 | 8/9/10/9/8 | 8 | Tutti i blocchi inclusi prima della candidate | Astra | alto | Op | Completato |
| [B29](blocks/B29.md) | Rilascio unico e rollback | P0 O | 10 | 8 | 9 | 8/8/10/7/8 | 7 | 28 | Astra | alto | P→Op | In revisione |

## 28. Schede implementative

Ogni scheda comprende la riga di §27 per priorità, impatto, complessità, rischio, dipendenze, modello, reasoning, modalità e stato. **Prerequisiti:** DoD dei blocchi elencati e incarico per il blocco. **Checkpoint iniziale:** SHA, working tree e sotto-obiettivo. **Checkpoint finale:** esito, evidenza, rischi e prossimo blocco ammissibile secondo §31. **Esclusioni comuni:** restyling, nuove feature non approvate, riattivazioni, modifiche a migrazioni storiche, deploy intermedi. **Manualità:** nessuna salvo dove indicata. Ogni blocco aggiorna la documentazione del dominio o del processo che modifica e aggiunge una nota piattaforma solo se pertinente. Il rischio è mitigato dai casi di caratterizzazione, dalle verifiche e dal rollback della scheda. Le condizioni da confermare in esecuzione sono indicate nella scheda e al §15.

<a id="b01"></a>

### B01 — Baseline eseguibile

**Evidenze di esecuzione:** [matrice, risultati e checkpoint](blocks/B01.md).

**Macroarea:** Fondamenta · Inventario e test. **File di partenza:** [package.json](../../package.json), [runner](../../scripts/run-tests.mjs), [fixture](../../tests), [audit](../audit/AUDIT-MASTER.md).

Costruire la matrice requisito → ingresso → verifica. Registrare SHA, modifica locale preesistente, versioni effettive e comandi ammessi. Eseguire suite e typecheck in ambiente isolato. Distinguere fallimenti preesistenti, verifiche storiche ed evidenze ripetute. Consegna della baseline e dell’elenco delle divergenze.

**Test, verifiche e accettazione.** Codex esegue suite, typecheck Web e Admin e lint su una copia pulita LF dello SHA di riferimento, in ambiente isolato con fixture locali e credenziali sintetiche dove necessarie. In revisione confronta gli esiti e la matrice con i criteri di chiusura. Per ogni flusso significativo è identificato almeno un test oppure un gap esplicito. Assegnare le divergenze ai blocchi proprietari.

**Migrazioni, operazioni e rollback.** Nessuna migrazione. Conservare il riferimento Git e la matrice iniziale anche se un controllo viene corretto successivamente.

**Scelta del modello.** Sol medio per ricognizione ripetibile, senza decisioni di schema.

<a id="b02"></a>

### B02 — Standard e mappa documentale

**Evidenze di esecuzione:** [scheda e checkpoint](blocks/B02.md).

**Macroarea:** Fondamenta · Standard e documentazione. **File di partenza:** [README](../../README.md), [AGENTS.md](../../AGENTS.md), [ESLint](../../eslint.config.mjs), [documentazione esistente](..).

Aggiornare indici, istruzioni locali e convenzioni nelle aree che le richiedono. Inserire ADR dell’architettura, modello breve di scheda feature e collegamenti ad audit/runbook. Configurare la formattazione incrementale, preservando la cronologia dei documenti precedenti.

**Test, verifiche e accettazione.** Partendo dal README, trovare pilota, privilegi, test, rollback e responsabilità di release. Verificare link, ambito del formatter e assenza di diff funzionali. Evitare la riformattazione dell’intero repository.

**Migrazioni, operazioni e rollback.** Nessuna migrazione. Ripristinare config/indice per revisione isolata. La manutenzione consiste nell’aggiornare il documento proprietario alla modifica del contratto.

**Scelta del modello.** Sol medio per convenzioni di più workspace e continuità documentale.

<a id="b03"></a>

### B03 — CI e isolamento

**Evidenze di esecuzione:** [scheda, workflow e attivazione](blocks/B03.md).

**Macroarea:** Fondamenta · CI. **File di partenza:** [script npm](../../package.json), [dashboard-browser](../../scripts/dashboard-browser), [test](../../tests), futuro workflow PR/candidate.

Riutilizzare gli script workspace e i browser runner. Configurare job con env sintetici, permessi GitHub minimi e nessun deploy. Esplicitare che `npm run typecheck` root copre solo Web. Abilitare in sequenza i controlli prodotti dai blocchi successivi.

**Test, verifiche e accettazione.** Provare che un errore Admin fallisca il relativo job. All’attivazione dei rispettivi controlli, una violazione d’import e un generato obsoleto devono fallire la PR. Verificare isolamento anche per contributi senza segreti.

**Migrazioni, operazioni e rollback.** Nessuna migrazione. Manuale: configurare branch protection e verificare minuti inclusi. Ripristinare il workflow precedente conservando i comandi locali.

**Scelta del modello.** Sol alto per isolamento dei processi e interazione fra gate.

<a id="b04"></a>

### B04 — Bootstrap DB solo schema

[Scheda di esecuzione e checkpoint](blocks/B04.md).

**Macroarea:** Database · Baseline e bootstrap. **File di partenza:** [Runbook 03B.2](../dashboard/steps/03b2-ripristino-locale.md), [guardie locali](../../scripts/dashboard-local), [migrazioni](../../supabase/migrations), `supabase/config.toml`.

Revisionare materiale locale schema-only e runbook, eliminare valori sensibili e dipendenze da utenti/ambienti reali, fissare checksum e taglio. Preparare bootstrap versionato e job PostgreSQL/Supabase isolato. Distinguere installazione dal taglio e upgrade da una base precedente.

**Test, verifiche e accettazione.** Ripetere il bootstrap in due ambienti vuoti indipendenti. Verificare ledger, catalogo, oggetti gestiti e assenza di dati reali. Se manca una base attendibile, bloccare il replay e registrare il metadato mancante.

**Migrazioni, operazioni e rollback.** Nessuna riscrittura storica. Il bootstrap opera sul solo ambiente sintetico. Manuale solo per approvare una provenienza mancante o un costo CI. Rollback ricreando il DB sintetico.

**Scelta del modello.** Astra molto alto, con una fase di revisione dedicata a provenienza, ACL e confini temporali.

<a id="b05"></a>

### B05 — Tipi, grant, RLS e drift

[Scheda di esecuzione e checkpoint](blocks/B05.md).

**Macroarea:** Database · Tipi e permessi. **File di partenza:** [Tipi condivisi](../../packages/database/src/index.ts), [README del package](../../packages/database/README.md), [fixture SQL](../../tests), catalogo B04.

Produrre catalogo, tipi, verifica firme RPC e matrice ACL. Separare generato/override e verificare le autorizzazioni sotto i ruoli reali locali. Confrontare viste, check/enum, FK, indici, trigger e default privileges. Conservare i contratti usati dalle app vecchie.

**Test, verifiche e accettazione.** Generazione deterministica con secondo diff nullo. Prove positive e negative per lettura pubblica, proprietario, altro utente e Admin. Alterare un tipo o privilegio nella sola fixture deve essere rilevato dal controllo.

**Migrazioni, operazioni e rollback.** Nessuna migrazione per la generazione. Correzioni SQL solo come cambi separati e additivi. Ripristinare il contratto precedente e isolare eventuali mismatch reali prima del rilascio.

**Scelta del modello.** Astra alto, con una fase di revisione dedicata a grant, RLS, proprietari e tipi applicativi.

<a id="b06"></a>

### B06 — Confini dei package

[Scheda di esecuzione e checkpoint](blocks/B06.md).

**Macroarea:** Architettura · Package e import. **File di partenza:** [Export correnti](../../packages/announcements/package.json), [ricerca squadre condivisa](../../packages/announcements/src/features/profilo/server/public-team-profiles.ts), `apps/web/next.config.ts`, `apps/admin/next.config.ts`.

Iniziare con un catalogo puro e un servizio server effettivamente consumato da entrambe le app. Definire export, marker, `transpilePackages`, regole import e facciate. Misurare i riferimenti vecchi. Evitare package senza consumer.

**Test, verifiche e accettazione.** Entrambe le app compilano. Il nuovo dominio non importa React/Next/Supabase, la UI non può importare un servizio privilegiato e il grafo non introduce cicli vietati. Verificare anche la risoluzione nei test Node.

**Migrazioni, operazioni e rollback.** Nessuna migrazione. Rollback per subpath verso il precedente ingresso. Aggiornare ADR e mappa delle dipendenze.

**Scelta del modello.** Astra alto per la prima separazione trasversale e il rischio di contaminare il bundle client.

<a id="b07"></a>

### B07 — Pilota interessi in lettura

[Scheda di esecuzione e checkpoint](blocks/B07.md).

**Macroarea:** Backend · Pilota in lettura. **File di partenza:** [Storico Web](../../apps/web/src/features/interessi/server/history.ts), [query Web](../../apps/web/src/features/interessi/server/queries.ts), [moderazione Admin](../../apps/admin/src/features/interests), [test SQL](../../tests/interessi-database.test.mjs).

Estrarre storico e queue di moderazione. Validare ogni elemento JSON, preservare cursori, etichette pubbliche e compatibilità storica. Portare i DTO negli ingressi tipizzati con il minimo privilegio necessario.

**Test, verifiche e accettazione.** Snapshot DTO identici sui casi validi, gestione esplicita di JSON incompleto, pagine successive senza salti, nessun recapito visibile a terzi. Confermare che sessione e guardia restino negli adattatori corretti. Scritture escluse dal passo.

**Migrazioni, operazioni e rollback.** Nessuna migrazione prevista. Ripristinare il reader tramite facciata. Consegna della scheda pilota con matrice ruolo → proiezione.

**Scelta del modello.** Sol alto per contratti dati privati, cursori e compatibilità.

<a id="b08"></a>

### B08 — Invio e moderazione interessi

[Scheda di esecuzione e checkpoint](blocks/B08.md).

**Macroarea:** Backend · Pilota in scrittura. **File di partenza:** [Invio Web](../../apps/web/src/features/interessi/server/actions.ts), [decisione Admin](../../apps/admin/src/features/interests/actions.ts), [migrazione di moderazione](../../supabase/migrations/20261130233759_interest_moderation.sql).

Estrarre invio e decisione ricevendo identità e capacità verificate. Conservare RPC, lock, audit e trigger. Tenere `revalidatePath` nell’adattatore. Verificare gli esiti anche sulle richieste già consegnate prima della moderazione.

**Test, verifiche e accettazione.** Provare quota giornaliera italiana, finestra di 60 giorni, 300 caratteri, rifiuto motivato, retry, decisioni concorrenti, una notifica e rollback se la notifica fallisce. Confrontare anche le viste mittente/destinatario/Admin.

**Migrazioni, operazioni e rollback.** Nessuna migrazione prevista per l’estrazione. Ripristinare gli adattatori precedenti mantenendo il DB compatibile. Nella revisione verificare privilegi e transazioni.

**Scelta del modello.** Astra alto per scritture transazionali con effetti incrociati e dati personali.

<a id="b09"></a>

### B09 — Contratti HTTP e generazione

[Scheda di esecuzione e checkpoint](blocks/B09.md).

**Macroarea:** Contratti · HTTP Web e Admin. **File di partenza:** [Route Web](../../apps/web/src/app/api), [route Admin](../../apps/admin/src/app/api), ricerca squadre nelle due app, futuri `contracts/http` e generati.

Inventariare tutti i 30 file handler per metodo e consumer. Implementare la prima catena su ricerca squadre Web e Admin, poi notifiche, media, checkout e sezioni Admin. Se la sessione si interrompe, registrare le operazioni già coperte.

**Test, verifiche e accettazione.** Ogni metodo implementato ha operation, input e fixture pertinenti. Riferimenti risolti, tipi riproducibili, test di status/header/body e controllo breaking. Il webhook conserva il corpo originale fino alla verifica della firma. Le action interne restano servizi.

**Migrazioni, operazioni e rollback.** Nessuna migrazione. Conservare URL e vecchio trasporto durante la migrazione dei consumer. Rollback per operazione. Pubblicazione della documentazione solo interna.

**Scelta del modello.** Sol alto per eterogeneità di JSON, binari, CSV e meccanismi di autenticazione.

<a id="b10"></a>

### B10 — Sicurezza media e consistenza

[Scheda di esecuzione e checkpoint](blocks/B10.md).

**Macroarea:** Sicurezza · Media e consistenza. **File di partenza:** [Reader annuncio](../../apps/web/src/app/api/metadata/annuncio-immagine/route.ts), [action profilo](../../apps/web/src/features/profilo/server/actions.ts), `packages/announcements/src/features/profilo/server`, flussi sponsor Web/Admin.

Coprire prima autorizzazione e chiavi oggetto dei reader. Poi aggiungere RPC compatibile per i riferimenti della foto principale e compensazione Storage verificabile. Caratterizzare sponsor, annuncio e foto separatamente.

**Test, verifiche e accettazione.** Due salvataggi concorrenti lasciano riferimenti coerenti. Un fallimento conserva l’oggetto ancora referenziato. Letture sospese/owner/Admin e asset legacy rispettano la matrice. Verificare limite pixel, byte, MIME e idempotenza del cleanup.

**Migrazioni, operazioni e rollback.** Migrazione additiva per l’atomicità. Operazioni su bucket, storico o rimozione metadati approvate a parte. Rollback con reader precedente compatibile, preservando oggetti e riferimenti già committati.

**Scelta del modello.** Astra molto alto, con una fase di revisione dedicata ad accessi privilegiati e atomicità fra DB e Storage.

<a id="b11"></a>

### B11 — Abusi, sessioni e logging

[Scheda di esecuzione e checkpoint](blocks/B11.md).

**Macroarea:** Sicurezza · Abusi, sessioni e diagnostica. **File di partenza:** [Auth Web](../../apps/web/src/features/auth), [segnalazioni](../../apps/web/src/features/segnalazioni), [registrazione](../../apps/web/src/features/registrati), [quota OTP](../../supabase/migrations/20260825204042_publish_email_otp_rate_limit.sql), guardie Admin.

Mappare Auth, OTP, inviti, segnalazioni, interessi e pubblicazione. Implementare log redatti e contatori atomici per operazioni approvate, con scadenza e indici motivati. Mantenere separati limiti applicativi e limiti del provider.

**Test, verifiche e accettazione.** Retry e chiamate concorrenti mantengono le quote. Un client non può dichiarare arbitrariamente la propria identità di rete. Errori e log non contengono dati privati. Verificare scadenza, indisponibilità e differenze di UX previste.

**Migrazioni, operazioni e rollback.** Migrazione additiva per eventuali nuovi contatori. Manuale: approvare soglie e risposte osservabili. Disattivare la nuova regola in rollback mantenendo attive le quote storiche.

**Scelta del modello.** Astra molto alto, con una fase di revisione dedicata ad abuso distribuito, sessioni e privacy.

<a id="b12"></a>

### B12 — Pubblicazione e servizi server

[Scheda di esecuzione e checkpoint](blocks/B12.md).

**Macroarea:** Backend · Pubblicazione. **File di partenza:** [Action pubblicazione](../../apps/web/src/features/pubblica-annuncio/server/actions.ts), [validazione condivisa](../../packages/announcements/src/features/pubblica-annuncio/server/validation.ts), [writer Admin](../../apps/admin/src/features/annunci/create).

Separare dai wrapper Next quota OTP, validazione, orchestrazione upload, submit e ricevuta. Conservare regole SQL, bozza, `submissionId` e compensazioni. Riconciliare la validazione Staff sullo schema ricostruito.

**Test, verifiche e accettazione.** Ospite OTP, registrato, categoria sospesa, errore upload, doppio submit e recupero ricevuta producono esiti compatibili. Il writer Admin continua a funzionare. Una differenza di business diventa intervento esplicito.

**Migrazioni, operazioni e rollback.** Nessuna migrazione per il solo spostamento. Eventuale ripristino di un’invariante SQL con nuova migrazione dedicata dopo conferma. Rollback per ingresso pubblico/Admin.

**Scelta del modello.** Astra alto per più writer, oggetti esterni e compatibilità dei dati.

<a id="b13"></a>

### B13 — Fixture e benchmark directory

[Scheda di esecuzione e checkpoint](blocks/B13.md).

**Macroarea:** Performance · Baseline directory. **File di partenza:** [Annunci](../../apps/web/src/features/annunci/server/queries.ts), [profili](../../apps/web/src/features/profili/server/queries.ts), [ranking](../../apps/web/src/features/profili/profile-directory-ranking.ts), [test directory](../../tests/public-directory-fixes.test.mjs).

Costruire dataset sintetici a più cardinalità con sottoprofili per account, parità, regioni multiple, oggetti invisibili e pagine fuori intervallo. Misurare query, righe e byte DB→app, tempo DB, latenza p50/p95 locale e memoria.

**Test, verifiche e accettazione.** Esecuzioni ripetibili con macchina/configurazione dichiarate, seed e clock fissi, golden result per ID, ordine, totali e faccette. Registrare la variabilità prima di fissare soglie prestazionali. Nessuna modifica dell’algoritmo.

**Migrazioni, operazioni e rollback.** Nessuna migrazione. Versionare fixture e procedura. Se cambiano le fixture mantenere identificabile il campione usato per il confronto.

**Scelta del modello.** Sol alto per disegno delle fixture e ripetibilità statistica.

<a id="b14"></a>

### B14 — Query directory annunci

[Scheda di esecuzione e checkpoint](blocks/B14.md).

**Macroarea:** Performance · Directory annunci. **File di partenza:** [loadPublicAnnouncementDirectory](../../apps/web/src/features/annunci/server/queries.ts), modello filtri, fixture B13, [migrazioni](../../supabase/migrations).

Spostare i filtri costosi e i conteggi regionali in una lettura SQL con proiezione card. Mantenere ordine per priorità, data e UUID, ricerca normalizzata, filtri combinati, percorso semplice e clamp della pagina.

**Test, verifiche e accettazione.** Parità golden sui due vecchi percorsi. Righe restituite all’app limitate alla pagina e ai conteggi necessari. Registrare benchmark ed `EXPLAIN (ANALYZE, BUFFERS)` locali. Proporre indici solo se i piani ne dimostrano l’utilità.

**Migrazioni, operazioni e rollback.** Migrazione additiva per la nuova lettura. Rollback selezionando il reader precedente. Conservare gli URL paginati esistenti.

**Scelta del modello.** Astra alto per equivalenza fra semantica dei filtri JS e SQL.

<a id="b15"></a>

### B15 — Query e ranking directory profili

[Scheda di esecuzione e checkpoint](blocks/B15.md).

**Macroarea:** Performance · Directory profili. **File di partenza:** [getProfileDirectory](../../apps/web/src/features/profili/server/queries.ts), [ordine corrente](../../apps/web/src/features/profili/profile-directory-ranking.ts), completezza profilo, fixture B13.

Calcolare candidati per sottoprofilo, mantenere anonimato e disponibilità, derivare completezza/attività e portare l’ordinamento con seed in SQL. Verificare confronto finale e caratteri Unicode accettati nel seed.

**Test, verifiche e accettazione.** Stessa sequenza a seed fisso, stessi conteggi prima del filtro regione, stessi risultati vuoti e pagine limite. Arricchire le sole card necessarie e misurare il costo DB e di rete. Keyset rinviato dove la UX espone pagine numerate.

**Migrazioni, operazioni e rollback.** Migrazione additiva e doppio reader locale. In rollback selezionare la lettura precedente. La nuova RPC espone solo campi pubblici necessari.

**Scelta del modello.** Astra molto alto, con una fase di revisione dedicata a ranking, aggregati fra entità e privacy.

<a id="b16"></a>

### B16 — Dettagli, immagini e cache

[Scheda di esecuzione e checkpoint](blocks/B16.md).

**Macroarea:** Performance · Dettagli e cache. **File di partenza:** [Query annunci](../../apps/web/src/features/annunci/server/queries.ts), [query dettaglio profilo](../../apps/web/src/features/dettagli-profilo/server/profile-detail-query.ts), `apps/web/public/banner-pubblicita`, invalidazioni Web/Admin.

Profilare dettagli, arricchimenti card, immagini e bundle. Applicare batching o deduplicazione ai round trip misurati. Ottimizzare il placeholder a parità di resa. Verificare che gli arricchimenti usati dai mapper non siano scartati per errore.

**Test, verifiche e accettazione.** Costo prima/dopo sul caso modificato, distinzione fra dettaglio non elencato e discovery, stesso contenuto e accesso. Cache cross-request solo con prova di invalidazione dopo moderazione Admin e revoca. Altrimenti usare lettura diretta e deduplicazione per richiesta.

**Migrazioni, operazioni e rollback.** Nessuna migrazione prevista. In rollback disabilitare la cache introdotta o ripristinare il reader/asset. Il servizio privato resta `no-store`.

**Scelta del modello.** Sol alto per misure prestazionali e rischio di contenuti obsoleti dopo revoca.

<a id="b17"></a>

### B17 — Primitive UI condivise

[Scheda di esecuzione e checkpoint](blocks/B17.md).

**Macroarea:** UI · Primitive condivise. **File di partenza:** [UI Admin](../../apps/admin/src/components/ui), [UI Web](../../apps/web/src/components/ui), [UI di pubblicazione](../../packages/announcements/src/ui/publication/components/ui), configurazioni shadcn e fogli tema.

Consolidare prima skeleton, toggle, utility e varianti equivalenti. Entrambe le app usano shadcn `base-nova`, Base UI e Tailwind con fogli tema distinti. Verificare scansione classi per il nuovo package. Promuovere dialog, field, empty state o pagination solo su due consumer equivalenti.

**Test, verifiche e accettazione.** Confronto di rendering e comportamento nelle due app per DOM accessibile, focus, tema, breakpoints e varianti. Verificare la build interessata dal cambio di packaging. Rinviare primitive con semantica diversa.

**Migrazioni, operazioni e rollback.** Nessuna migrazione. Rollback per componente tramite re-export. Documentare le primitive e i form come subpath distinti.

**Scelta del modello.** Sol medio per consolidamento circoscritto con verifica visiva.

<a id="b18"></a>

### B18 — Form condiviso dei profili

[Scheda di esecuzione e checkpoint](blocks/B18.md).

**Macroarea:** UI · Form profili. **File di partenza:** [Form condiviso](../../packages/announcements/src/ui/publication/features/profilo/ProfileDetailsForm.tsx), [wrapper Web](../../apps/web/src/features/profilo/ProfileDetailsForm.tsx), consumer di registrazione, pubblicazione e creazione Admin.

Estrarre sezioni per tipologia, trasformazioni pure e campi condivisi. Il coordinatore mantiene ordine dei campi, obbligatorietà e contratto pubblico del form. Una tipologia per checkpoint.

**Test, verifiche e accettazione.** Stessa serializzazione e stessi errori per ogni tipologia, compresi dati vecchi e categorie che Admin può gestire. Verifiche di rendering nei due consumer e da tastiera. Confrontare i payload prima/dopo su fixture.

**Migrazioni, operazioni e rollback.** Nessuna migrazione. Rollback per tipologia senza cambiare la firma del coordinatore. Annotare nella scheda i consumer che devono essere collaudati insieme.

**Scelta del modello.** Sol alto per l’ampiezza dei form e la compatibilità multi-app.

<a id="b19"></a>

### B19 — Area personale

[Scheda di esecuzione e checkpoint](blocks/B19.md).

**Macroarea:** UI · Area personale. **File di partenza:** [IlTuoProfilo](../../apps/web/src/features/profilo/IlTuoProfilo.tsx), [hook di navigazione](../../apps/web/src/features/profilo/useProfileDashboardSection.ts), storico interessi, preferenze e action owner.

Separare navigazione e sezioni, editor, storico, preferenze, FAQ e coordinamento mutazioni. Riutilizzare l’hook esistente. Localizzare lo stato per sezione mantenendo quello necessario alla navigazione.

**Test, verifiche e accettazione.** Refresh, Indietro/Avanti e `?sezione=info` mantengono destinazione e stato. Proprietario e altro account continuano a ricevere esiti distinti. Inviate/ricevute e notifiche conservano i collegamenti.

**Migrazioni, operazioni e rollback.** Nessuna migrazione. Rollback per sezione attraverso l’ingresso esistente. Documentare la mappa URL/sezione.

**Scelta del modello.** Sol alto per interazione fra routing, sessione e stato client.

<a id="b20"></a>

### B20 — Registrazione e provisioning

[Scheda di esecuzione e checkpoint](blocks/B20.md).

**Macroarea:** UI/Auth · Registrazione e provisioning. **File di partenza:** [Registrati](../../apps/web/src/features/registrati/Registrati.tsx), [provisioning condiviso](../../packages/announcements/src/features/registrati/server/registration.ts), [fixture promemoria](../../tests/registration-profile-reminders-database.test.mjs).

Separare transizioni del wizard, form, provisioning e trasporto Supabase. Conservare intenti pending, doppie identità, inviti, età, consensi, promemoria e recupero email.

**Test, verifiche e accettazione.** Registrazione singola e multipla, intenti avviati con il flusso precedente, conferma e retry producono gli stessi risultati persistiti. Cambi alle risposte pre-verifica dipendono dall’approvazione B11.

**Migrazioni, operazioni e rollback.** Nessuna migrazione prevista per l’estrazione. Rollback tramite vecchio ingresso compatibile con gli intenti ancora attivi. Descrivere i passaggi tra account ospite, confermato e registrato.

**Scelta del modello.** Astra alto per continuità del provisioning e delle identità già avviate.

<a id="b21"></a>

### B21 — Wizard e dettagli annuncio

[Scheda di esecuzione e checkpoint](blocks/B21.md).

**Macroarea:** UI · Wizard annunci. **File di partenza:** [PubblicaAnnuncio](../../apps/web/src/features/pubblica-annuncio/PubblicaAnnuncio.tsx), [AnnouncementDetailsForm](../../packages/announcements/src/ui/publication/features/pubblica-annuncio/components/AnnouncementDetailsForm.tsx), [creazione Admin](../../apps/admin/src/features/annunci/create).

Isolare draft per step, transizioni, anteprima, gestione file e presentazione. Preservare validazione finale server e payload per ogni tipologia. Estrarre funzioni pure prima di modificare la composizione.

**Test, verifiche e accettazione.** Avanti/indietro e cambio tipo conservano i draft previsti, errore su step corretto, doppio clic crea una ricevuta, vecchie bozze Admin leggibili. Verificare Web e creazione Admin a ogni modifica condivisa.

**Migrazioni, operazioni e rollback.** Nessuna migrazione. Rollback per step preservando la forma persistita della bozza. Aggiornare le mappe dei due wizard.

**Scelta del modello.** Sol alto per stato, riuso cross-app e transizioni sensibili a regressione.

<a id="b22"></a>

### B22 — Consumer e workspace Admin

[Scheda di esecuzione e checkpoint](blocks/B22.md).

**Macroarea:** Dashboard · Consumer e workspace. **File di partenza:** [DistributionWorkspace](../../apps/admin/src/features/distribution/components/DistributionWorkspace.tsx), [feature Admin](../../apps/admin/src/features), [browser runner](../../scripts/dashboard-browser/run.mjs).

Migrare i consumer dei package e HTTP ai subpath stabili. Separare sincronizzazione URL/fetch, selezione e dialog dove riduce l’accoppiamento. Collaudare annunci, utenti/profili, distribuzione, segnalazioni, inviti, home, export e registro con i runner pertinenti.

**Test, verifiche e accettazione.** Guardie e audit su ogni operazione, fetch obsoleti annullati, osservabilità degli esiti e parità dei flussi moderatore. Usare il checkpoint di singolo workspace per sessioni brevi. Cestino e retention restano operazioni manuali preesistenti.

**Migrazioni, operazioni e rollback.** Nessuna migrazione prevista. Ripristinare il consumer per workspace. Le modifiche esclusivamente Admin non richiedono note piattaforma.

**Scelta del modello.** Sol alto per gestione sessione e interazioni amministrative.

<a id="b23"></a>

### B23 — Interazioni e notifiche

[Scheda di esecuzione e checkpoint](blocks/B23.md).

**Macroarea:** Backend · Interazioni e notifiche. **File di partenza:** [Interazioni](../../apps/web/src/features/interazioni), [notifiche](../../apps/web/src/features/notifiche), [route notifiche](../../apps/web/src/app/api/notifiche/route.ts), trigger e fixture pertinenti.

Applicare servizi server e DTO verificati a follow, salvataggi, attività e notifiche. Conservare cursori, filtri, conteggio non letti e comportamento degli avvisi browser.

**Test, verifiche e accettazione.** Verificare due utenti con dati distinti, transizioni ripetute idempotenti dove previste, paginazione coerente e risposte private. Conservare i trigger esistenti e la consegna concordata nel pilota.

**Migrazioni, operazioni e rollback.** Nessuna migrazione prevista. Rollback per consumer. Documentare gli effetti sulle notifiche che dipendono da altri domini.

**Scelta del modello.** Sol alto per visibilità, interazioni ripetute e consumer asincroni.

<a id="b24"></a>

### B24 — Versioni e pagina dashboard

[Scheda di esecuzione e checkpoint](blocks/B24.md).

**Macroarea:** Versioni · Piattaforma e dashboard. **File di partenza:** [Changelog README](../../README.md), [sezioni dashboard](../../apps/admin/src/features/dashboard/sections.ts), futuro `versions/` e pagina dedicata `/versioni-sito-web`.

Creare catalogo, schema, validatore, generatore release notes e pagina Admin. Migrare `0.8.0` e `1.0.0` solo con affermazioni supportate. Separare note dashboard-only e roadmap. Conservare date push come tali.

**Test, verifiche e accettazione.** Test su SemVer, elementi duplicati, storico senza data release, unreleased, ricerca/filtri, deploy sconosciuto e rollback attestato. Verificare il catalogo nel packaging Admin e l’accesso negato a un non Admin.

**Migrazioni, operazioni e rollback.** Nessuna tabella DB necessaria. Manuale: attestazione del deploy Web. Rollback della pagina separabile dal registro storico. Le future release aggiornano i frammenti nel blocco proprietario.

**Scelta del modello.** Sol medio per dati strutturati e integrazione di sola lettura.

<a id="b25"></a>

### B25 — Stripe legacy

[Scheda di esecuzione e matrice degli esiti](blocks/B25.md).

**Macroarea:** Integrazioni · Pagamenti legacy. **File di partenza:** [Webhook](../../apps/web/src/app/api/stripe/webhook/route.ts), [servizio checkout](../../apps/web/src/features/pubblica-annuncio/server/stripe-checkout.ts), route creazione/completamento, [fixture legacy](../../tests/admin-m06-legacy-payment.test.mjs).

Caratterizzare firma, ownership, sospensione nuove priorità e riconciliazione con eventi Stripe sintetici. Verificare eventi anticipati, duplicati e rimborsi parziali separatamente. Conservare l’ordine dei passaggi nel webhook.

**Test, verifiche e accettazione.** Matrice degli esiti legacy e dei casi scoperti. Verificare risultato DB e risposta al provider per ciascun ordine di eventi, esclusivamente con fixture locali. Correzioni con esito finanziario soggette ad approvazione separata.

**Migrazioni, operazioni e rollback.** Eventuale ledger idempotente solo con specifica approvata e migrazione additiva. Rollback applicativo conservando ricevute ed eventi già registrati. Nessun addebito, refund o chiamata Stripe reale.

**Scelta del modello.** Astra molto alto, con una fase di revisione dedicata a idempotenza e conseguenze finanziarie.

<a id="b26"></a>

### B26 — Accessibilità, SEO e resilienza Web

[Scheda di esecuzione e verifiche](blocks/B26.md).

**Macroarea:** Qualità Web · Accessibilità, SEO e resilienza. **File di partenza:** [Layout Web](../../apps/web/src/app/layout.tsx), [sitemap](../../apps/web/src/app/sitemap.ts), [dati sitemap](../../apps/web/src/server/sitemap-data.ts), [test metadata](../../tests/metadata.test.mjs), directory e form.

Verificare focus e associazione degli errori, riduzione movimento, salto contenuto, contrasto calcolato e viewport 390/1440. Per SEO confrontare HTML, canonical, robots, JSON-LD, sitemap XML e URL attuali. Provare pagina vuota, dati parziali ed errore del servizio.

**Test, verifiche e accettazione.** Regressioni bloccate da fixture ed E2E, correzioni osservabili isolate e documentate, output Admin sempre noindex. Nessuna nuova politica crawler senza evidenza. Annotare ciò che resta da verificare manualmente con tecnologie assistive.

**Migrazioni, operazioni e rollback.** Nessuna migrazione. Rollback per segmento/metadata. Far approvare le variazioni osservabili prima di attivarle.

**Scelta del modello.** Sol alto per equilibrio fra compatibilità pubblica, accessibilità e fallback.

<a id="b27"></a>

### B27 — Cleanup e uscita dalla compatibilità

[Scheda di esecuzione e inventario](blocks/B27.md).

**Macroarea:** Manutenzione · Cleanup e compatibilità. **File di partenza:** [Audit cleanup](../audit/12-pulizia-tooling.md), `apps/web/src/components/redirects/ComingSoon.tsx`, vecchie famiglie pubblicazione, manifest workspace, facciate e subpath.

Inventario classificato con proprietario e consumer. Conservare articoli, legale, runbook, migrazioni, categorie sospese, pagamenti e fixture legacy. Aggiornare riferimenti obsoleti, consolidare doppioni, spostare documentazione corrente, archiviare piani superati con collegamenti. Approfondire le entry senza consumer diretti.

**Test, verifiche e accettazione.** Ogni eliminazione dopo verifica ha prova su import, route convention, subpath, test, script, asset e usi esterni noti. Rimuovere la facciata `announcements` solo a zero consumer. Un range npm diverso non basta a classificare la dipendenza obsoleta/duplicata.

**Migrazioni, operazioni e rollback.** Nessuna migrazione. Rollback ripristinando export o asset dalla revisione isolata. Lasciare un adattatore documentato se resta un consumer; il rinvio ha costo di manutenzione esplicito.

**Scelta del modello.** Sol medio per verifiche meccaniche e tracciabilità delle rimozioni.

<a id="b28"></a>

### B28 — Collaudo integrato della candidate

**Macroarea:** Rilascio · Candidate integrata. **File di partenza:** Entrambe le app, package, contratti, catalogo versioni, [suite](../../tests), [runner locali](../../scripts) e runbook di rilascio.

Su SHA fissato eseguire suite completa, lint, typecheck Web/Admin, build isolate, verifica bundle client, bootstrap/upgrade, contract test, browser, accessibilità e benchmark di parità. Verificare compatibilità vecchia app → schema espanso e nuova app → schema previsto.

**Test, verifiche e accettazione.** Matrice verde con log revisionati, nessuna verifica essenziale mancante, scostamenti motivati, runbook e rollback provati localmente. Un blocco rinviato ha decisione, rischio e responsabile registrati. Questa prova mantiene distinto il restore completo operativo.

**Migrazioni, operazioni e rollback.** Nessuna migrazione nuova. Eseguire quelle della candidate solo su ambienti isolati. In caso di errore, riaprire il blocco proprietario e congelare una nuova candidate dopo il fix.

**Scelta del modello.** Astra alto per revisione trasversale e valutazione delle evidenze.

<a id="b29"></a>

### B29 — Rilascio unico e rollback

**Macroarea:** Rilascio · Go-live e rollback. **File di partenza:** Artefatti Web/Admin della candidate, manifest migrazioni, catalogo `versions/`, attestazioni, runbook approvato e [runbook storico](../dashboard/steps/16-verifica-rilascio/runbook-rilascio-recupero.md).

Il responsabile approva SHA, backup disponibile, finestra, ordine SQL/Web/Admin e punto di ritorno. Applicare espansioni compatibili, pubblicare le due app dalla stessa candidate, attivare solo cambi approvati. Conservare temporaneamente vecchie RPC e reader.

**Test, verifiche e accettazione.** Revisione e versione riconciliate, esito umano separato dai test agent, rischi residui assegnati. Registrare attestazione manuale del deploy Web ed esito Admin. Il rilascio richiede autorizzazione operativa distinta.

**Migrazioni, operazioni e rollback.** Solo migrazioni approvate dei blocchi compresi. In caso di errore disattivare la nuova lettura o ripristinare gli artefatti compatibili. Per dati scritti nel frattempo preferire correzione in avanti verificata. Operazioni distruttive e restore restano decisioni manuali separate.

**Scelta del modello.** Astra alto per ordine delle operazioni, compatibilità transitoria e rischio sui dati.

## 29. Dipendenze e ordine di esecuzione

La tabella §27 contiene il grafo completo dei prerequisiti diretti. Codex esegue e chiude un blocco alla volta, in ordine numerico. B14 e B15 condividono fixture e definizioni di visibilità, quindi possono riusare i risultati del primo nel secondo e mantenere distinte le migrazioni. B28 richiede tutti i blocchi inclusi nella candidate oppure una decisione esplicita di rinvio con rischio residuo.

```mermaid
flowchart LR
  B01 --> B02
  B01 --> B03
  B03 --> B04 --> B05
  B02 --> B06
  B03 --> B06
  B05 --> B07
  B06 --> B07 --> B08
  B05 --> B13
  B13 --> B14
  B13 --> B15
  B06 --> B17
  B02 --> B24
  B03 --> B24
  RC[Blocchi inclusi e verificati] --> B28 --> B29
```

Il diagramma mostra i percorsi principali. **SQL** previsto per B10, B14 e B15. SQL condizionale e additivo per B11, B12 e B25. B04/B05 operano sul bootstrap e sulla validazione locale, B28 prova le migrazioni incluse, B29 ne coordina l’applicazione autorizzata. **Infrastruttura** per B03/B04 e B29. **Approvazione preventiva specifica** per nuove soglie e variazioni osservabili, costi, interventi su oggetti storici/bucket, variazioni con esito finanziario e go-live. **Rinvio possibile** per cache persistente, indici non motivati, parti opzionali di B16 e rimozione dell’ultima facciata in B27. Il rinvio di qualsiasi altro obiettivo della candidate richiede decisione registrata.

## 30. Modelli AI e reasoning

`Sol` e `Astra` indicano rispettivamente GPT-6.2 Sol (coding generalista) e GPT-6.2 Astra (ragionamento avanzato), tra le opzioni esposte nella sessione di pianificazione. Verificare disponibilità e livelli di effort nell’ambiente effettivo all’avvio. Se il modello non è disponibile usare la classe equivalente e registrare la scelta reale. «Molto alto» indica il livello superiore ad alto adatto alla revisione delicata, entro le opzioni disponibili.

Per attività meccaniche di B02, B09, B24 e B27 è sufficiente un modello coding rapido con reasoning basso o medio dopo aver fissato le regole. Per B04, B05, B08, B10, B11, B15 e B25, Codex rilegge diff ed evidenze dopo l’implementazione e verifica privilegi, semantica, concorrenza e rischio per i dati secondo i criteri del blocco. Il generalista può preparare fixture ed eseguire verifiche anche quando la progettazione richiede Astra. Il checkpoint distingue sempre configurazione raccomandata e configurazione realmente utilizzata.

## 31. Checkpoint e stati

Percorso ordinario: **Da pianificare → Pianificato → Pronto → In corso → In revisione → Completato**. **Bloccato** registra condizione e responsabile. **Rinviato** registra motivazione, conseguenze e condizione di ripresa. Prerequisiti soddisfatti rendono il blocco ammissibile. Per iniziarlo serve l’incarico dell’utente.

La riga proprietaria di §27 contiene lo stato corrente. All’avvio di ciascun blocco, creare o aggiornare `docs/v2.0/blocks/Bxx.md` con il checkpoint iniziale. Registrare nella stessa scheda verifiche, revisione e checkpoint finale. Conservare nel master lo stato e il collegamento alla scheda.

| Campo del checkpoint di Bxx | Contenuto da compilare nella sessione esecutiva |
|---|---|
| Inizio | Data, commit, branch, diff preesistente, prerequisiti e ambito assegnato |
| Esecutore | Autore/agente, modello e reasoning effettivamente utilizzati se noti, modalità; profilo consigliato già in §27 |
| Lavoro | File modificati, decisioni prese, deviazioni e motivo |
| Verifiche | Comandi, fixture/ambiente, esiti, evidenze, verifiche mancanti |
| Database e operazioni | Migrazioni create, applicate e da applicare manualmente; ambiente, responsabile, operazioni residue |
| Ripresa | Ultimo sotto-obiettivo verificato, problemi, rischio residuo, successiva azione circoscritta |
| Fine | Data, commit finale se disponibile, DoD, note/documentazione, prossimo blocco ammissibile |

## 32. Definition of Done

- [ ] Obiettivo e criteri specifici di blocco soddisfatti sullo SHA registrato.
- [ ] Test e verifiche indispensabili eseguiti con esito e ambiente dichiarati.
- [ ] Parità funzionale dimostrata sui casi vincolanti, incluse identità, autorizzazioni e dati storici.
- [ ] Import, contratti, tipi e generati coerenti. Nessuna nuova dipendenza impropria.
- [ ] Nessuna regressione nota lasciata senza decisione esplicita.
- [ ] Migrazioni, compatibilità, rollback e operazioni manuali documentati quando pertinenti.
- [ ] Documentazione proprietaria e release note aggiornate secondo lo scope.
- [ ] Rischi residui assegnati e checkpoint finale registrato.

Una verifica indispensabile pendente mantiene il blocco in revisione o bloccato. La conferma manuale di un rilascio è un’evidenza separata dal risultato dei test.

## 33. Rilascio e rollback

Un solo rilascio utente della 2.0. Preparare l’integrazione su un ramo che non effettui deploy di produzione intermedi. B28 fissa una candidate e prova localmente vecchi e nuovi consumer sullo schema espanso, inclusi dati e ricevute storici. B29 consegna al responsabile SHA dei due artefatti, ordine delle migrazioni, dipendenze da bucket o env, checkpoint installato, istruzioni di verifica e punto di ritorno.

Prima del cutover attestare disponibilità del backup e compatibilità di entrambe le versioni applicative. Espandere prima i contratti che lo consentono, mantenere reader/RPC precedenti e identificare le migrazioni che attivano immediatamente un comportamento. Il responsabile approva la sequenza specifica della candidate. In caso di problema disattivare la nuova lettura, ripristinare gli artefatti compatibili e verificare i dati scritti nel frattempo. Preferire forward fix per dati già utilizzati. Aggiornare anche il registro delle conferme Web in caso di rollback. Il collaudo degli agenti resta locale. Deploy e operazioni su risorse reali richiedono l’autorizzazione del relativo blocco.

## 34. Metriche di successo

| Area | Baseline e confronto | Criterio |
|---|---|---|
| Directory e dettagli | p50/p95 locali, query, righe e byte DB→app, memoria, durata DB e piani a cardinalità crescente | Zero differenze nei golden result funzionali. Stabilire target di latenza e variabilità dopo B13 |
| UI | JS per route, caricamento immagini, focus, overflow e differenze visuali a viewport fissi | Parità sui flussi vincolanti; variazioni visibili soltanto se approvate. Misurare il bundle prima e dopo |
| Architettura | Consumer della facciata, dipendenze vietate, cicli, DTO validati e operazioni HTTP coperte | Zero nuovi cicli vietati, eccezioni decrescenti, tutti i metodi esposti documentati e provati |
| Database e tipi | Bootstrap, upgrade supportato, diff di generazione, grant/RLS e casi negativi | Zero diff inattesi dei generati e zero accessi concessi nei casi negativi previsti |
| Continuità | Checkpoint, schede e manualità per blocco, SHA della candidate | Ripresa possibile senza ricostruire decisioni, esiti o autorizzazioni precedenti |

## 35. Rischi e limitazioni

| Rischio o limite | Mitigazione e responsabile |
|---|---|
| Baseline storica incompleta, divergenza fra locale e hosted | B04/B05 fissano punto di taglio e provenienza. Eventuale confronto metadati con autorizzazione distinta |
| Allargamento involontario del privilegio nel backend condiviso | Capacità esplicite, DTO minimi, matrice ruoli e revisione dei diff e delle prove di accesso nei blocchi B05–B11 |
| Differenze SQL/JS in filtri, conteggi, collation e ranking | Golden fixture con seed/clock e doppio reader locale; B13–B15 |
| Stato obsoleto dopo moderazione o revoca | Provare invalidazione inter-app prima di abilitare cache persistente; B16 |
| Divergenza fra dati DB e Storage o tra le due app nel cutover | Transazioni/compensazioni, schema additivo e vecchi consumer compatibili; B10/B28/B29 |
| Changelog storico ambiguo o dashboard con catalogo precedente | Fonte e tipo della data espliciti, SHA e data dell’attestazione, versione dell’artefatto Admin; B24/B29 |
| Stime infrastrutturali senza volumi e fattura dell’account | Misure locali, confronto quote e autorizzazione prima di ogni nuovo costo |
| Limiti della ricognizione | L’analisi statica non certifica dati reali, sfruttabilità di vulnerabilità, schema remoto, percentuale di copertura, indicizzazione o prestazioni live. Conservare tali distinzioni nel resoconto dei blocchi |

## 36. Interventi opzionali o futuri

| Opzione | Beneficio e criterio | Giudizio 2.0 |
|---|---|---|
| Feature flag centralizzate | Aiutano il rollback di un reader quando esiste una necessità concreta; inventariare prima flag e sospensioni già attivi | Preferire un meccanismo locale minimo. Servizio gestito rinviato |
| Error tracking esterno | Aggregazione degli errori tra deploy, dopo aver definito redazione, retention e costo | Prima log strutturati e strumenti disponibili |
| Generator/scaffolding | Riduce il costo di replica di un pattern stabile in più domini | Rinviare fino alla valutazione del pilota |
| SDK autonomo e API esterna | Utile con consumer indipendente e contratto di compatibilità dedicato | Rinviato |
| Cache distribuita, FTS, indici addizionali | Possono migliorare costi di query osservati; richiedono invalidazione, semantica di ricerca e piani verificati | Condizionati alle misure |
| Registro commerciale di componenti, terzo backend, event bus generalista, conversione globale dello stato client | Aumentano dipendenze, distribuzione e gestione | Non consigliati nel perimetro concordato |

## 37. Istruzioni operative per gli agenti

Codex è l’unico agente del progetto. Ogni incarico copre l’intero blocco assegnato, dalla stesura di `Bxx.md` all’implementazione e alla chiusura della scheda.

1. Leggere la baseline, la decisione architetturale e le regole di verifica. Individuare il blocco **esplicitamente assegnato** e la rispettiva riga in §27.
2. Verificare lo stato dei prerequisiti, la revisione Git e le modifiche locali. Rileggere gli `AGENTS.md` pertinenti e le guide installate della versione Next per il codice interessato.
3. Consultare la scheda del master e il contesto pertinente. Predisporre o aggiornare `docs/v2.0/blocks/Bxx.md` per il blocco assegnato, registrando data, SHA, autore, configurazione effettiva e primo sotto-obiettivo.
4. Caratterizzare il comportamento corrente. Eseguire il blocco per incrementi verificabili con i limiti concordati. Registrare un punto di ripresa prima di interrompere una sessione.
5. Confrontare risultati e criteri specifici. Registrare verifiche realmente eseguite, limiti, eventuali migrazioni e operazioni manuali distinte per ambiente.
6. Chiudere il blocco dopo verifiche e revisione delle evidenze. Completare documentazione proprietaria, release notes pertinenti, DoD e checkpoint finale, poi aggiornare lo stato in §27. Nel riepilogo finale dichiarare sempre eventuali sistemazioni, verifiche e migrazioni manuali e indicare il prossimo passo con modello, reasoning e modalità consigliati (Default o Plan). Avviare il blocco successivo solo su incarico. Se un impedimento concreto impedisce la chiusura, registrare il checkpoint di ripresa e indicare le attività ancora necessarie per il blocco corrente.


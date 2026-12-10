# Bacheca Dilettanti - Sito web ufficiale

#### La piattaforma italiana dedicata ad annunci, opportunità e visibilità nel calcio dilettantistico

Link sito web: https://www.bachecadilettanti.it/

Sviluppato da Amar Sidkir, per Gabriele Zaniboni, a partire dal 15 luglio 2026.

# 1. Architettura generale

## Tecnologie utilizzate

### Framework

- Typescript
- React
- Next.js (App router)

### UI e stile

- Tailwind CSS
- shadcn/ui (con Base UI)
- Lucide Icons
- React Bits
- Motion / GSAP

### Database

- Supabase (Postgres, Auth, Storage e RPC)
- SMTP per le email transazionali, configurato in Supabase (il provider effettivo va verificato nell'ambiente)

### Deployment

- Vercel

### Pagamenti

- Stripe API

### Altro

- React Markdown (per /aggiornamenti)
- Next Image e Sharp (per foto profili)
- Analytics e Speed Insights (per Vercel)

## Route principali

| Route | Funzione |
| --- | --- |
| `/` | Homepage |
| `/aggiornamenti` | Elenco e dettaglio degli aggiornamenti |
| `/annunci` | Directory annunci con ricerca e filtri |
| `/dettagli-annuncio?id=…` | Dettaglio pubblico di un annuncio |
| `/profili` | Directory profili con ricerca e filtri |
| `/dettagli-profilo?id=…&type=…` | Dettaglio pubblico di un sottoprofilo |
| `/pubblica-annuncio` | Wizard di pubblicazione |
| `/pubblica-annuncio/conferma` | Conferma della pubblicazione dell’annuncio |
| `/il-tuo-profilo` | Area personale autenticata |
| `/centro-notifiche` | Notifiche ricevute e preferenze del browser |
| `/accedi` | Accesso utente |
| `/registrati` | Registrazione account |
| `/password-dimenticata` | Richiesta di recupero password |
| `/reimposta-password` | Scelta della nuova password |
| `/auth/confirm` | Conferma dell'indirizzo email dopo la registrazione |
| `/auth/callback` | Verifica del link di recupero password |
| `/auth/link-non-valido` | Esito per link email non valido o non verificabile |
| `/contatti` | Contatti e assistenza |
| `/partner` | Sezione partner |
| `/cookie-policy` | Informativa sui cookie |
| `/privacy-policy` | Informativa sulla privacy |
| `/termini-di-servizio` | Termini di servizio |
| `/sitemap.xml` | Sitemap dei contenuti pubblici indicizzabili |
| `/robots.txt` | Direttive per crawler e riferimento alla sitemap |
| `/api/metadata/annuncio-immagine?id=…` | Immagine per le anteprime social degli annunci |

## Requisiti

- Node.js `>= 20.9.0`.
- npm e il lockfile del progetto.
- Un progetto Supabase compatibile con lo schema applicativo.
- Un account Stripe solo per completare i pagamenti di bozze prioritarie create prima della sospensione del servizio.
- Un provider SMTP configurato in Supabase per gli ambienti pubblici.

## Avvio locale

La repository usa npm Workspaces. La webapp pubblica risiede in `apps/web`; test, documentazione e migrazioni Supabase restano alla radice. Il lockfile è unico: eseguire installazione e comandi coordinati dalla root.

Installa le dipendenze:

```bash
npm ci
```

Crea `apps/web/.env.local`, nella root del progetto Next.js. Il file è ignorato da Git. Per sviluppo e test locali usare servizi locali con dati sintetici. Next.js carica il file del workspace quando i comandi partono da `apps/web`. Conservare le configurazioni dei singoli ambienti nei rispettivi workspace e progetti di deploy.

```dotenv
# Applicazione
# Deve corrispondere all'origine dell'ambiente: viene usata per canonical, sitemap, URL condivisi e link email Supabase.
NEXT_PUBLIC_SITE_URL=http://localhost:3000
NEXT_PUBLIC_MAINTENANCE_MODE=false

# Gate opzionale di pre-accesso
SITE_ACCESS_RESTRICTED=false
SITE_ACCESS_PASSWORD=<password>
SITE_ACCESS_SECRET=<segreto-hmac-lungo-e-casuale>

# Supabase
NEXT_PUBLIC_SUPABASE_URL=https://<project-ref>.supabase.co
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=<publishable-key>
SUPABASE_SECRET_KEY=<server-secret-key>

# Stripe, necessario soltanto per le bozze prioritarie preesistenti
STRIPE_SECRET_KEY=<stripe-secret-key>
STRIPE_WEBHOOK_SECRET=<stripe-webhook-secret>
STRIPE_ANNUNCIO_PRIORITARIO_PRICE_ID=<price-id>
```

In Supabase, configura `Site URL` e `Redirect URLs` di Auth per l'origine e i percorsi dell'ambiente. In produzione usa l'origine pubblica canonica del sito; i link di registrazione puntano a `/auth/confirm`, quelli di recupero password a `/auth/callback`. `NEXT_PUBLIC_SITE_URL` deve corrispondere a tale origine; in locale usa `http://localhost:3000`.

Avvia quindi il server di sviluppo:

```bash
npm run dev
```

L’applicazione è disponibile su [http://localhost:3000](http://localhost:3000).

I comandi root `dev`, `build`, `start` e `typecheck` delegano al workspace `bacheca-dilettanti-webapp` e vengono eseguiti dalla directory `apps/web`. Questo mantiene corretta anche la lettura degli articoli da `public/aggiornamenti`. Per un comando diretto al workspace, usare per esempio `npm run dev --workspace=bacheca-dilettanti-webapp`.

Le configurazioni Next.js, TypeScript, PostCSS e shadcn appartengono a `apps/web`. Per gestire componenti shadcn, eseguire la CLI da quella directory. ESLint resta condiviso alla radice. La roadmap della futura dashboard separata è in [docs/dashboard/master_plan.md](docs/dashboard/master_plan.md).

## CLI Supabase in WebStorm

Il progetto remoto di questa codebase è **Webapp Bacheca Dilettanti** (`nsytraextbndfyprwzts`). Per usare un accesso separato da quello degli altri progetti, apri **Impostazioni → Strumenti → Terminale** e aggiungi queste variabili nelle impostazioni di questo progetto:

| Variabile | Valore |
| --- | --- |
| `SUPABASE_PROFILE` | Percorso assoluto del file `supabase/cli-bacheca.yaml` di questo repository |
| `SUPABASE_HOME` | Percorso assoluto di una directory dedicata sotto `%LOCALAPPDATA%\Supabase\BachecaDilettanti`; espandi `%LOCALAPPDATA%` prima di inserirlo |

Apri una nuova scheda del terminale nella radice del repository. Accedi una volta con l’account che ha accesso a Bacheca. Il profilo YAML contiene soltanto gli endpoint pubblici e il nome della credenziale dedicata.

```bash
npx supabase@3.4.0 login
npx supabase@3.4.0 projects list --workdir .
```

L’elenco deve indicare **Webapp Bacheca Dilettanti** come collegato. Se il progetto compare ma il link locale manca, ripristinalo con `npx supabase@3.4.0 link nsytraextbndfyprwzts --workdir .`. Per i comandi di rilascio specifica sempre il riferimento remoto, anche dopo aver verificato il link. Ad esempio, per leggere lo storico:

```bash
npx supabase@3.4.0 migration list --workdir . --remote=nsytraextbndfyprwzts
```

Dopo aver riaperto WebStorm, ripeti `projects list` da una nuova scheda del progetto per verificare che l’accesso e il collegamento siano ancora disponibili. I test applicativi usano le fixture o i servizi locali.

## SEO, condivisione e indicizzazione

La piattaforma genera metadati completi per le pagine pubbliche: titolo, descrizione, canonical, Open Graph, Twitter Card e dati strutturati JSON-LD. Il fallback grafico per le condivisioni è il banner della piattaforma.

- I dettagli pubblici di un sottoprofilo usano nome, tipologia, presentazione, località e foto, se disponibile.
- Gli articoli di `/aggiornamenti/[slug]` usano cover, autore, categoria, tag e data di pubblicazione.
- Gli annunci pubblicati usano titolo, descrizione, tipologia, località e immagine caricata; in assenza di quest’ultima usano la foto dell’autore o il banner.
- Gli annunci non pubblicati, parziali o in revisione mantengono una preview completa con lo stato visibile, ma sono `noindex,nofollow`.
- Le varianti con ricerca, filtri o paginazione di `/annunci` e `/profili` hanno una preview descrittiva, canonical verso la directory principale e `noindex,follow` per evitare contenuti duplicati.
- Le aree riservate, autenticazione, recupero password, conferme e pagamenti non vengono indicizzati.

`/sitemap.xml` include le pagine pubbliche, gli articoli, i sottoprofili visibili e gli annunci effettivamente pubblicati; viene rigenerata con una cache di un'ora. Se una query Supabase fallisce, le voci dinamiche possono risultare parziali pur con una risposta valida: la completezza della sitemap va quindi monitorata. `/robots.txt` espone la sitemap e blocca i flussi riservati ai crawler.

Le immagini degli annunci sono conservate nel bucket privato Supabase `immagini_annunci`. L’endpoint `/api/metadata/annuncio-immagine?id=…` legge soltanto l’immagine collegata all’annuncio richiesto e la serve ai crawler social senza esporre il percorso Storage: gli annunci pubblicati ricevono cache CDN, le anteprime non pubblicate usano `no-store`.

## Verifica

Esegui i controlli principali dalla root del progetto:

```bash
npm run typecheck
npm run typecheck:admin
npm run lint
```

Per eseguire tutti i test Node di Web e Admin, anche su Windows:

```bash
npm test
```

`typecheck` e `typecheck:admin` generano prima i tipi delle route con `next typegen`, senza avviare un server o eseguire una build. `npm test` individua tutti i file `tests/*.test.mjs`, li ordina e avvia al massimo quattro file contemporaneamente; un test fallito fa fallire il comando. I test verificano i sorgenti delle due app e usano PGlite **0.5.8**, dev dependency root installata da `npm ci`, con database in memoria e soli dati sintetici. Non servono Docker, PostgreSQL esterno, cache di installazione manuali o credenziali Supabase. Senza PGlite il comando fallisce esplicitamente e non salta i test SQL.

Eseguire i test soltanto con fixture e servizi locali, senza credenziali remote. Su Windows usare un checkout LF per riprodurre la baseline, poiché alcuni controlli confrontano i byte dei file SQL. I limiti dei test Node e le verifiche di integrazione sono documentati nella baseline e nella matrice dashboard. [Baseline B01](docs/v2.0/blocks/B01.md) · [Matrice dashboard](docs/dashboard/steps/16-verifica-rilascio/matrice-verifiche.md)

## Deploy Web e Admin

I due progetti Vercel usano rispettivamente **Root Directory** `apps/web` e `apps/admin` e il lockfile condiviso. Il preset Next.js può usare `npm run build` nella directory dell’app. Per un’installazione personalizzata usare `npm ci` dalla root del monorepo. Abilitare l’inclusione dei file esterni alla Root Directory quando richiesta per le dipendenze del workspace.

Configurare le variabili Vercel nei rispettivi progetti e ambienti. La guida 2.0 indica chi approva le operazioni di rilascio e dove trovare la procedura di rollback. [Rilascio e rollback](docs/v2.0/README.md)

Riferimenti: [Vercel — Monorepos](https://vercel.com/docs/monorepos) e [configurazione della build e Root Directory](https://vercel.com/docs/builds/configure-a-build#root-directory).

## Dashboard Admin — sviluppo locale

`apps/admin` è il workspace Next.js della dashboard. Dalla root, dopo `npm ci`,
avviare `npm run dev:admin` e aprire `http://localhost:3001`. Per accesso e
autorizzazione configurare l’ambiente locale come descritto di seguito.

Gli altri comandi sono `npm run typecheck:admin`, `npm run build:admin` e
`npm run start:admin`. Il comando `npm run lint` comprende entrambe le app;
`npm run dev` e `npm run typecheck` restano dedicati alla webapp. Per eseguire
le due app contemporaneamente usare due terminali.

Quando serve collegare Supabase, copiare **solo l'esempio privo di segreti**
`apps/admin/.env.example` in `apps/admin/.env.local` e impostare URL e chiave
publishable del servizio locale condiviso con Web. Il file Web esistente
non viene copiato. L'accesso implementato richiede anche `SUPABASE_SECRET_KEY`
soltanto sul server per il trasporto audit; non esporla al browser. Nessuna
credenziale è richiesta per `npm test` o per i test PGlite.
Il cookie Admin `bacheca-admin-auth-token` è distinto dal cookie Supabase Web;
non si imposta un dominio cookie condiviso e HTTPS usa cookie Secure nelle
build di produzione. La separazione del cookie non costituisce autorizzazione.

Per verifiche di integrazione locali impostare `BACHECA_TEST_TARGET=local`
e inserire solo origini locali in `BACHECA_TEST_ALLOWED_SUPABASE_ORIGINS`.
`npm run check:test-target:admin` controlla la configurazione senza avviare
test o seed. Per preparare l’ambiente con fixture seguire il percorso
documentato. [Supabase locale per Admin](docs/dashboard/steps/03b1-supabase-locale.md)

I tipi Supabase condivisi risiedono in `packages/database/src/index.ts`;
`apps/web/src/server/supabase.ts` li riesporta per compatibilità. Nessun import
tra gli alberi privati delle app. I pacchetti dominio/UI saranno estratti quando
esistono moduli effettivamente richiesti da entrambe.

# 2. Changelog

La [guida al catalogo delle versioni Web](versions/README.md) descrive le fonti e la registrazione dei deploy attestati.

## Versioni future

- Completamento del flusso operativo di pagamento e rimborso degli annunci prioritari.
- Analitiche complete per visite e visualizzazioni aggiornamenti, profili e annunci

---

## Versione 2.0.0 - Refactoring codebase generale

Push effettuato il: 10/12/2026

### Struttura codebase e repository

La 2.0 ha reso più chiaro dove risiedono le regole del prodotto, quali dati possono attraversare ogni ingresso e come verificare una modifica prima di pubblicarla. Web e Admin condividono più regole all’interno del monorepo. Continuano a distribuire le due app separatamente, con le loro sessioni, route e guardie. I risultati più solidi sono il bootstrap ripetibile del database, il controllo dei contratti e dei privilegi, la scomposizione dei flussi più grandi e il collaudo con possibilità di tornare agli artefatti precedenti. Master plan · Decisione architetturale

### Feature principali

Per chi usa la piattaforma, i cambiamenti principali sono:
- Maggiore sicurezza degli account tramite verifica dell'email e protezione contro l'invio eccessivo di codici.
- Gestione delle immagini più robusta tramite formati standardizzati, limiti di caricamento e migliore gestione dei file.
- Migliore accessibilità tramite navigazione da tastiera, gestione degli errori e rispetto delle preferenze di movimento ridotto.
- Maggiore affidabilità della piattaforma tramite controlli sugli annunci, sitemap più robusta e possibilità di riprovare in caso di errore.

---

---

## Versione 1.0.0 - Prima versione webapp + dashboard

Push effettuato il: 16/11/2026

### Feature principali

- Personalizzazione aumentata e miglioramento UI per le pagine dei profili e annunci
- Ampliati i dati degli annunci con gruppi squadra, categorie, contenuti e promozioni professionali
- Aggiunto centro notifiche con filtri per tipologia, notifiche del browser e aggiornamenti su interessi, follower e annunci seguiti

### Dashboard Admin

- Dashboard admin completa

---

## Versione 0.8.0 - Pre-alpha per LegalBlink

Push effettuato il: 17/09/2026

### Feature principali

- Homepage
- Pubblicazione articoli e aggiornamenti piattaforma
- Visualizzazione aggiornamenti editoriali in Markdown
- Sezione contatti (Instagram e Whatsapp) e partner/sponsor
- Compliance legale tramite LegalBlink (GDPR, privacy policy, cookies...)

### Account personale

- Registrazione e accesso tramite indirizzo email verificato
- Personalizzazione dei sottoprofili
- Gestione degli annunci personali e dei profili seguiti
- Centro notifiche con preferenza per gli avvisi nel browser
- Cambio password via link email

### Profili

- Registrazione e accesso tramite email verificata.
- Gestione di cinque sottoprofili ordinari per account, con la possibilità di aggiungere fino a due profili riservati.
- Otto modelli di profilo supportati:
    - Giocatore
    - Squadra
    - Staff sportivo
    - Arbitro
    - Torneo / evento
    - Campi e impianti
    - Servizi e professionisti (disponibile solo con abilitazione admin)
    - Creators (disponibile solo con abilitazione admin)
- Possibilità di cercare e filtrare i profili creati sulla piattaforma
- Possibilità di visualizzare maggiori info su un profilo specifico
- Possibilità di seguire un profilo e ricevere notifiche sui nuovi annunci
- Possibilità di impostare un nominativo anonimo per i profili supportati
- Giocatori: squadra attuale, categoria/torneo e storico della carriera
- Squadre: categoria e torneo attuali della prima squadra

### Annunci

- Pubblicazione di annunci per utenti anonimi e registrati:
    - Selezione del sottoprofilo
    - Compilazione/aggiornamento dati del sottoprofilo
    - Compilazione dati dell'annuncio
    - Pubblicazione gratuita degli annunci; i pagamenti prioritari restano disponibili solo per le bozze preesistenti.
    - Verifica tramite codice OTP per utenti anonimi (rate limiting)
    - Limite giornaliero e protezione dai retry duplicati per il flusso anonimo.
- Possibilità di visualizzare, nascondere o eliminare annunci dal proprio profilo
- Possibilità di cercare e filtrare gli annunci pubblicati sulla piattaforma
- Possibilità di visualizzare maggiori info su un annuncio specifico
- Possibilità di segnalare un annuncio con eventuali info aggiuntive

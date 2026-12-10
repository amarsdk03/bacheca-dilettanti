# ADR 001 — Moduli TypeScript condivisi tra Web e Admin

**Stato:** accettato come architettura di destinazione · 2026-12-01.

## Contesto

Web e Dashboard Admin sono due app Next.js che operano sulle stesse entità con sessioni e privilegi diversi. Le due app condividono già tipi e componenti attraverso il monorepo. I casi d’uso che attraversano i due ambienti devono poter condividere regole e test senza perdere le guardie per operazione.

## Decisione

Adottare un monolite modulare TypeScript condiviso nei due deploy esistenti. Le app conservano i propri ingressi Next.js, i cookie, la verifica della sessione e l’adattamento dei risultati al trasporto. I moduli di backend espongono casi d’uso per dominio e ricevono solo le capacità necessarie. I modelli puri rimangono importabili senza Next.js. Package, export pubblici e contratti HTTP entrano con il primo consumer che li richiede. [Confini e struttura di destinazione](MASTER-PLAN.md#17-struttura-proposta)

Le letture pubbliche, quelle di sessione e le operazioni privilegiate hanno capacità distinte. Ogni ingresso verifica identità, risorsa e operazione. I DTO espongono soltanto i campi previsti. Grant, RLS e transazioni SQL continuano a proteggere i dati, con verifiche per ruolo e scenari di errore. [Regole sui privilegi](MASTER-PLAN.md#21-sicurezza)

## Applicazione ai profili pubblici (B06)

Le route squadre e tornei delle due app importano `@bacheca/backend/public-team-profiles`. Web prepara il client della lettura pubblica. Admin verifica la sessione prima di creare il client per la stessa proiezione. Il parametro TypeScript del servizio espone `select` su quattro relazioni. La proiezione continua a verificare visibilità e anonimato. [Servizio](../../packages/backend/src/public-team-profiles.ts) · [Ingresso Admin](../../apps/admin/src/app/api/profili/squadre/route.ts)

Il catalogo dei tipi profilo e le trasformazioni dei DTO pubblici si importano da `@bacheca/domain/profiles` anche nella UI. Gli ingressi backend hanno il marker `server-only`. Le facciate preesistenti di Web e announcements inoltrano ai nuovi subpath. Entrambe le app elencano i due workspace in `transpilePackages`. [Mappa delle dipendenze](blocks/B06.md#mappa-delle-dipendenze) · [Controllo dei confini](../../tests/package-boundaries.test.mjs)

## Alternative e conseguenze

| Alternativa | Valutazione |
|---|---|
| Servizi separati nelle due app | I confini di deploy sono semplici. I casi d’uso comuni richiedono coordinamento e verifiche duplicate |
| Backend HTTP con un terzo deploy | Offre un ciclo di rilascio autonomo. Introduce autenticazione tra processi, rete, tracing e costi operativi senza un consumer esterno previsto |
| Moduli condivisi nei due deploy | Le guardie restano vicine agli ingressi e le regole comuni sono verificabili nello stesso monorepo. Servono export espliciti e migrazioni graduali dei consumer |

Il pilota Manifestazioni d’interesse procede in B07 con letture e DTO, poi in B08 con invio e moderazione. Durante il passaggio, conservare le facciate compatibili finché entrambe le app hanno migrato gli ingressi previsti. [Pilota in lettura](MASTER-PLAN.md#b07) · [Pilota in scrittura](MASTER-PLAN.md#b08)

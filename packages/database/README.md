# Tipi database condivisi

Web e Admin importano `Database`, `Json`, gli helper di tabella, gli enum e `Constants` da `@bacheca/database`. La facciata Web resta disponibile in `@/server/supabase`.

| File | Responsabilità |
|---|---|
| [database.generated.ts](src/database.generated.ts) | Output della CLI Supabase 3.4.0 sullo schema `public` del bootstrap B04 aggiornato |
| [catalog.generated.jsonl](catalog.generated.jsonl) | Una voce per oggetto. Include firme e privilegi effettivi di esecuzione per overload, proprietari, RLS, policy, ACL, vincoli e indici |
| [compatibility.ts](src/compatibility.ts) | Adattamenti per i consumer esistenti, inclusi null espliciti, identificativi bigint trasmessi come stringhe, risultati nullable, metadati PostgREST e superficie GraphQL storica |
| [index.ts](src/index.ts) | Export pubblici del package e helper TypeScript |

## Verifica e rigenerazione

Dalla root, con le dipendenze del lockfile, Python, PostgreSQL 17 e il binario nativo della CLI 3.4.0, eseguire il comando seguente sostituendo i percorsi dei due strumenti.

```sh
python -I -B scripts/ci/verify-db-bootstrap.py --pg-bin "<directory PostgreSQL 17>/bin" --supabase-cli "<binario supabase>"
```

Il runner crea due cluster temporanei su loopback, applica le sei migrazioni del replay storico B04 e le migrazioni dei blocchi B10, B11, B12, B14 e B15 fino a `20261206195447`, confronta i risultati con i file del package ed esercita le autorizzazioni con identità sintetiche. Per aggiornare i due generati dopo una modifica approvata, aggiungere `--update-contract`, rivedere il diff e ripetere il comando ordinario. Per migrazioni successive aggiornare anche il target del replay verificato. Eseguire i typecheck Web/Admin e le fixture dalla copia locale isolata descritta nella [baseline](../../docs/v2.0/blocks/B01.md).

La [scheda B05](../../docs/v2.0/blocks/B05.md) registra la matrice di accesso collaudata e i limiti del confronto.

Con B10 il secondo cluster esercita anche i salvataggi foto con connessioni concorrenti, il recupero di una risposta persa, la pulizia Storage e il legame degli annunci alle ricevute Web e Admin. [Verifica B10](../../scripts/ci/database-contract/media_probe.py)

Il [probe B11](../../scripts/ci/database-contract/abuse_probe.py) verifica quote OTP, segnalazioni e privilegi su PostgreSQL locale.

Il [test di upgrade B12](../../scripts/ci/database-contract/staff-publication.sql) crea ricevute Staff storiche tramite entrambe le RPC e verifica il recupero dopo la migrazione, il conflitto Admin e le nuove pubblicazioni.

Il [probe B14](../../scripts/ci/database-contract/announcement-directory.sql) esercita la lettura della directory in una transazione read-only con i tre ruoli API.

B15 verifica anche la RPC Profili con i tre ruoli API, la risposta per una pagina vuota e i privilegi sul catalogo privato delle etichette. [Probe Profili](../../scripts/ci/database-contract/profile-directory.sql) · [Contratto del reader](../../docs/v2.0/blocks/B15.md)

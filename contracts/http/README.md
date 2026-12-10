# Contratti HTTP interni

Web e Admin hanno entry point OpenAPI 3.1.2 distinti, con file per dominio e schemi riutilizzati tramite riferimenti locali. [Specifica Web](web.yaml) · [Specifica Admin](admin.yaml)

Le guide generate elencano tutti i metodi esportati, gli ingressi, i consumer, i requisiti di sessione e le risposte. `HEAD` e `OPTIONS` impliciti sono gestiti da Next.js. Le risposte della modalità manutenzione possono precedere l’esecuzione dei gestori. [Guida Web](generated/web.md) · [Guida Admin](generated/admin.md)

## Aggiornamento

1. Modificare la specifica dell’app e del dominio interessati insieme al gestore e alla fixture. Gli esempi usano solo dati sintetici.
2. Eseguire `npm run contracts:http:generate` per ricreare i tipi TypeScript, i validatori standalone delle ricerche profili e le guide. Il generatore verifica anche le definizioni JSON Schema e gli esempi di input e output di tutte le operazioni.
3. Eseguire `npm run contracts:http:check` e `node --test tests/http-contracts.test.mjs`. Il check riesegue la generazione in memoria e confronta gli artefatti. La fixture HTTP confronta status, header, JSON, redirect, flussi binari e CSV con la specifica.
4. Usare `npm run contracts:http:check -- --base <revisione>` per il confronto con una revisione Git locale. In pull request il job usa il primo genitore del merge di prova. Il confronto tratta ogni cambiamento strutturale a un’operazione esistente come una modifica da revisionare. Consente nuove operazioni e modifiche a descrizioni ed esempi. Alla prima introduzione delle specifiche, la parità con il trasporto esistente si verifica sui gestori.

I consumer conservano gli URL esistenti. I filtri con normalizzazione, i cursori legati alle query e le regole che richiedono più campi sono applicati dalle funzioni di dominio e dai gestori. Il webhook verifica la firma sul testo originale. Gli schemi descrivono il formato e gli esempi, mentre la verifica della firma resta nell’ingresso Stripe. I file e le guide sono destinati al repository interno.

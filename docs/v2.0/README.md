# Guida allo sviluppo della 2.0

| Mi serve | Riferimento |
|---|---|
| Ordine dei blocchi, stato e checkpoint | [Master plan](MASTER-PLAN.md#27-tabella-dei-blocchi) |
| Scelta architetturale e alternative | [ADR 001](ADR-001-architettura.md) |
| Importare catalogo profili e letture server condivise | [Package, ingressi e facciate di compatibilità](blocks/B06.md#mappa-delle-dipendenze) |
| Pilota Manifestazioni d’interesse | [B07 letture, DTO e matrice accessi](blocks/B07.md) · [B08 invio, moderazione e prova di concorrenza](blocks/B08.md) · [Web](../../apps/web/src/features/interessi) · [Admin](../../apps/admin/src/features/interests) |
| Contratti HTTP | [B09](blocks/B09.md) · [OpenAPI, generazione e confronto](../../contracts/http/README.md) |
| Foto profilo, immagini annuncio e loghi sponsor | [B10, accessi e ciclo di vita dei file](blocks/B10.md) |
| Quote, verifica email, sorgente delle segnalazioni e log | [B11](blocks/B11.md) · [Configurazione Auth](../supabase-auth-setup.md) |
| Pubblicazione Web e creazione Staff da Admin | [Servizi, ricevute e migrazione B12](blocks/B12.md) |
| Fixture e benchmark delle directory pubbliche | [Baseline B13](blocks/B13.md) · [Reader SQL degli annunci](blocks/B14.md) · [Ranking dei profili, misure e rollback](blocks/B15.md) |
| Dettagli pubblici, metadati e banner | [B16, guardie, riuso nella richiesta e misure locali](blocks/B16.md) |
| Primitive UI e utility condivise | [B17, subpath, adattatori e verifica dei temi](blocks/B17.md) |
| Form condiviso dei profili | [B18, sezioni, consumer e confronto dei payload](blocks/B18.md) |
| Area personale | [B19, mappa URL, stato e mutazioni](blocks/B19.md) |
| Registrazione e provisioning | [B20, wizard, intenti e retry](blocks/B20.md) |
| Wizard di pubblicazione e creazione | [B21, bozze, transizioni, dettagli e ricevute](blocks/B21.md) |
| Consumer e workspace Admin | [B22, trasporti, navigazione e collaudo](blocks/B22.md) |
| Interazioni e notifiche | [B23, servizi, DTO e consegne](blocks/B23.md) |
| Versioni Web e attestazioni di deploy | [B24, catalogo e pagina Admin](blocks/B24.md) · [Guida al catalogo](../../versions/README.md) |
| Pagamenti prioritari legacy | [B25, esiti del checkout, rimborsi e decisioni aperte](blocks/B25.md) |
| Accessibilità, SEO e resilienza Web | [B26, tastiera, metadata e collaudo locale](blocks/B26.md) |
| Cleanup, compatibilità e codice storico | [B27, inventario e criteri di rimozione](blocks/B27.md) |
| Candidate integrata, collaudo e rollback locale | [B28, revisione Git e matrice delle prove](blocks/B28.md) |
| Confini e privilegi | [Regole architetturali](MASTER-PLAN.md#18-regole-architetturali) · [sicurezza](MASTER-PLAN.md#21-sicurezza) · [verifica contesto Admin](../../apps/admin/src/features/auth/server/context.ts) |
| Comandi, fixture e risultati di riferimento | [Baseline B01](blocks/B01.md) · [esecuzione dalla root](../../README.md#verifica) |
| Check PR, smoke browser e attivazione di Actions | [CI e isolamento](blocks/B03.md) |
| Riprodurre il database di prova al punto di taglio B04 | [Comando, provenienza e risultati B04](blocks/B04.md) |
| Verificare firme RPC, tipi condivisi, grant e isolamento delle righe | [Contratto e rigenerazione](../../packages/database/README.md) · [matrice e verifiche B05](blocks/B05.md) |
| Regole per le schede di feature | [Standard](MASTER-PLAN.md#23-documentazione-e-standard) · [modello breve](MODELLO-SCHEDA-FEATURE.md) |
| Release 2.0 e rollback | [Runbook e verbale operativo](RILASCIO-2.0.0.md) · [consegna B29](blocks/B29.md) · [strategia](MASTER-PLAN.md#33-rilascio-e-rollback). Il responsabile approva la sequenza, autorizza le operazioni reali e attesta la revisione Web distribuita e l’esito di Admin |
| Audit e operazioni esistenti | [Audit storico](../audit/AUDIT-MASTER.md) · [riconciliazione](MASTER-PLAN.md#11-riconciliazione-degli-audit) · [runbook dashboard](../dashboard/steps/16-verifica-rilascio/runbook-rilascio-recupero.md) · [piano 1.5](../v1.5/master-plan.md) |

## Formattazione incrementale

L’[EditorConfig](.editorconfig) di questa cartella imposta UTF-8, LF e il newline finale per i documenti 2.0. Applicare la formattazione ai file nuovi o in modifiche dedicate e circoscritte. Nei sorgenti esistenti conservare le convenzioni del file e formattare soltanto le parti modificate. ESLint resta il controllo configurato per entrambe le app. Un eventuale formatter a riga di comando va introdotto con versione fissata e un ambito esplicito, quando serve uniformare un insieme di file. [Configurazione ESLint](../../eslint.config.mjs)

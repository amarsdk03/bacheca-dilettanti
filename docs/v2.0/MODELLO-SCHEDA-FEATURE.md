# Modello breve per la scheda di una feature

Copiare la tabella nel README della feature significativa e compilare soltanto le righe pertinenti. Usare collegamenti ai sorgenti e ai test come riferimenti per firme, schema e contratti.

| Campo | Da compilare |
|---|---|
| Obiettivo e responsabilità | Risultato per l’utente, workspace coinvolti e confine del dominio |
| Ingressi e file principali | Route, componenti, Server Action o handler, caso d’uso |
| Flusso e transizioni | Stato iniziale, transizioni consentite, stato finale ed effetti |
| Contratti e dati | DTO, invarianti, RPC, tabelle o eventi usati |
| Identità e privilegi | Ruoli ammessi, verifica della risorsa, capacità richieste e casi negati |
| Dipendenze e casi limite | Confini tra moduli, errori, retry e compatibilità |
| Verifiche | Test, fixture, comandi locali e gap assegnati |
| Operazioni | Migrazioni, verifica manuale e rollback quando pertinenti |

Aggiornare la scheda nella stessa modifica che cambia un’interfaccia, una guardia o un’invariante. [Standard documentali](MASTER-PLAN.md#23-documentazione-e-standard)

# Versioni del sito Web

Il catalogo della piattaforma alimenta `/versioni-sito-web` nella dashboard Admin e la generazione delle note. Le [note storiche nel README](../README.md#versione-100---prima-versione-webapp--dashboard) conservano il contesto dei tag, le voci solo dashboard e la roadmap.

## Aggiornamento del catalogo

1. Aggiungere `unreleased/<id>.json` con ID stabile, categoria, tipo, scope e una frase in italiano. Gli scope sono `frontend`, `backend` e `entrambi`. I tipi sono `aggiunta`, `modifica`, `miglioramento`, `correzione`, `deprecazione` e `rimozione`. Per gli interventi solo Admin aggiornare la relativa documentazione.
2. Eseguire `npm run versions:generate` e conservare nello stesso commit il JSON generato in `apps/admin/src/features/versions/`. `npm run versions:check` confronta il catalogo con le fonti e precede la build Admin avviata via npm.
3. Eseguire `npm run versions:notes` per l’anteprima. Per consolidare i frammenti usare `npm run versions:consolidate -- <semver>`. Il comando valida l’intera cronologia, scrive la nuova release, consuma i frammenti e aggiorna il catalogo. Dopo un’interruzione ripetere il comando con la stessa versione. Se è rimasto `versions/.consolidate.lock`, verificare che il processo sia terminato prima di rimuovere il lock e riprovare.
4. Generare le note della versione con `npm run versions:notes -- <semver>`. Compilare `pushDate` e `releaseDate` quando ciascuna è documentata. Il valore `null` indica una data sconosciuta.

## Attestazione del deploy Web

Il responsabile aggiunge a `web-deployments.json` una conferma con `version` presente nel catalogo, `revision` Git completa, `confirmedAt` in UTC con formato `YYYY-MM-DDTHH:mm:ssZ` e `confirmedBy`. Le conferme sono in ordine cronologico crescente. Anche dopo un rollback si aggiunge una nuova conferma indicando la versione effettivamente in esercizio. La pagina mostra l’ultima attestazione per data e la relativa revisione.

Rigenerare il catalogo e ricostruire Admin per acquisire la conferma. La pagina indica quando la build Admin ha acquisito il registro. La conferma del redeploy del 28 ottobre 2026 resta un’evidenza storica. La versione e la revisione Web associate a quella conferma non sono documentate. [Chiusura Dashboard](../docs/dashboard/master_plan.md)

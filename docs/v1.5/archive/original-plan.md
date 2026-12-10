# Requisiti originali del rilascio v1.5.0

Documento storico. Il piano 1.5 raccoglie gli esiti di attuazione. Il Master Plan 2.0 raccoglie le attività correnti. [Piano 1.5](../master-plan.md) · [Master Plan 2.0](../../v2.0/MASTER-PLAN.md)

1. Nascondere al momento dall'interfaccia frontend (ed eventualmente da backend/database) le tipologie profili e annunci "Campi e impianti", "Servizi e professionisti" e "Creators"
2. Semplificare processo in /registrati, dove se l'utente seleziona più di un sottoprofilo, compila soltanto i campi obbligatori/principali e del profilo principale soltanto
3. Nei campi dei dati annunci/profili, mostrare i campi obbligatori/principali in alto e gli eventuali campi facoltativi/aggiuntivi sotto, divisi per sezione/tipologia
4. Modificare le feature dei contatti e di "Manifesta interesse":
   - Aggiungere campo testuale "Messaggio" di max. 300 caratteri, dentro il dialog "Manifesta interesse" dopo i recapiti
   - Rinominare "Contatti pubblici per questo annuncio" in "Contatti annuncio (privati)", spostarlo nei dati Profilo, renderli privati solo all'utente e admin, e renderne almeno uno obbligatorio (sia per utenti registrati che anonimi)
   - Nei dettagli annunci, non mostrare più i contatti da nessuna parte, e nella sezione "Contatta" mostrare il pulsante "Manifesta interesse"
   - Per gli utenti anonimi viene mostrato invece un pulsante "Contatti per questo annuncio" che apre un dialog informativo per contattare Bacheca Dilettanti via email o telefono (+ pulsante "Copia messaggio" che copia un messaggio template con titolo e UUID annuncio)
   - Creare nuova sezione "Manifestazioni d'interesse" dentro /il-mio-profilo, che mostra le manifestazioni d'interesse inviate e ricevute
   - Eventualmente, creare nuova sezione "Manifestazioni d'interesse" dentro la Dashboard che visualizza la lista di manifestazioni d'interesse inviate, e permette l'approvazione o il rifiuto con messaggio apposito
5. Unire "Impostazioni" e "FAQ" in una sola sezione dentro /il-mio-profilo, con la FAQ in fondo
6. Cambiare la card dei risultati annunci: togliere badge "Gratuito", togliere i puntini mostrati in fondo, togliere avatar e nome autore dal footer della card, e sostituirlo con un pulsante "Mi candido" che occupa tutta la width possibile + icon button "SquareArrowUpRightExit" che apre i dettagli in nuova scheda
7. Aggiungere nuova sezione nei dati profilo di una Squadra "Sponsor e partner", che permette di avere una lista di max 3 sponsor con:
   - Nome partner/sponsor
   - Immagine (da caricare, segue stessi limiti e funzionalità delle immagini dell'annuncio)
   - Eventuale link di reindirizzamento
   - In /dettagli-profilo, vanno mostrate al posto delle immagini "ufficiali" del sito nella sezione "Ecosistema squadra"
8. Aggiungere blocco "Manutenzione in corso" anche nella Dashboard, tramite variabile d'ambiente

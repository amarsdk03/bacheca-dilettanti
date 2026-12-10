import {type ReactNode} from "react";
import Link from "next/link";
import {Accordion, AccordionContent, AccordionItem, AccordionTrigger} from "@/components/ui/accordion";
import {Card, CardContent, CardDescription, CardHeader, CardTitle} from "@/components/ui/card";
import {CONTACT_EMAIL} from "@/const/contactConstants";

interface FaqItem {
	value: string;
	question: string;
	answer: ReactNode;
}

interface FaqGroup {
	id: string;
	title: string;
	description: string;
	items: readonly FaqItem[];
}

const FAQ_GROUPS = [
	{
		id: "profiles",
		title: "Profili e sottoprofili",
		description: "Gestione delle diverse identità con cui puoi presentarti sulla piattaforma.",
		items: [
			{
				value: "profile-count",
				question: "Quanti sottoprofili posso creare?",
				answer: "Puoi configurare fino a cinque sottoprofili ordinari, uno per ciascuna tipologia. Servizi e professionisti e Creators sono due profili riservati che possono aggiungersi a questo limite, se abilitati dall’admin: puoi quindi arrivare a sette sottoprofili complessivi. Puoi scegliere quale rendere principale.",
			},
			{
				value: "profile-manage",
				question: "Come abilito o modifico un sottoprofilo?",
				answer: "Nella sezione Il tuo profilo seleziona Abilita su una tipologia disponibile oppure Modifica su un sottoprofilo già configurato. Per un profilo riservato autorizzato dall’admin, usa Completa profilo. Compila i campi obbligatori e salva le modifiche; puoi aggiungere in seguito le informazioni facoltative, come esperienze, qualifiche e tipologie calcio quando previste.",
			},
			{
				value: "restricted-profiles",
				question: "Perché Servizi e professionisti e Creators mostrano Accesso limitato?",
				answer: (
					<>
						Queste tipologie possono essere abilitate soltanto dall’admin e non sono selezionabili durante la registrazione. Se vuoi richiedere l’accesso, scrivici dalla <Link href="/contatti">pagina Contatti</Link>. Dopo l’abilitazione puoi completare il sottoprofilo e pubblicare i relativi annunci, anche se hai già cinque sottoprofili ordinari.
					</>
				),
			},
			{
				value: "profile-remove",
				question: "Cosa succede se rimuovo un sottoprofilo?",
				answer: "Deve rimanere attivo almeno un sottoprofilo ordinario. Se rimuovi quello principale, un altro sottoprofilo attivo verrà promosso automaticamente; gli annunci già pubblicati resteranno disponibili. Se elimini Servizi e professionisti o Creators, viene revocata anche l’abilitazione: per ricrearlo servirà un nuovo intervento dell’admin.",
			},
			{
				value: "profile-completion",
				question: "A cosa serve la percentuale di completamento?",
				answer: "Indica quanto sono complete le informazioni del sottoprofilo in base alla sua tipologia. Usa Modifica per aggiungere i dati mancanti. Nella directory Profili vengono mostrati prima i sottoprofili più completi; a parità di completamento, quelli con attività significativa più recente, come modifiche delle informazioni o pubblicazione e aggiornamento degli annunci. Il semplice accesso non influisce sull’ordinamento.",
			},
			{
				value: "profile-images-social",
				question: "Posso personalizzare foto e link Social dei sottoprofili?",
				answer: "Sì. Puoi impostare una foto per l’account e una foto dedicata per ciascun sottoprofilo, oppure scegliere l’avatar predefinito per quel sottoprofilo. Un nuovo sottoprofilo parte con il proprio avatar predefinito e senza recuperare foto, Social o località di uno rimosso. Nel form di modifica puoi aggiungere sito web, Instagram, Facebook, YouTube e LinkedIn. Inserisci link completi dei canali che vuoi condividere.",
			},
			{
				value: "profile-anonymous-name",
				question: "Posso mantenere anonimo il mio nominativo?",
				answer: "Nei sottoprofili Giocatore, Squadra, Staff sportivo e Arbitro puoi attivare Mantieni anonimo il mio nominativo. Nelle viste pubbliche viene mostrata la tipologia del sottoprofilo al posto del nome, con l’indicatore dell’occhio barrato. L’opzione riguarda il nominativo: controlla anche foto, presentazione, Social e recapiti che scegli di condividere.",
			},
			{
				value: "profile-foreign-region",
				question: "Come indico una nascita, residenza o sede all’estero?",
				answer: "Nei campi di nascita e residenza di Giocatore, Staff sportivo e Arbitro e nella sede della Squadra puoi scegliere Estero, nel gruppo che precede le regioni italiane. Puoi mantenere o compilare la città associata. Le località di svolgimento delle attività mantengono le proprie opzioni.",
			},
			{
				value: "player-current-team",
				question: "Come gestisco squadra attuale e carriera del Giocatore?",
				answer: "Cerca una Squadra attuale tra i profili pubblici oppure inserisci un nome libero. Se scegli una squadra presente sulla piattaforma, Categoria attuale viene assegnata dalla squadra e si aggiorna con essa, mostrando il nome del torneo quando indicato. In Esperienze compare una prima voce con squadra e categoria bloccate e Stagione al impostata su Ad oggi; puoi indicare la stagione iniziale. Cambiando o rimuovendo la squadra, oppure scegliendo Svincolato, la precedente esperienza viene archiviata con l’anno corrente e resta modificabile. Svincolato disabilita squadra e categoria attuali.",
			},
			{
				value: "team-current-tournament",
				question: "Come indico il torneo della Prima squadra?",
				answer: "In Categoria attuale Prima squadra scegli la voce Tornei del gruppo relativo a calcio e genere. Compare Nome torneo, facoltativo: puoi cercare un torneo pubblico oppure scriverne il nome. Quando presente, il nome viene mostrato nelle viste pubbliche e nella carriera dei giocatori collegati alla squadra.",
			},
			{
				value: "professional-availability",
				question: "Come indico la disponibilità di Servizi e professionisti?",
				answer: "Nel sottoprofilo puoi scegliere Non specificare, In presenza, Online oppure In presenza e online. Le zone di pubblicazione restano quelle abilitate dall’amministratore.",
			},
		],
	},
	{
		id: "announcements",
		title: "Annunci",
		description: "Pubblicazione, revisione e gestione delle opportunità in bacheca.",
		items: [
			{
				value: "profile-vs-announcement",
				question: "Qual è la differenza tra profilo e annuncio?",
				answer: "Il profilo presenta in modo stabile la tua identità, esperienza e disponibilità. Un annuncio descrive invece una singola opportunità, ricerca o proposta pubblicata nella bacheca con dettagli e contatti dedicati.",
			},
			{
				value: "announcement-review",
				question: "Cosa succede dopo aver inviato un annuncio?",
				answer: "L’annuncio viene inviato gratuitamente in revisione. Nella sezione I tuoi annunci trovi lo stato e le eventuali note di moderazione. Comparirà nella bacheca pubblica dopo l’approvazione, purché non sia nascosto, privato, sospeso o oscurato dall’amministrazione.",
			},
			{
				value: "announcement-moderation-colors",
				question: "Cosa indicano i colori dello stato e delle note?",
				answer: "Verde indica Pubblicato, giallo In revisione, rosso Non approvato e arancione Pagamento da completare per eventuali bozze prioritarie precedenti. Il viola identifica un annuncio oscurato dall’amministrazione e la relativa nota. L’oscuramento è distinto dalla revisione: un annuncio può risultare approvato ma essere oscurato. Leggi sempre anche l’etichetta e l’eventuale motivazione.",
			},
			{
				value: "announcement-regional-publication",
				question: "Cosa succede se scelgo più regioni di ricerca?",
				answer: "La pubblicazione crea un annuncio separato per ciascuna regione selezionata. Prima dell’invio e nella conferma trovi un riepilogo unico con le zone di ricerca e il numero di annunci creati. Nella tua area personale puoi poi gestire i singoli annunci. La ricerca sponsor della Squadra prevede invece un solo annuncio.",
			},
			{
				value: "announcement-profile-update",
				question: "Posso aggiornare il profilo mentre pubblico un annuncio?",
				answer: "Sì. Nella fase Dati profilo vengono caricate le informazioni del sottoprofilo selezionato. Premi Sblocca campi per modificarle: le modifiche saranno salvate insieme all’invio finale dell’annuncio. Per aggiornarle senza pubblicare, usa Modifica nell’area personale.",
			},
			{
				value: "announcement-limits",
				question: "Quali limiti ci sono per la pubblicazione?",
				answer: "Per pubblicare dal tuo account devi avere un sottoprofilo attivo della tipologia scelta. Servizi e professionisti e Creators richiedono l’abilitazione admin e consentono pubblicazioni illimitate. Come ospite puoi pubblicare al massimo un annuncio ogni 24 ore, verificando l’indirizzo email con un codice monouso; i due profili riservati sono disponibili soltanto per account registrati abilitati.",
			},
			{
				value: "announcement-priority",
				question: "La pubblicazione è gratuita? Posso scegliere un annuncio prioritario?",
				answer: "La pubblicazione è gratuita. Al momento non è possibile acquistare nuovi annunci prioritari. Il pagamento resta disponibile soltanto per eventuali bozze prioritarie create prima della sospensione di questa opzione.",
			},
			{
				value: "announcement-edit",
				question: "Posso modificare un annuncio pubblicato?",
				answer: "No. Puoi nasconderlo temporaneamente oppure eliminarlo. Per cambiare titolo, proposta e recapiti devi pubblicare un nuovo annuncio. I dati del sottoprofilo autore mostrati nel dettaglio, come squadra, categoria e carriera, riflettono invece il profilo aggiornato.",
			},
			{
				value: "announcement-fresh-form",
				question: "Quali dati ritrovo quando creo un nuovo annuncio?",
				answer: "Se sei registrato, Dati profilo viene compilato con le informazioni salvate del sottoprofilo attivo selezionato. Titolo, dettagli e immagine di un annuncio precedente non vengono recuperati. Cambiare tipologia o sottotipologia scarta le modifiche non salvate della compilazione; passare fra le fasi dello stesso annuncio le conserva.",
			},
			{
				value: "announcement-visibility",
				question: "Cosa succede quando nascondo un annuncio?",
				answer: "L’annuncio resta nella tua area personale e viene escluso dalla bacheca e dalle ricerche. Nasconderlo tu stesso non equivale all’oscuramento amministrativo: il link resta consultabile secondo le regole di accesso e i tuoi recapiti restano privati. Puoi usare Mostra per renderlo nuovamente visibile se non è sospeso o oscurato; la presenza in bacheca richiede comunque l’approvazione e un annuncio non privato.",
			},
			{
				value: "announcement-admin-hidden",
				question: "Cosa significa Annuncio oscurato?",
				answer: "L’amministrazione ha oscurato l’annuncio oppure il sottoprofilo a cui appartiene. Il comando Mostra non è disponibile e l’annuncio non compare nelle ricerche pubbliche. Consulta l’eventuale nota di moderazione; per chiarimenti contatta lo staff dalla pagina Contatti. L’oscuramento di un sottoprofilo coinvolge anche i suoi annunci.",
			},
		],
	},
	{
		id: "discovery",
		title: "Ricerca e interazioni",
		description: "Trova opportunità, salva annunci e segui i profili che ti interessano.",
		items: [
			{
				value: "search-filters",
				question: "Come cerco annunci e profili adatti a me?",
				answer: "Apri Annunci o Profili e cerca per parole chiave. Il selettore Regioni permette di combinare più regioni italiane e l’opzione Estero, anche senza scegliere una tipologia o scegliendone più di una. Senza selezioni territoriali la ricerca comprende tutte le località. Il pulsante Filtri apre le opzioni specifiche quando selezioni una sola tipologia. Negli annunci Giocatore puoi filtrare anche per genere, categorie ricercate e intervallo di annate.",
			},
			{
				value: "saved-announcements",
				question: "Dove ritrovo gli annunci salvati?",
				answer: "Da un annuncio usa il pulsante per salvarlo. Lo ritroverai nella sezione Salvati dell’area personale, da cui puoi anche rimuoverlo dall’elenco. Salvare un annuncio non invia una candidatura o un messaggio all’autore.",
			},
			{
				value: "profile-followers",
				question: "Come seguo un profilo e dove vedo i follower?",
				answer: "Apri il dettaglio del sottoprofilo e premi Segui profilo. Se hai più sottoprofili disponibili, scegli con quale seguire; se ne hai uno solo, il Follow è immediato. Puoi effettuare al massimo 30 nuovi Follow al giorno per account e seguire ciascun sottoprofilo con una sola identità. Nella sezione Follower e seguiti puoi vedere chi ti segue, chi segui e con quale sottoprofilo, e interrompere il Follow quando vuoi.",
			},
			{
				value: "private-follower-count",
				question: "Perché non vedo il numero di follower?",
				answer: "Il conteggio pubblico dei follower non viene mostrato per i Giocatori. Negli altri dettagli profilo può comparire il totale dei follower del singolo sottoprofilo. Puoi consultare le tue relazioni dalla sezione Follower e seguiti dell’area personale.",
			},
			{
				value: "contacts-author",
				question: "Come contatto l’autore di un annuncio?",
				answer: "Quando disponibile, usa Mi candido dalla scheda in bacheca o Manifesta interesse nel dettaglio. I recapiti inseriti dall’autore per la pubblicazione restano privati. Se visiti senza accedere o l’autore ha pubblicato come ospite, usa Contatta nella scheda o Contatti per questo annuncio nel dettaglio per rivolgerti a Bacheca Dilettanti.",
			},
			{
				value: "author-profile",
				question: "Come apro il profilo dell’autore di un annuncio?",
				answer: "Nel dettaglio dell’annuncio, sotto Apri profilo, usa Apri scheda per vedere il sottoprofilo dell’autore. Per un annuncio pubblicato come ospite trovi Info autore. Per vedere i link Social nelle schede profilo devi accedere.",
			},
			{
				value: "interest-sharing",
				question: "Cosa condivido quando mi candido o manifesto interesse?",
				answer: "Scegli il sottoprofilo con cui presentarti. Se hai salvato dei recapiti per quel sottoprofilo, li trovi già compilati e puoi modificarli prima dell’invio. Il destinatario riceve i recapiti che confermi e l’eventuale messaggio, che può contenere fino a 300 caratteri.",
			},
			{
				value: "interest-history",
				question: "Dove trovo le candidature e le manifestazioni di interesse?",
				answer: "Nel tuo profilo apri Manifestazioni di interesse e scegli Ricevute o Inviate. Trovi i messaggi e i recapiti condivisi. Le notifiche relative a un interesse ricevuto aprono la scheda Ricevute.",
			},
			{
				value: "notification-center",
				question: "Dove trovo e filtro le notifiche?",
				answer: "Apri la campanella per vedere le ultime notifiche oppure Apri centro notifiche per consultare l’elenco. In alto puoi filtrare per tipologia tramite i pulsanti colorati, per esempio interessi, follower e nuovi annunci dei profili seguiti.",
			},
		],
	},
	{
		id: "account",
		title: "Account e assistenza",
		description: "Accesso, preferenze di comunicazione e richieste allo staff.",
		items: [
			{
				value: "password",
				question: "Come cambio la password?",
				answer: "Apri Impostazioni e richiedi il link di ripristino. Riceverai un’email all’indirizzo associato al tuo account.",
			},
			{
				value: "newsletter-preferences",
				question: "Come cambio la preferenza per newsletter e comunicazioni promozionali?",
				answer: "Apri Impostazioni e usa la spunta nella card Notizie e comunicazioni. La scelta è facoltativa e viene salvata quando la modifichi. Puoi attivarla o disattivarla in qualsiasi momento.",
			},
			{
				value: "browser-notifications",
				question: "Come abilito le notifiche del browser?",
				answer: "Usa Abilita notifiche browser nella card Notifiche del browser, nelle Impostazioni o nel Centro notifiche, e accetta il permesso richiesto dal browser. La preferenza vale per questo account su questo browser ed è distinta dalla newsletter. Gli avvisi riguardano le nuove notifiche mentre il sito rimane aperto, anche in una scheda in secondo piano; non vengono inviati a sito chiuso. Puoi disabilitarli dalla stessa card. Se il permesso è bloccato, modificalo nelle impostazioni del browser; se il browser non li supporta, puoi sempre usare il centro notifiche.",
			},
			{
				value: "profile-verification",
				question: "Cosa distingue Utente registrato da Profilo verificato ufficialmente?",
				answer: "Il badge Utente registrato indica che l’indirizzo email dell’account è stato verificato. La spunta blu indica invece la verifica ufficiale della singola tipologia di sottoprofilo, gestita dall’amministrazione: non si estende automaticamente agli altri sottoprofili e non si ottiene semplicemente registrandosi o completando i dati. Puoi vederla accanto alla tipologia nella sezione Il tuo profilo e nelle viste pubbliche.",
			},
			{
				value: "account-removal",
				question: "Come posso eliminare il mio account e i miei dati?",
				answer: (
					<>
						La cancellazione completa viene gestita dallo staff. Apri la <Link href="/contatti">pagina Contatti</Link> e scrivici tramite Instagram o WhatsApp: ti indicheremo i passaggi necessari per completare la richiesta.
					</>
				),
			},
			{
				value: "report-content",
				question: "Come segnalo un problema o un contenuto inappropriato?",
				answer: (
					<>
						Per un annuncio o un profilo usa Segnala nella pagina di dettaglio: puoi aggiungere una motivazione facoltativa e la segnalazione verrà valutata dal team. Per problemi tecnici scrivi a <a href={`mailto:${CONTACT_EMAIL}`}>{CONTACT_EMAIL}</a> oppure usa la <Link href="/contatti">pagina Contatti</Link>, indicando il link e una descrizione del problema.
					</>
				),
			},
		],
	},
] as const satisfies readonly FaqGroup[];

export function FaqSection() {
	return (
		<section aria-labelledby="faq-heading" className="grid gap-6">
			<div className="flex flex-col gap-1.5">
				<h3 id="faq-heading" className="text-xl font-semibold tracking-tight">Domande frequenti</h3>
				<p className="text-sm leading-6 text-muted-foreground">Le informazioni utili per gestire profili, annunci e richieste di assistenza.</p>
			</div>
			<div className="grid gap-4">
				{FAQ_GROUPS.map((group) => (
					<Card key={group.id} className="profile-dashboard-card profile-dashboard-faq-card lg:grid lg:grid-cols-[14rem_minmax(0,1fr)] lg:gap-0">
						<CardHeader className="gap-2">
							<CardTitle>{group.title}</CardTitle>
							<CardDescription>{group.description}</CardDescription>
						</CardHeader>
						<CardContent>
							<Accordion defaultValue={group.id === "profiles" ? [group.items[0].value] : []}>
								{group.items.map((item) => (
									<AccordionItem key={item.value} value={item.value}>
										<AccordionTrigger>{item.question}</AccordionTrigger>
										<AccordionContent className="text-muted-foreground">{item.answer}</AccordionContent>
									</AccordionItem>
								))}
							</Accordion>
						</CardContent>
					</Card>
				))}
			</div>
		</section>
	);
}

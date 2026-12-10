import {isSuspendedProfile, suspensionMessage} from "@/features/category-availability";
import Image from "next/image";
import Link from "next/link";
import {ArrowUpRightIcon, CheckCircle2Icon, CircleAlertIcon, CrownIcon, SparklesIcon} from "lucide-react";

import {ExternalNavigationProvider} from "@/components/navigation/ExternalNavigation";
import {buttonVariants} from "@/components/ui/button-variants";
import {Empty, EmptyDescription, EmptyHeader, EmptyMedia, EmptyTitle} from "@/components/ui/empty";
import AnnouncementCard from "@/features/annunci/components/cards/AnnouncementCard";
import {AnnouncementCardActionsProvider} from "@/features/annunci/components/cards/AnnouncementCardActions";
import AnnouncementPreviewCard from "@/features/pubblica-annuncio/components/AnnouncementPreviewCard";
import type {PublishConfirmationResult} from "@/features/pubblica-annuncio/server/confirmation";
import {cn} from "@/lib/utils";
import {formatPreviewStatus} from "./announcement-preview";

function MissingConfirmation({error}: {error: boolean}) {
	return (
		<Empty className="mx-auto max-w-3xl border bg-card py-16">
			<EmptyHeader>
				<EmptyMedia variant="icon"><CircleAlertIcon /></EmptyMedia>
				<EmptyTitle>{error ? "Conferma non disponibile" : "Annuncio non trovato"}</EmptyTitle>
				<EmptyDescription>
					{error
						? "Non è stato possibile caricare il riepilogo. Riprova tra poco."
						: "Il link non è valido oppure l’annuncio non appartiene alla sessione attiva."}
				</EmptyDescription>
			</EmptyHeader>
			<Link href="/il-tuo-profilo?sezione=annunci" className={buttonVariants({variant: "outline"})}>Apri i tuoi annunci</Link>
		</Empty>
	);
}

export default function ConfermaPubblicazione({result}: {result: PublishConfirmationResult}) {
	const suspended = result.status === "ok" && isSuspendedProfile(result.preview.profileType);
	const regionalAnnouncements = result.status === "ok" ? result.regionalAnnouncements ?? [] : [];
	const multipleAnnouncements = regionalAnnouncements.length > 1;
	const statusCounts = new Map<string, number>();
	for (const item of regionalAnnouncements) {
		const label = formatPreviewStatus(item.status ?? null) ?? "Stato non disponibile";
		statusCounts.set(label, (statusCounts.get(label) ?? 0) + 1);
	}
	return (
		<div className="min-h-screen bg-brand-paper py-12 font-home-body text-brand-ink sm:py-16">
			<div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
				{result.status !== "ok" ? <MissingConfirmation error={result.status === "error"} /> : (
					<>
						<section className="mx-auto max-w-3xl text-center">
							<div className={cn("mx-auto flex size-16 items-center justify-center rounded-full", result.awaitingPayment ? "bg-brand-indigo/10 text-brand-indigo" : "bg-emerald-100 text-emerald-700")}>
								{result.awaitingPayment ? <CrownIcon className="size-8" /> : <CheckCircle2Icon className="size-8" />}
							</div>
							<p className="mt-5 font-mono text-xs font-bold uppercase tracking-[0.18em] text-brand-indigo">{result.awaitingPayment ? "Bozza salvata" : "Invio completato"}</p>
							<h1 className="mt-5 font-home-display text-3xl uppercase tracking-tight sm:text-5xl">{suspended ? suspensionMessage : result.awaitingPayment ? "Completa il pagamento." : (result.regionalAnnouncements?.length ?? 0) > 1 ? "I tuoi annunci sono stati inviati." : "Il tuo annuncio è stato inviato."}</h1>
							<p className="mx-auto mt-4 max-w-2xl text-base leading-7 text-muted-foreground sm:text-lg">
								{result.awaitingPayment
									? "L’annuncio è consultabile tramite link, ma non compare nelle ricerche e non entra in revisione finché il pagamento non è confermato."
									: "Puoi controllare qui i dati salvati e lo stato dell’approvazione."}
							</p>
							<Link
								href={result.awaitingPayment ? `/pubblica-annuncio/pagamento?id=${encodeURIComponent(result.preview.id ?? "")}` : "/il-tuo-profilo?sezione=annunci"}
								className={cn(buttonVariants({size: "lg"}), "mt-7")}
							>
								{result.awaitingPayment ? "Vai al pagamento" : "Gestisci i tuoi annunci"} <ArrowUpRightIcon />
							</Link>
						</section>

						<section className="mx-auto mt-12 max-w-3xl" aria-label="Riepilogo annuncio">
							{multipleAnnouncements && <div className="mb-6 flex flex-col gap-2 text-sm">
								<p>Riepilogo di <strong>{regionalAnnouncements.length} annunci separati</strong>, uno per regione.</p>
								<p>Stato degli annunci: {[...statusCounts].map(([label, count]) => `${count} ${label.toLocaleLowerCase("it-IT")}`).join(" · ")}.</p>
							</div>}
							<ExternalNavigationProvider>
								<AnnouncementPreviewCard preview={multipleAnnouncements ? {...result.preview, status: null, statusInfo: null} : result.preview} />
							</ExternalNavigationProvider>
							{result.preview.id && <div className="mt-4 flex flex-col items-center gap-2">
								{multipleAnnouncements && <p className="text-center text-sm text-muted-foreground">
									{result.preview.statusInfo && <span className="mt-1 block">{result.preview.statusInfo}</span>}
								</p>}
							</div>}
						</section>

						<div className="mx-auto mt-12 flex max-w-4xl justify-center overflow-hidden rounded-xl border border-black/8 bg-white p-2">
							<Image src="/banner-pubblicita/placeholder.png" sizes="(min-width: 960px) 878px, (min-width: 640px) calc(100vw - 66px), calc(100vw - 50px)" width={384} height={108} alt="Spazio pubblicitario per sponsor" className="h-auto w-full object-contain" loading={"eager"} />
						</div>

						{result.suggestions.length > 0 && (
							<section className="mt-16" aria-labelledby="suggested-announcements-title">
								<div className="flex items-center gap-2">
									<SparklesIcon className="size-5 text-brand-indigo" />
									<h2 id="suggested-announcements-title" className="text-2xl font-semibold tracking-tight">Ti potrebbe interessare...</h2>
								</div>
								<AnnouncementCardActionsProvider ids={result.suggestions.map(item => item.id)}>
									<div className="mt-6 grid gap-5 md:grid-cols-3">
										{result.suggestions.map((announcement) => <AnnouncementCard key={announcement.id} announcement={announcement} />)}
									</div>
								</AnnouncementCardActionsProvider>
							</section>
						)}
					</>
				)}
			</div>
		</div>
	);
}

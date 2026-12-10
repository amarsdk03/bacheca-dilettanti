import {isSuspendedProfile, suspensionMessage} from "@/features/category-availability";
import {PROFESSIONAL_REGIONS_SUSPENDED_MESSAGE} from "@/features/profilo/professional-regions";
import {type CSSProperties, useState, useTransition} from "react";
import Link from "next/link";
import {
	ArrowRightIcon,
	EyeIcon,
	EyeOffIcon,
	FileTextIcon,
	InfoIcon,
	LoaderCircleIcon,
	MapPinIcon,
	PlusIcon,
	StarIcon,
	Trash2Icon,
	UserRoundIcon,
} from "lucide-react";
import {Alert, AlertDescription, AlertTitle} from "@/components/ui/alert";
import {
	AlertDialog,
	AlertDialogAction,
	AlertDialogCancel,
	AlertDialogContent,
	AlertDialogDescription,
	AlertDialogFooter,
	AlertDialogHeader,
	AlertDialogMedia,
	AlertDialogTitle,
	AlertDialogTrigger,
} from "@/components/ui/alert-dialog";
import {Badge} from "@/components/ui/badge";
import {Button} from "@/components/ui/button";
import AnnouncementViewLink from "@/features/annunci/AnnouncementViewLink";
import {isAnnouncementListed} from "@/features/annunci/announcement-visibility";
import {Card, CardContent, CardFooter, CardHeader, CardTitle} from "@/components/ui/card";
import {Empty, EmptyContent, EmptyDescription, EmptyHeader, EmptyMedia, EmptyTitle} from "@/components/ui/empty";
import {Separator} from "@/components/ui/separator";
import {toast} from "@/components/ui/toast";
import {ToggleGroup, ToggleGroupItem} from "@/components/ui/toggle-group";
import {announcementOption} from "@/features/annunci/announcement-model";
import {PROFILE_OPTIONS} from "@/features/profilo/profile-model";
import {getProfileAccent} from "@/features/profilo/ProfilePngIcon";
import {removeAnnouncement, setAnnouncementVisibility} from "@/features/profilo/server/actions";
import type {AnnouncementFilter, ManagedAnnouncement, ProfileMutationResult} from "@/features/profilo/types";

import {formatDate} from "./format-date";

function isAnnouncementFilter(value: string): value is AnnouncementFilter {
	return value === "all" || value === "visible" || value === "hidden";
}

function moderationLabel(value: string | null) {
	if (value === "in_attesa_pagamento") return "Pagamento da completare";
	if (value === "in_revisione") return "In revisione";
	if (value === "pubblicato") return "Pubblicato";
	if (value === "rifiutato") return "Non approvato";
	return value ? value.replaceAll("_", " ") : "Stato non disponibile";
}

function AnnouncementCard({announcement}: {
	announcement: ManagedAnnouncement;
}) {
	const accent = getProfileAccent(announcement.profileType);
	const profileOption = PROFILE_OPTIONS.find(({value}) => value === announcement.profileType);
	const TypeIcon = announcement.announcementType
		? announcementOption(announcement.announcementType).icon
		: profileOption?.icon ?? UserRoundIcon;
	const suspended = isSuspendedProfile(announcement.profileType);
	const isHidden = suspended || announcement.visibility === "hidden";
	const paymentPending = announcement.moderationStatus === "in_attesa_pagamento";
	const [removeOpen, setRemoveOpen] = useState(false);
	const [pendingAction, setPendingAction] = useState<"visibility" | "remove" | null>(null);
	const [pending, startTransition] = useTransition();

	const runMutation = (
		action: "visibility" | "remove",
		mutation: () => Promise<ProfileMutationResult>,
	) => {
		setPendingAction(action);
		startTransition(async () => {
			try {
				const result = await mutation();
				toast.add({
					title: result.status === "success"
						? action === "remove"
							? "Annuncio eliminato"
							: isHidden ? "Annuncio nuovamente visibile" : "Annuncio nascosto"
						: "Modifica non riuscita",
					description: result.message,
					type: result.status,
				});
				if (result.status === "success" && action === "remove") {
					setRemoveOpen(false);
				}
			} catch {
				toast.add({
					title: "Modifica non riuscita",
					description: "La richiesta non è stata completata. Riprova.",
					type: "error",
				});
			} finally {
				setPendingAction(null);
			}
		});
	};

	return (
		<Card className="profile-dashboard-card profile-dashboard-interactive-card" style={{"--profile-accent": accent} as CSSProperties}>
			<CardHeader>
				<div className="flex min-w-0 items-start gap-3">
					<span className="profile-dashboard-type-icon flex size-10 shrink-0 items-center justify-center rounded-xl">
						<TypeIcon className="size-5" aria-hidden="true" />
					</span>
					<div className="flex min-w-0 flex-1 flex-col gap-3">
						<div className="flex flex-wrap gap-1.5">
							<Badge variant="secondary" className="profile-dashboard-type-badge">{announcement.profileType === "squadra" ? "Squadra" : announcement.type}</Badge>
							{announcement.profileType !== "squadra" && <Badge variant="outline">{announcement.subtype}</Badge>}
							{announcement.regionSuspended && <Badge variant="outline">Sospeso</Badge>}
							{announcement.adminHidden && <Badge variant="outline" className="profile-moderation-status" data-moderation-status="oscurato"><EyeOffIcon data-icon="inline-start" aria-hidden="true" />Annuncio oscurato</Badge>}
							<Badge variant="outline" className="profile-moderation-status" data-moderation-status={announcement.moderationStatus ?? "unknown"}>{moderationLabel(announcement.moderationStatus)}</Badge>
							{announcement.level === "prioritario" && <Badge variant="secondary"><StarIcon data-icon="inline-start" aria-hidden="true" /> Prioritario</Badge>}
						</div>
						<CardTitle className={`wrap-anywhere${announcement.title.startsWith("Ricerca ") ? " uppercase" : ""}`}>{announcement.title}</CardTitle>
					</div>
				</div>
			</CardHeader>
			<CardContent className="grid gap-4">
				<p className="wrap-anywhere leading-6 text-muted-foreground">{announcement.description}</p>
				{announcement.regionSuspended && <Alert><InfoIcon aria-hidden="true" /><AlertDescription>{PROFESSIONAL_REGIONS_SUSPENDED_MESSAGE}</AlertDescription></Alert>}
				{announcement.moderationInfo && (
					<Alert className="profile-moderation-status" data-moderation-status={announcement.adminHidden ? "oscurato" : announcement.moderationStatus ?? "unknown"}>
						<InfoIcon aria-hidden="true" />
						<AlertTitle>Nota di moderazione</AlertTitle>
						<AlertDescription className="wrap-anywhere">{announcement.moderationInfo}</AlertDescription>
					</Alert>
				)}
				<Separator />
				<dl className="grid gap-4 sm:grid-cols-3">
					<div className="flex min-w-0 flex-col gap-1">
						<dt className="text-xs text-muted-foreground">Località</dt>
						<dd className="flex items-start gap-1.5 font-medium"><MapPinIcon className="mt-0.5 size-4 shrink-0 text-muted-foreground" aria-hidden="true" /><span className="wrap-anywhere">{announcement.location}</span></dd>
					</div>
					<div className="flex flex-col gap-1">
						<dt className="text-xs text-muted-foreground">Creato il</dt>
						<dd className="font-medium">{formatDate(announcement.createdAt)}</dd>
					</div>
					<div className="flex flex-col gap-1">
						<dt className="text-xs text-muted-foreground">Visibilità</dt>
						<dd className="flex items-center gap-1.5 font-medium">{isHidden ? <EyeOffIcon className="size-4 text-muted-foreground" aria-hidden="true" /> : <EyeIcon className="size-4 text-muted-foreground" aria-hidden="true" />}{announcement.adminHidden ? "Oscurato dall’amministrazione" : suspended ? "Categoria sospesa" : isHidden ? "Nascosto" : "Visibile"}</dd>
					</div>
				</dl>
			</CardContent>
			<CardFooter className="flex flex-wrap justify-end gap-2">
				{suspended ? <><span>{suspensionMessage}</span><Link href={`/pubblica-annuncio/conferma?id=${announcement.id}`}>Consulta annuncio</Link></> : <>
				{!announcement.regionSuspended && !announcement.adminHidden && <AnnouncementViewLink id={announcement.id} isListed={isAnnouncementListed(announcement.moderationStatus, isHidden, announcement.isPrivate)} />}
				{paymentPending ? (
					<Button render={<Link href={`/pubblica-annuncio/pagamento?id=${encodeURIComponent(announcement.id)}`} />} nativeButton={false} className="profile-dashboard-action" disabled={pending}>
						Completa pagamento
						<ArrowRightIcon data-icon="inline-end" className="profile-dashboard-action-arrow" aria-hidden="true" />
					</Button>
				) : (
					<Button
						type="button"
						variant="outline"
						onClick={() => runMutation("visibility", () => setAnnouncementVisibility(announcement.id, announcement.visibility === "visible"))}
						disabled={pending || announcement.regionSuspended || announcement.adminHidden}
					>
						{pending && pendingAction === "visibility"
							? <LoaderCircleIcon className="animate-spin" data-icon="inline-start" aria-hidden="true" />
							: isHidden ? <EyeIcon data-icon="inline-start" aria-hidden="true" /> : <EyeOffIcon data-icon="inline-start" aria-hidden="true" />}
						{isHidden ? "Mostra" : "Nascondi"}
					</Button>
				)}
				<AlertDialog open={removeOpen} onOpenChange={(open) => !pending && setRemoveOpen(open)}>
					<AlertDialogTrigger render={<Button type="button" variant="destructive" disabled={pending} />}>
						<Trash2Icon data-icon="inline-start" aria-hidden="true" /> Elimina
					</AlertDialogTrigger>
					<AlertDialogContent>
						<AlertDialogHeader>
							<AlertDialogMedia><Trash2Icon aria-hidden="true" /></AlertDialogMedia>
							<AlertDialogTitle>Eliminare definitivamente l’annuncio?</AlertDialogTitle>
							<AlertDialogDescription>
								“{announcement.title}” verrà eliminato definitivamente insieme ai suoi dettagli. Questa azione non può essere annullata.
								{announcement.level === "prioritario" && announcement.moderationStatus !== "pubblicato" && (
									<> Se il pagamento è già stato completato, il caso verrà registrato per il rimborso manuale.</>
								)}
							</AlertDialogDescription>
						</AlertDialogHeader>
						<AlertDialogFooter>
							<AlertDialogCancel disabled={pending}>Annulla</AlertDialogCancel>
							<AlertDialogAction
								variant="destructive"
								onClick={() => runMutation("remove", () => removeAnnouncement(announcement.id))}
								disabled={pending}
							>
								{pending && pendingAction === "remove" && (
									<LoaderCircleIcon className="animate-spin" aria-hidden="true" />
								)}
								Elimina annuncio
							</AlertDialogAction>
						</AlertDialogFooter>
					</AlertDialogContent>
				</AlertDialog>
			</>}
			</CardFooter>
		</Card>
	);
}

export function AnnouncementsSection({announcements}: {
	announcements: ManagedAnnouncement[];
}) {
	const [filter, setFilter] = useState<AnnouncementFilter>("all");
	const filteredAnnouncements = announcements.filter((announcement) => filter === "all" || announcement.visibility === filter);
	const counts = {
		all: announcements.length,
		visible: announcements.filter(({visibility}) => visibility === "visible").length,
		hidden: announcements.filter(({visibility}) => visibility === "hidden").length,
	};

	return (
		<section aria-labelledby="announcements-heading" className="grid gap-6">
			<div className="flex flex-col gap-1.5">
				<h2 id="announcements-heading" className="text-xl font-semibold tracking-tight">I tuoi annunci</h2>
				<p className="text-sm leading-6 text-muted-foreground">Controlla lo stato dei tuoi annunci, gestiscine la visibilità o eliminali. Per cambiare i contenuti, pubblica un nuovo annuncio.</p>
			</div>

			<ToggleGroup
				value={[filter]}
				onValueChange={(values) => {
					const nextValue = values.find((value) => value !== filter) ?? values[0];
					if (nextValue && isAnnouncementFilter(nextValue)) setFilter(nextValue);
				}}
				variant="outline"
				spacing={1}
				className="profile-dashboard-filters w-full justify-start overflow-x-auto p-1"
				aria-label="Filtra gli annunci"
			>
				<ToggleGroupItem value="all">Tutti <Badge variant="secondary">{counts.all}</Badge></ToggleGroupItem>
				<ToggleGroupItem value="visible">Visibili <Badge variant="secondary">{counts.visible}</Badge></ToggleGroupItem>
				<ToggleGroupItem value="hidden">Nascosti <Badge variant="secondary">{counts.hidden}</Badge></ToggleGroupItem>
			</ToggleGroup>

			{filteredAnnouncements.length > 0 ? (
				<div className="grid gap-4">
					{filteredAnnouncements.map((announcement) => (
						<AnnouncementCard key={announcement.id} announcement={announcement} />
					))}
				</div>
			) : (
				<Empty className="profile-dashboard-empty">
					<EmptyHeader>
						<EmptyMedia variant="icon"><FileTextIcon aria-hidden="true" /></EmptyMedia>
						<EmptyTitle>Nessun annuncio in questa vista</EmptyTitle>
						<EmptyDescription>{announcements.length ? "Prova un filtro diverso." : "Pubblica il tuo primo annuncio per iniziare."}</EmptyDescription>
					</EmptyHeader>
					{announcements.length === 0 && (
						<EmptyContent>
							<Button render={<Link href="/pubblica-annuncio" />} nativeButton={false}><PlusIcon aria-hidden="true" /> Pubblica annuncio</Button>
						</EmptyContent>
					)}
				</Empty>
			)}
		</section>
	);
}

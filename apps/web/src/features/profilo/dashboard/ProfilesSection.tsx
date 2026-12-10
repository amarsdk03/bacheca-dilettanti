import {isSuspendedProfile, suspensionMessage} from "@/features/category-availability";
import {PROFESSIONAL_REGIONS_SUSPENDED_MESSAGE} from "@/features/profilo/professional-regions";
import {type CSSProperties, useState, useTransition} from "react";
import Link from "next/link";
import {
	CheckIcon,
	EyeIcon,
	EyeOffIcon,
	InfoIcon,
	LoaderCircleIcon,
	LockIcon,
	PencilIcon,
	PlusIcon,
	StarIcon,
	Trash2Icon,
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
import {Button, buttonVariants} from "@/components/ui/button";
import {Tooltip, TooltipContent, TooltipTrigger} from "@/components/ui/tooltip";
import {Card, CardContent, CardFooter, CardHeader, CardTitle} from "@/components/ui/card";
import {Separator} from "@/components/ui/separator";
import {toast} from "@/components/ui/toast";
import {Progress, ProgressLabel, ProgressValue} from "@/components/ui/progress";
import {
	isComingSoonProfileType,
	isRestrictedProfileType,
	MAX_PROFILE_COUNT,
	PROFILE_OPTIONS,
	type ProfileDrafts,
	type ProfileLocations,
	type ProfileType,
} from "@/features/profilo/profile-model";
import {getProfileCompletion} from "@/features/profilo/profile-completion";
import ComingSoonBadge from "@/features/profilo/ComingSoonBadge";
import ProfilePngIcon, {getProfileAccent} from "@/features/profilo/ProfilePngIcon";
import ProfileImageEditor from "@/features/profilo/ProfileImageEditor";
import {OfficialVerificationIcon} from "@/features/profilo/ProfileVerificationStatus";
import {removeProfile, setPrimaryProfile} from "@/features/profilo/server/actions";
import type {ManagedProfile, ProfileDashboardData, ProfileMutationResult} from "@/features/profilo/types";

function ProfileCard({
	profile,
	drafts,
	locations,
	onEdit,
}: {
	profile: ManagedProfile;
	drafts: ProfileDrafts;
	locations: ProfileLocations;
	onEdit: () => void;
}) {
	const option = PROFILE_OPTIONS.find(({value}) => value === profile.type);
	const accent = getProfileAccent(profile.type);
	const profileCompletion = getProfileCompletion(profile.type, drafts, locations);
	const regionSuspended = profile.type === "servizi-consulenze" && locations[profile.type].length === 0;
	const [removeOpen, setRemoveOpen] = useState(false);
	const [pendingAction, setPendingAction] = useState<"primary" | "remove" | null>(null);
	const [pending, startTransition] = useTransition();

	const runMutation = (
		action: "primary" | "remove",
		mutation: () => Promise<ProfileMutationResult>,
	) => {
		setPendingAction(action);
		startTransition(async () => {
			try {
				const result = await mutation();
				toast.add({
					title: result.status === "success"
						? action === "primary" ? "Profilo principale aggiornato" : "Profilo rimosso"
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
		<Card className="profile-dashboard-card profile-dashboard-interactive-card profile-dashboard-subprofile-card h-full" style={{"--profile-accent": accent} as CSSProperties}>
			<CardHeader className="flex flex-wrap items-center justify-between gap-3">
				<div className="flex min-w-0 items-center gap-3">
					<ProfileImageEditor
						scope={profile.type}
						imageUrl={profile.imageUrl}
						hasCustomImage={profile.hasCustomImage}
						fallback={<ProfilePngIcon type={profile.type} color={accent} className="size-7" />}
						title={`Foto profilo ${option?.label ?? "sottoprofilo"}`}
						description="Puoi usare una foto dedicata o mostrare l’avatar predefinito solo per questo sottoprofilo."
						alt={`Foto del profilo ${option?.label ?? profile.type}`}
						avatarClassName="size-12"
					/>
					<div className="min-w-0">
						<CardTitle className="flex items-center gap-1.5 wrap-anywhere"><span>{option?.label}</span><OfficialVerificationIcon officialVerified={profile.officialVerified === true} /></CardTitle>
						{isRestrictedProfileType(profile.type) && <Badge variant="outline" className="mt-1">
                            <LockIcon /> Accesso limitato
						</Badge>}
					</div>
				</div>
				{
					profile.adminHidden ? <Badge variant="outline"><EyeOffIcon data-icon="inline-start" aria-hidden="true" /> Oscurato</Badge> : regionSuspended ? <Badge variant="outline"><EyeOffIcon data-icon="inline-start" aria-hidden="true" /> Sospeso</Badge> : profile.isPrimary ? (
						<Badge variant="secondary" className="profile-dashboard-type-badge"><StarIcon data-icon="inline-start" aria-hidden="true" /> Principale</Badge>
					) : (
						<Badge variant="outline"><CheckIcon data-icon="inline-start" aria-hidden="true" /> Attivo</Badge>
					)
				}
			</CardHeader>
			<CardContent className="flex flex-1 flex-col gap-5">
				{isSuspendedProfile(profile.type) && <p>{suspensionMessage}</p>}
				{regionSuspended && <Alert><InfoIcon aria-hidden="true" /><AlertDescription>{PROFESSIONAL_REGIONS_SUSPENDED_MESSAGE}</AlertDescription></Alert>}
        {profile.adminHidden && <Alert><InfoIcon aria-hidden="true" /><AlertDescription>Profilo e annunci di questa tipologia sono oscurati dall’amministrazione.</AlertDescription></Alert>}
				<p className="leading-6 text-muted-foreground">
					{option?.description}
				</p>
				<div className="mt-auto flex flex-col gap-2">
					<Progress value={profileCompletion.percentage} indicatorStyle={{backgroundColor: accent}}>
						<ProgressLabel>Completamento profilo</ProgressLabel>
						<ProgressValue />
					</Progress>
					<p className="text-xs leading-5 text-muted-foreground">
						{profileCompletion.percentage === 100
							? "Profilo completo: ben fatto!"
							: `${profileCompletion.completed} di ${profileCompletion.total} informazioni completate. Arricchisci il profilo per farti conoscere meglio.`}
					</p>
				</div>
			</CardContent>
			<CardFooter className="flex flex-wrap justify-between gap-2">
				<div>
					{!isSuspendedProfile(profile.type) && !profile.isPrimary && (
						<Button
							type="button"
							variant="outline"
							size="icon"
							onClick={() => runMutation("primary", () => setPrimaryProfile(profile.type))}
							disabled={pending}
							aria-label={`Imposta ${option?.label ?? profile.type} come profilo principale`}
							title="Imposta come principale"
						>
							{pending && pendingAction === "primary"
								? <LoaderCircleIcon className="animate-spin" data-icon="inline-start" aria-hidden="true" />
								: <StarIcon data-icon="inline-start" aria-hidden="true" />}
						</Button>
					)}
				</div>
				<div className="flex flex-wrap justify-end gap-2">
					{!isSuspendedProfile(profile.type) && !regionSuspended && !profile.adminHidden && <Tooltip>
						<TooltipTrigger render={<Link
							href={`/dettagli-profilo?${new URLSearchParams({id: profile.profileId, type: profile.type})}`}
							target="_blank"
							rel="noopener noreferrer"
							className={buttonVariants({variant: "outline", size: "icon"})}
							aria-label={`Visualizza il profilo ${option?.label ?? profile.type} (si apre in una nuova scheda)`}
						/>}>
							<EyeIcon aria-hidden="true" />
						</TooltipTrigger>
						<TooltipContent>Visualizza profilo</TooltipContent>
					</Tooltip>}
					<Button type="button" variant="outline" onClick={onEdit} disabled={pending} aria-label={`${isSuspendedProfile(profile.type) ? "Consulta" : "Aggiorna"} il profilo ${option?.label ?? profile.type}`}>
						<PencilIcon data-icon="inline-start" aria-hidden="true" /> {isSuspendedProfile(profile.type) ? "Consulta" : "Aggiorna"}
					</Button>
					<AlertDialog open={removeOpen} onOpenChange={(open) => !pending && setRemoveOpen(open)}>
						<AlertDialogTrigger render={<Button type="button" variant="destructive" size="icon" disabled={pending || isSuspendedProfile(profile.type)} />} aria-label={`Rimuovi il profilo ${option?.label ?? profile.type}`} title="Rimuovi sottoprofilo">
							<Trash2Icon data-icon="inline-start" aria-hidden="true" />
						</AlertDialogTrigger>
						<AlertDialogContent>
							<AlertDialogHeader>
								<AlertDialogMedia><Trash2Icon aria-hidden="true" /></AlertDialogMedia>
								<AlertDialogTitle>Rimuovere questo sottoprofilo?</AlertDialogTitle>
								<AlertDialogDescription>
									Gli annunci pubblicati resteranno disponibili. <br />
									Se questo è il profilo principale, il prossimo sottoprofilo attivo verrà promosso
									automaticamente.
									{isRestrictedProfileType(profile.type) && (
										<>
											<br />
											<br />
											<span className={"font-medium"}>
												<span className={"font-semibold text-red-900"}>Attenzione:</span> per ricreare questo sottoprofilo servirà una nuova
												abilitazione da parte dell’admin!
											</span>
										</>
									)}
								</AlertDialogDescription>
							</AlertDialogHeader>
							<AlertDialogFooter>
								<AlertDialogCancel disabled={pending}>Annulla</AlertDialogCancel>
								<AlertDialogAction
									variant="destructive"
									onClick={() => runMutation("remove", () => removeProfile(profile.type))}
									disabled={pending}
								>
									{pending && pendingAction === "remove" && (
										<LoaderCircleIcon className="animate-spin" data-icon="inline-start" aria-hidden="true" />
									)}
									Rimuovi profilo
								</AlertDialogAction>
							</AlertDialogFooter>
						</AlertDialogContent>
					</AlertDialog>
				</div>
			</CardFooter>
		</Card>
	);
}

function InactiveProfileCard({
	type,
	disabled,
	authorized,
	reminder,
	onEnable,
}: {
	type: ProfileType;
	disabled: boolean;
	authorized: boolean;
	reminder: boolean;
	onEnable: () => void;
}) {
	const option = PROFILE_OPTIONS.find(({value}) => value === type);
	if (!option) return null;

	const accent = getProfileAccent(type);
	const restricted = isRestrictedProfileType(type);
	const comingSoon = !restricted && isComingSoonProfileType(type);

	return (
		<Card size="sm" className="profile-dashboard-card profile-dashboard-interactive-card profile-dashboard-available-card profile-dashboard-subprofile-card h-full" style={{"--profile-accent": accent} as CSSProperties} data-limit-reached={disabled || comingSoon || (restricted && !authorized) || undefined}>
			<CardHeader>
				<div className="flex min-w-0 items-center gap-3">
					<div className="profile-dashboard-type-icon flex size-10 shrink-0 items-center justify-center rounded-xl">
						<ProfilePngIcon type={type} color={accent} className="size-6" />
					</div>
					<div className="min-w-0">
						<CardTitle className="wrap-anywhere">{option.label}</CardTitle>
					</div>
				</div>
			</CardHeader>
			<CardContent>
				<p className="leading-6 text-muted-foreground">{option.description}</p>
			</CardContent>
			<CardFooter className="mt-auto flex-wrap justify-between gap-2">
				{restricted ? <Badge variant="outline"><LockIcon /> Accesso limitato</Badge> : comingSoon ? <ComingSoonBadge /> : <Badge variant={reminder ? "secondary" : "outline"}>{reminder ? "Da completare" : "Non attivo"}</Badge>}
				{!comingSoon && (!restricted || authorized) && (
					<Button type="button" variant="outline" size="sm" onClick={onEnable} disabled={disabled} aria-label={`${restricted || reminder ? "Completa" : "Abilita"} il profilo ${option.label}`}>
						<PlusIcon data-icon="inline-start" aria-hidden="true" />
						{restricted || reminder ? "Completa profilo" : "Abilita"}
					</Button>
				)}
			</CardFooter>
		</Card>
	);
}

export function ProfilesSection({
	profiles,
	profileReminders,
	restrictedProfileAccess,
	drafts,
	locations,
	onEnable,
	onEdit,
}: {
	profiles: ManagedProfile[];
	profileReminders: ProfileType[];
	restrictedProfileAccess: ProfileDashboardData["restrictedProfileAccess"];
	drafts: ProfileDrafts;
	locations: ProfileLocations;
	onEnable: (type: ProfileType) => void;
	onEdit: (type: ProfileType) => void;
}) {
	const ordinaryCount = profiles.filter(({type}) => !isRestrictedProfileType(type)).length;
	const limitReached = ordinaryCount >= MAX_PROFILE_COUNT;
	const availableProfiles = PROFILE_OPTIONS
		.filter(({value}) => !isSuspendedProfile(value) && !profiles.some(({type}) => type === value))
		.sort((a, b) => Number(profileReminders.includes(b.value)) - Number(profileReminders.includes(a.value)));

	return (
		<div className="grid gap-8">
			<section aria-labelledby="profiles-heading" className="grid gap-5">
				<div className="flex flex-col gap-1.5">
					<div className="flex items-center gap-2">
						<h2 id="profiles-heading" className="text-xl font-semibold tracking-tight">Sottoprofili attivi</h2>
						<Badge variant="secondary">{ordinaryCount}/{MAX_PROFILE_COUNT} ordinari</Badge>
						{profiles.some(({type}) => isRestrictedProfileType(type)) && <Badge variant="outline">{profiles.filter(({type}) => isRestrictedProfileType(type)).length} riservati</Badge>}
					</div>
					<p className="text-sm leading-6 text-muted-foreground">Le identità con cui ti presenti su Bacheca. Aggiorna le informazioni e scegli il tuo profilo principale.</p>
				</div>

				<div className="grid gap-4 md:grid-cols-2">
					{profiles.map((profile) => (
						<ProfileCard
							key={profile.type}
							profile={profile}
							drafts={drafts}
							locations={locations}
							onEdit={() => onEdit(profile.type)}
						/>
					))}
				</div>
			</section>
			<Separator />

			<section aria-labelledby="available-profiles-heading" className="grid gap-5">
				<div className="flex flex-col gap-1.5">
					<h2 id="available-profiles-heading" className="text-xl font-semibold tracking-tight">Altri sottoprofili</h2>
					<p className="text-sm leading-6 text-muted-foreground">Aggiungi fino a {MAX_PROFILE_COUNT} sottoprofili ordinari. Servizi e professionisti e Creators richiedono l’abilitazione dell’admin.</p>
				</div>

				{limitReached && PROFILE_OPTIONS.some(({value}) => !isSuspendedProfile(value) && !isRestrictedProfileType(value) && !profiles.some(({type}) => type === value)) && (
					<Alert>
						<InfoIcon aria-hidden="true" />
						<AlertTitle>Hai raggiunto il limite di sottoprofili</AlertTitle>
						<AlertDescription>Rimuovine uno per configurare una nuova tipologia.</AlertDescription>
					</Alert>
				)}

				<div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
					{availableProfiles.map(({value}) => (
							<InactiveProfileCard
								key={value}
								type={value}
								reminder={profileReminders.includes(value)}
								authorized={restrictedProfileAccess.includes(value as "servizi-consulenze" | "creators")}
								disabled={limitReached && !isRestrictedProfileType(value)}
							onEnable={() => onEnable(value)}
						/>
					))}
				</div>
			</section>
		</div>
	);
}

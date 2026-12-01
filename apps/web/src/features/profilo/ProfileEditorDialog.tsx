"use client";

import {isSuspendedProfile, suspensionMessage} from "@/features/category-availability";
import {
	PROFESSIONAL_REGIONS_EMPTY_MESSAGE,
	PROFESSIONAL_REGIONS_ERROR,
	professionalLocationsAllowed
} from "@/features/profilo/professional-regions";
import {useRef, useState, useTransition} from "react";
import {CirclePlusIcon, LoaderCircleIcon, PencilIcon,} from "lucide-react";

import {Alert, AlertDescription, AlertTitle} from "@/components/ui/alert";
import {
	AlertDialog,
	AlertDialogCancel,
	AlertDialogContent,
	AlertDialogDescription,
	AlertDialogFooter,
	AlertDialogHeader,
	AlertDialogTitle,
} from "@/components/ui/alert-dialog";
import {Button} from "@/components/ui/button";
import {ScrollArea} from "@/components/ui/scroll-area";
import {toast} from "@/components/ui/toast";
import ProfileDetailsForm from "@/features/profilo/ProfileDetailsForm";
import {getProfileRequiredFieldErrors} from "@/features/profilo/profile-required-fields";
import {
	createProfileDrafts,
	createProfileLocations,
	PROFILE_OPTIONS,
	type ProfileDrafts,
	type ProfileLocationDraft,
	type ProfileLocations,
	type ProfileType,
} from "@/features/profilo/profile-model";
import {
	createProfileSocialLinks,
	type ProfileSocialLinksByType,
	type ProfileSocialPlatform,
} from "@/features/profilo/profile-social-links";
import type {ProfileEditorSavePayload, ProfileMutationResult,} from "@/features/profilo/types";
import TeamSponsorFields, {sponsorDraftError, type TeamSponsorDraft} from "./TeamSponsorFields";
import {sponsorLink, TEAM_SPONSOR_BUCKET, type TeamSponsorSave, type TeamSponsorSnapshot} from "./team-sponsors";
import {prepareTeamSponsorUpload} from "./server/team-sponsor-actions";
import {createClient} from "@/lib/supabase/client";

interface ProfileEditorDialogProps {
	mode: "add" | "edit";
	professionalRegions: readonly string[];
	profileType: ProfileType;
	drafts: ProfileDrafts;
	locations: ProfileLocations;
	socialLinks: ProfileSocialLinksByType;
	profileId?: string;
	teamSponsors?: TeamSponsorSnapshot | null;
	onClose: () => void;
	onSave: (payload: ProfileEditorSavePayload) => Promise<ProfileMutationResult>;
}

export default function ProfileEditorDialog({
	mode,
	professionalRegions,
	profileType,
	drafts,
	locations,
	socialLinks,
	profileId,
	teamSponsors,
	onClose,
	onSave,
}: ProfileEditorDialogProps) {
	const [workingDrafts, setWorkingDrafts] = useState<ProfileDrafts>(() => mode === "add" ? createProfileDrafts() : structuredClone(drafts));
	const [workingLocations, setWorkingLocations] = useState<ProfileLocations>(() => mode === "add" ? createProfileLocations() : ({...structuredClone(locations), "servizi-consulenze": locations["servizi-consulenze"].filter(({regione}) => professionalRegions.includes(regione))}));
	const [workingSocialLinks, setWorkingSocialLinks] = useState<ProfileSocialLinksByType>(() => mode === "add" ? createProfileSocialLinks() : structuredClone(socialLinks));
	const [sponsors, setSponsors] = useState<TeamSponsorDraft[]>(() => mode === "add" ? [] : (teamSponsors?.items ?? []).map(item => ({
		id: item.id, name: item.name, link: item.link ?? "", imageId: item.imageId, file: null,
	})));
	const staged = useRef(new Map<string, {file: File; id: string}>());
	const attempt = useRef<{payload: string; operationId: string} | null>(null);
	const editSponsors = profileType === "squadra" && (mode === "add" || Boolean(teamSponsors));
	const [errorMessage, setErrorMessage] = useState<string | null>(null);
	const [showValidationErrors, setShowValidationErrors] = useState(false);
	const [pending, startTransition] = useTransition();
	const readOnly = isSuspendedProfile(profileType);
	const selectedOption = PROFILE_OPTIONS.find(({value}) => value === profileType);
	const requiredFieldErrors = getProfileRequiredFieldErrors(
		profileType,
		workingDrafts[profileType],
		workingLocations[profileType],
	);

	if (profileType === "servizi-consulenze" && !professionalLocationsAllowed(workingLocations[profileType], professionalRegions)) {
		requiredFieldErrors.locations = professionalRegions.length === 0 ? PROFESSIONAL_REGIONS_EMPTY_MESSAGE : PROFESSIONAL_REGIONS_ERROR;
	}

	const updateProfileDraft = <
		Type extends ProfileType,
		FieldName extends keyof ProfileDrafts[Type],
	>(type: Type, field: FieldName, value: ProfileDrafts[Type][FieldName]) => {
		setWorkingDrafts((previous) => ({
			...previous,
			[type]: {...previous[type], [field]: value},
		}) as ProfileDrafts);
		setErrorMessage(null);
	};

	const updateProfileLocations = (type: ProfileType, value: ProfileLocationDraft[]) => {
		setWorkingLocations((previous) => ({...previous, [type]: value}));
		setErrorMessage(null);
	};

	const updateProfileSocialLinks = (platform: ProfileSocialPlatform, value: string) => {
		setWorkingSocialLinks((previous) => ({
			...previous,
			[profileType]: {...previous[profileType], [platform]: value},
		}));
	};

	async function uploadSponsor(item: TeamSponsorDraft) {
		if (!item.file && item.imageId) return item.imageId;
		if (!item.file) throw new Error("Seleziona un’immagine per lo sponsor.");
		const prior = staged.current.get(item.id);
		if (prior?.file === item.file) return prior.id;
		const reservation = await prepareTeamSponsorUpload(item.file.type);
		if (!reservation) throw new Error("Non è stato possibile preparare il caricamento. Riprova.");
		const {error} = await createClient().storage.from(TEAM_SPONSOR_BUCKET).uploadToSignedUrl(
			reservation.id, reservation.token, item.file, {contentType: item.file.type},
		);
		if (error) throw new Error("Non è stato possibile caricare l’immagine. Riprova.");
		staged.current.set(item.id, {file: item.file, id: reservation.id});
		return reservation.id;
	}

	const handleSave = () => {
		setErrorMessage(null);
		setShowValidationErrors(true);
		const firstError = Object.values(requiredFieldErrors)[0] ?? (editSponsors ? sponsors.map(sponsorDraftError).find(Boolean) : null);
		if (firstError) {
			setErrorMessage(firstError);
			return;
		}
		startTransition(async () => {
			let result: ProfileMutationResult;
			try {
				const payload: ProfileEditorSavePayload = {
					type: profileType,
					draft: workingDrafts[profileType],
					locations: workingLocations[profileType],
					socialLinks: workingSocialLinks[profileType],
				};
				if (editSponsors) {
					const items: TeamSponsorSave["items"] = [];
					for (const item of sponsors) {
						items.push({id: item.id, name: item.name.trim(), link: sponsorLink(item.link) ?? null, imageId: await uploadSponsor(item)});
					}
					const team = {teamId: mode === "add" ? null : teamSponsors?.teamId ?? null,
						revision: mode === "add" ? null : teamSponsors?.revision ?? null, items};
					const key = JSON.stringify({payload, team});
					if (attempt.current?.payload !== key) attempt.current = {payload: key, operationId: crypto.randomUUID()};
					payload.sponsors = {...team, operationId: attempt.current.operationId};
				}
				result = await onSave(payload);
			} catch (error) {
				setErrorMessage(error instanceof Error && error.message.startsWith("Non è stato possibile")
					? error.message : "La richiesta non è stata completata. Riprova.");
				return;
			}

			if (result.status === "error") {
				setErrorMessage(result.message);
				return;
			}

			toast.add({
				title: mode === "add" ? "Profilo aggiunto" : "Profilo aggiornato",
				description: result.message,
				type: "success",
			});
			onClose();
		});
	};

	return (
		<AlertDialog open onOpenChange={(open) => !open && !pending && onClose()}>
			<AlertDialogContent
				size="lg"
				className="max-h-[min(92vh,56rem)] grid-rows-[auto_minmax(0,1fr)_auto] gap-0 overflow-hidden p-0"
				aria-describedby="profile-editor-description"
			>
				<AlertDialogHeader className="place-items-start border-b px-5 py-4 text-left sm:px-6">
					<AlertDialogTitle className="flex items-center gap-2 text-lg">
						{mode === "add"
							? <CirclePlusIcon aria-hidden="true" />
							: <PencilIcon aria-hidden="true" />}
						{mode === "add"
							? `Abilita ${selectedOption?.label ?? "profilo"}`
							: `${readOnly ? "Consulta" : "Aggiorna"} ${selectedOption?.label ?? "profilo"}`}
					</AlertDialogTitle>
					<AlertDialogDescription id="profile-editor-description">
						{readOnly ? suspensionMessage : "Compila i campi obbligatori e gli altri dati che vuoi mostrare. Il salvataggio aggiorna subito il tuo profilo."}
					</AlertDialogDescription>
				</AlertDialogHeader>

				<ScrollArea className="min-h-0">
					<div className="grid gap-5 px-5 py-5 sm:px-6">
						{errorMessage && (
							<Alert variant="destructive" aria-live="polite">
								<AlertTitle>Salvataggio non riuscito</AlertTitle>
								<AlertDescription>{errorMessage}</AlertDescription>
							</Alert>
						)}
						<fieldset disabled={readOnly || pending} className="grid gap-6">
							<ProfileDetailsForm
								key={profileType}
								type={profileType}
								professionalRegions={professionalRegions}
								drafts={workingDrafts}
								locations={workingLocations}
								onChange={updateProfileDraft}
								onLocationsChange={updateProfileLocations}
								socialLinks={workingSocialLinks[profileType]}
								onSocialLinksChange={updateProfileSocialLinks}
								errors={showValidationErrors ? requiredFieldErrors : {}}
							/>
							{editSponsors && <TeamSponsorFields profileId={profileId} items={sponsors}
								onChange={items => {setSponsors(items); setErrorMessage(null);}} showErrors={showValidationErrors} />}
							{profileType === "squadra" && !editSponsors && <p role="status">Sponsor e partner non disponibili. Riapri l’editor per riprovare.</p>}
						</fieldset>
					</div>
				</ScrollArea>

				<AlertDialogFooter className="mx-0 mb-0 rounded-b-xl px-5 py-4 sm:px-6">
					<AlertDialogCancel disabled={pending}>{readOnly ? "Chiudi" : "Annulla"}</AlertDialogCancel>
					{!readOnly && <Button type="button" onClick={handleSave} disabled={pending || (profileType === "servizi-consulenze" && professionalRegions.length === 0)}>
						{pending && <LoaderCircleIcon className="animate-spin" data-icon="inline-start" aria-hidden="true" />}
						{pending
							? "Salvataggio…"
							: mode === "add"
								? "Abilita profilo"
								: "Salva modifiche"}
					</Button>}
				</AlertDialogFooter>
			</AlertDialogContent>
		</AlertDialog>
	);
}

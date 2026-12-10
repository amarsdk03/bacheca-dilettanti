"use server";

import {isSuspendedProfile, availableAnnouncementTypes, suspensionMessage} from "@/features/category-availability";
import "server-only";

import {revalidatePath} from "next/cache";
import {changeProfileImage, cleanupProfileImages} from "./profile-image-mutations";

import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import {
	PROFESSIONAL_REGIONS_EMPTY_MESSAGE,
	PROFESSIONAL_REGIONS_ERROR,
	PROFESSIONAL_REGIONS_SUSPENDED_MESSAGE,
	professionalLocationsAllowed
} from "@/features/profilo/professional-regions";
import {profileFieldsDatabaseErrorMessage} from "@/features/profilo/profile-required-fields";
import {
	isComingSoonProfileType,
	isProfileType,
	isRestrictedProfileType,
	type ProfileType,
} from "@/features/profilo/profile-model";
import {
	isProfileImageScope,
	type ProfileImageScope,
} from "@/features/profilo/profile-image";
import {optimizeProfileImage} from "@/features/profilo/server/profile-image-processing";
import type {
	ProfileEditorSavePayload,
	ProfileImageMutationResult,
	ProfileMutationResult,
} from "@/features/profilo/types";
import {parseProfileEditorPayload, RegistrationPayloadError,} from "@/features/registrati/server/registration";
import {createAdminClient} from "@/lib/supabase/admin";
import {createClient} from "@/lib/supabase/server";
import type {Json} from "@/server/supabase";
import {validAnnouncementKey} from "@bacheca/announcements/features/pubblica-annuncio/server/media-validation";
import {removeUnreferencedAnnouncementImages} from "@/features/pubblica-annuncio/server/image-cleanup";
import {parseTeamSponsorSave} from "@/features/profilo/team-sponsors";
import {cleanupTeamSponsorImages, verifyTeamSponsorImages} from "@/features/profilo/server/team-sponsors";

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const PROFILE_TABLE_BY_TYPE = {
	giocatore: "profilo_giocatore",
	squadra: "profilo_squadra",
	"staff-sportivo": "profilo_staff_sportivo",
	"servizi-consulenze": "profilo_servizi_consulenze",
	arbitro: "profilo_arbitro",
	creators: "profilo_creator",
	"torneo-evento": "profilo_torneo_evento",
	"campi-impianti-sportivi": "profilo_campi_impianti",
} as const satisfies Record<ProfileType, string>;

function revalidateProfileImages() {
	revalidatePath("/il-tuo-profilo");
	revalidatePath("/profili");
	revalidatePath("/annunci");
	revalidatePath("/dettagli-profilo");
}

async function ownedBaseProfile() {
	const account = await getAuthenticatedViewer();
	if (!account?.utenteId) return null;

	const admin = createAdminClient();
	const {data, error} = await admin
		.from("profilo")
		.select("uuid, link_foto_profilo")
		.eq("uuid_utente", account.utenteId)
		.eq("nascosto", false)
		.maybeSingle();
	if (error) throw error;
	return data ? {account, admin, profile: data} : null;
}

async function assertActiveImageScope(
	admin: ReturnType<typeof createAdminClient>,
	profileId: string,
	scope: ProfileImageScope,
) {
	if (scope === "main") return true;
	const {data, error} = await admin
		.from(PROFILE_TABLE_BY_TYPE[scope])
		.select("id")
		.eq("uuid_profilo", profileId)
		.eq("nascosto", false)
		.maybeSingle();
	if (error) throw error;
	return Boolean(data);
}

function imageErrorMessage(error: unknown) {
	if (error instanceof Error && error.message === "PROFILE_IMAGE_TOO_LARGE") {
		return "L’immagine ottimizzata supera il limite consentito. Scegli una foto diversa.";
	}
	if (error instanceof Error && error.message === "INVALID_PROFILE_IMAGE") {
		return "Seleziona un’immagine JPEG, PNG o WebP valida fino a 5 MB e 40 megapixel.";
	}
	return "Non è stato possibile aggiornare la foto. Riprova.";
}

function profileRpcErrorMessage(message: string) {
	if (message.includes("TEAM_SPONSOR_CONFLICT")) return "Gli sponsor sono cambiati. Chiudi l’editor e riapri il profilo per caricare i dati aggiornati.";
	if (message.includes("INVALID_TEAM_SPONSOR_IMAGE")) return "Una delle immagini non è valida o il caricamento è scaduto. Selezionala di nuovo.";
	if (message.includes("INVALID_TEAM_SPONSORS")) return "Controlla i dati degli sponsor e riprova.";
	if (message.includes("TEAM_SPONSOR_NOT_AVAILABLE")) return "La squadra non è disponibile per modificare gli sponsor.";
	const fieldError = profileFieldsDatabaseErrorMessage(message);
	if (fieldError) return fieldError;
	if (message.includes("PROFILE_ACCESS_DENIED")) {
		return "Questo sottoprofilo richiede l’abilitazione dell’admin.";
	}
	if (message.includes("CURRENT_TEAM_UNAVAILABLE")) return "La squadra selezionata non è più disponibile. Cercala nuovamente o inseriscila come testo.";
	if (message.includes("CURRENT_TOURNAMENT_UNAVAILABLE")) return "Il torneo selezionato non è più disponibile. Cercalo nuovamente o inseriscilo come testo.";
	if (message.includes("PROFILE_REQUIRED_FIELDS_MISSING")) {
		return "Completa i campi obbligatori del sottoprofilo e riprova.";
	}
	if (message.includes("PROFILE_LIMIT_REACHED")) {
		return "Hai già raggiunto il limite massimo di cinque sottoprofili.";
	}
	if (message.includes("PROFILE_TYPE_UNAVAILABLE")) {
		return "Questa tipologia non può essere abilitata al momento.";
	}
	if (message.includes("LAST_PROFILE_REQUIRED")) {
		return "Deve rimanere attivo almeno un sottoprofilo.";
	}
	if (message.includes("PROFILE_NOT_FOUND")) {
		return "Il sottoprofilo richiesto non è più disponibile.";
	}
	if (message.includes("BASE_PROFILE_NOT_FOUND")) {
		return "Il profilo principale dell’account non è disponibile.";
	}
	if (message.includes("INVALID_PROFILE_SOCIAL_LINKS")) {
		return "Controlla i link social inseriti e riprova.";
	}

	console.log("Errore: ", message);
	return "Non è stato possibile aggiornare il profilo. Riprova.";
}

async function authenticatedUserId() {
	return (await getAuthenticatedViewer())?.authUserId ?? null;
}

function profileTypeFromUnknown(value: unknown): ProfileType | null {
	return typeof value === "string" && isProfileType(value) ? value : null;
}

export async function saveProfileImage(
	rawScope: unknown,
	formData: FormData,
): Promise<ProfileImageMutationResult> {
	if (isSuspendedProfile(rawScope)) return {status: "error", message: suspensionMessage};
	if (!isProfileImageScope(rawScope)) {
		return {status: "error", message: "La tipologia di profilo non è valida."};
	}
	if (!(formData instanceof FormData)) {
		return {status: "error", message: "Seleziona una foto da caricare."};
	}
	const file = formData.get("image");
	if (!(file instanceof File)) {
		return {status: "error", message: "Seleziona una foto da caricare."};
	}

	try {
		const owned = await ownedBaseProfile();
		if (!owned) return {status: "error", message: "La sessione non è più valida. Accedi di nuovo."};
		const {admin, profile} = owned;
		if (!await assertActiveImageScope(admin, profile.uuid, rawScope)) {
			return {status: "error", message: "Il sottoprofilo selezionato non è più disponibile."};
		}

		const bytes = await optimizeProfileImage(file);
		const imageUrl = await changeProfileImage(admin, owned.account.authUserId, profile.uuid, rawScope, bytes);
		revalidateProfileImages();
		return {status: "success", message: "La foto profilo è stata aggiornata.", imageUrl};
	} catch (error) {
		console.error("[profile-images] Upload failed", {cause: error instanceof Error ? error.message : "unknown"});
		return {status: "error", message: imageErrorMessage(error)};
	}
}

export async function removeProfileImage(
	rawScope: unknown,
): Promise<ProfileImageMutationResult> {
	if (isSuspendedProfile(rawScope)) return {status: "error", message: suspensionMessage};
	if (!isProfileImageScope(rawScope)) {
		return {status: "error", message: "La tipologia di profilo non è valida."};
	}

	try {
		const owned = await ownedBaseProfile();
		if (!owned) return {status: "error", message: "La sessione non è più valida. Accedi di nuovo."};
		const {admin, profile} = owned;
		if (!await assertActiveImageScope(admin, profile.uuid, rawScope)) {
			return {status: "error", message: "Il sottoprofilo selezionato non è più disponibile."};
		}

		await changeProfileImage(admin, owned.account.authUserId, profile.uuid, rawScope, null);
		revalidateProfileImages();
		return {
			status: "success",
			message: rawScope === "main" ? "La foto profilo è stata rimossa." : "Il sottoprofilo ora mostra l’avatar predefinito.",
			imageUrl: null,
		};
	} catch (error) {
		console.error("[profile-images] Removal failed", {cause: error instanceof Error ? error.message : "unknown"});
		return {status: "error", message: "Non è stato possibile rimuovere la foto. Riprova."};
	}
}

export async function saveProfile(
	payload: ProfileEditorSavePayload,
): Promise<ProfileMutationResult> {
	const account = await getAuthenticatedViewer();
	if (!account?.utenteId) {
		return {status: "error", message: "La sessione non è più valida. Accedi di nuovo."};
	}
	const userId = account.authUserId;

	let normalized;
	const rawSponsors = payload?.sponsors;
	const sponsors = rawSponsors === undefined ? null : parseTeamSponsorSave(rawSponsors);
	if (rawSponsors !== undefined && (!sponsors || payload.type !== "squadra")) {
		return {status: "error", message: "Controlla i dati degli sponsor e riprova."};
	}
	try {
		const profilePayload = rawSponsors === undefined ? payload : {
			type: payload.type, draft: payload.draft, locations: payload.locations, socialLinks: payload.socialLinks,
		};
		normalized = parseProfileEditorPayload(profilePayload);
		if (isSuspendedProfile(normalized.type)) return {status: "error", message: suspensionMessage};
	} catch (error) {
		if (error instanceof RegistrationPayloadError) {
			return {status: "error", message: error.message};
		}
		throw error;
	}

	try {
		const admin = createAdminClient();
		if (isRestrictedProfileType(normalized.type)) {
			const {data: baseProfile, error: baseError} = await admin.from("profilo").select("uuid").eq("uuid_utente", account.utenteId).eq("nascosto", false).maybeSingle();
			if (baseError) throw baseError;
			if (!baseProfile) return {status: "error", message: "Il profilo principale dell’account non è disponibile."};
			const {data: access, error: accessError} = await admin.from("restricted_profile_access").select("profile_id, allowed_regions").eq("profile_id", baseProfile.uuid).eq("profile_type", normalized.type).maybeSingle();
			if (accessError) throw accessError;
			if (!access) return {status: "error", message: "Questo sottoprofilo richiede l’abilitazione dell’admin."};
			if (normalized.type === "servizi-consulenze" && !professionalLocationsAllowed(normalized.locations, access.allowed_regions)) {
				return {status: "error", message: access.allowed_regions.length === 0 ? PROFESSIONAL_REGIONS_EMPTY_MESSAGE : PROFESSIONAL_REGIONS_ERROR};
			}
		}
		if (isComingSoonProfileType(normalized.type) && !isRestrictedProfileType(normalized.type)) {
			const {data: baseProfile, error: baseProfileError} = await admin
				.from("profilo")
				.select("uuid")
				.eq("uuid_utente", account.utenteId)
				.eq("nascosto", false)
				.maybeSingle();
			if (baseProfileError) throw baseProfileError;

			const {data: existingProfile, error: existingProfileError} = baseProfile
				? await admin
					.from(PROFILE_TABLE_BY_TYPE[normalized.type])
					.select("id")
					.eq("uuid_profilo", baseProfile.uuid)
					.eq("nascosto", false)
					.maybeSingle()
				: {data: null, error: null};
			if (existingProfileError) throw existingProfileError;
			if (!existingProfile) {
				return {status: "error", message: "Questa tipologia sarà disponibile prossimamente."};
			}
		}
		const profileArgs = {
			p_draft: normalized.draft as Json,
			p_locations: normalized.locations as Json,
			p_social_links: normalized.socialLinks as Json,
		};
		const {error} = sponsors
			? await admin.rpc("save_team_with_sponsors_v1", {
				...profileArgs, p_auth_id: userId, p_expected_team_id: sponsors.teamId, p_revision: sponsors.revision,
				p_operation_id: sponsors.operationId, p_sponsors: sponsors.items,
				p_verified_images: await verifyTeamSponsorImages(admin, userId, sponsors),
			})
			: await admin.rpc("save_owned_subprofile_with_social_links_v1", {
				...profileArgs, p_user_id: userId, p_profile_type: normalized.type,
			});

		if (error) {
			console.error("[profile-dashboard] Profile save failed", {code: error.code});
			return {status: "error", message: profileRpcErrorMessage(error.message)};
		}
		if (sponsors) await cleanupTeamSponsorImages(admin);

	} catch (error) {
		if (error instanceof Error && error.message === "INVALID_TEAM_SPONSOR_IMAGE") {
			return {status: "error", message: profileRpcErrorMessage(error.message)};
		}
		console.error("[profile-dashboard] Profile save request failed", {
			cause: error instanceof Error ? error.name : "unknown",
		});
		console.log("Error: ", error);
		return {status: "error", message: "Il salvataggio non è momentaneamente disponibile. Riprova."};
	}

	revalidatePath("/il-tuo-profilo");
	revalidatePath("/dettagli-profilo");
	revalidatePath("/profili");
	revalidatePath("/annunci");
	revalidatePath("/dettagli-annuncio");
	revalidatePath("/centro-notifiche");
	return {status: "success", message: "Il sottoprofilo è stato salvato."};
}

export async function setPrimaryProfile(
	rawProfileType: unknown,
): Promise<ProfileMutationResult> {
	const profileType = profileTypeFromUnknown(rawProfileType);
	if (isSuspendedProfile(profileType)) return {status: "error", message: suspensionMessage};
	if (!profileType) {
		return {status: "error", message: "La tipologia di profilo non è valida."};
	}

	const userId = await authenticatedUserId();
	if (!userId) {
		return {status: "error", message: "La sessione non è più valida. Accedi di nuovo."};
	}

	try {
		const admin = createAdminClient();
		const {error} = await admin.rpc("set_owned_primary_subprofile", {
			p_user_id: userId,
			p_profile_type: profileType,
		});
		if (error) {
			console.error("[profile-dashboard] Primary profile update failed", {code: error.code});
			return {status: "error", message: profileRpcErrorMessage(error.message)};
		}
	} catch (error) {
		console.error("[profile-dashboard] Primary profile request failed", {
			cause: error instanceof Error ? error.name : "unknown",
		});
		return {status: "error", message: "La modifica non è momentaneamente disponibile. Riprova."};
	}

	revalidatePath("/il-tuo-profilo");
	return {status: "success", message: "Il sottoprofilo principale è stato aggiornato."};
}

export async function removeProfile(
	rawProfileType: unknown,
): Promise<ProfileMutationResult> {
	const profileType = profileTypeFromUnknown(rawProfileType);
	if (isSuspendedProfile(profileType)) return {status: "error", message: suspensionMessage};
	if (!profileType) {
		return {status: "error", message: "La tipologia di profilo non è valida."};
	}

	let owned;
	try {
		owned = await ownedBaseProfile();
	} catch {
		owned = null;
	}
	if (!owned) {
		return {status: "error", message: "La sessione non è più valida. Accedi di nuovo."};
	}

	try {
		const {admin, account, profile} = owned;
		const {error} = await admin.rpc("delete_subprofile_with_image_v1", {
			p_auth: account.authUserId, p_profile: profile.uuid, p_scope: profileType,
		});
		if (error) {
			console.error("[profile-dashboard] Profile removal failed", {code: error.code});
			return {status: "error", message: profileRpcErrorMessage(error.message)};
		}
		await cleanupProfileImages(admin);
		if (profileType === "squadra") await cleanupTeamSponsorImages(admin);
	} catch (error) {
		console.error("[profile-dashboard] Profile removal request failed", {
			cause: error instanceof Error ? error.name : "unknown",
		});
		return {status: "error", message: "La rimozione non è momentaneamente disponibile. Riprova."};
	}

	revalidateProfileImages();
	return {status: "success", message: "Il sottoprofilo è stato rimosso."};
}

export async function setAnnouncementVisibility(
	announcementId: unknown,
	hidden: unknown,
): Promise<ProfileMutationResult> {
	if (typeof announcementId !== "string" || !UUID_PATTERN.test(announcementId) || typeof hidden !== "boolean") {
		return {status: "error", message: "L’annuncio selezionato non è valido."};
	}

	const viewer = await getAuthenticatedViewer();
	if (!viewer) {
		return {status: "error", message: "La sessione non è più valida. Accedi di nuovo."};
	}
	if (!viewer.utenteId) {
		return {status: "error", message: "Il profilo utente non è disponibile. Accedi di nuovo."};
	}
	const supabase = await createClient();
	// Verify ownership through the session's RLS before using the server writer.
	// Notification/activity side effects access private tables as service_role.
	const owned = await supabase.from("annuncio").select("uuid, tipologia_annuncio, oscurato_da_admin, localita_annuncio(regione)").in("tipologia_annuncio", availableAnnouncementTypes).is("eliminato_il", null).eq("uuid", announcementId).maybeSingle();
	if (owned.error || !owned.data) {
		return {status: "error", message: "L’annuncio non è più disponibile oppure non appartiene al tuo account."};
	}
	if (!hidden && owned.data.tipologia_annuncio === "annuncio_servizi_consulenze" && owned.data.localita_annuncio.length === 0) {
		return {status: "error", message: PROFESSIONAL_REGIONS_SUSPENDED_MESSAGE};
	}
	if (!hidden && owned.data.oscurato_da_admin) {
		return {status: "error", message: "L’annuncio è oscurato dall’amministrazione. Non puoi renderlo visibile."};
	}
	const {data, error} = await createAdminClient()
		.from("annuncio")
		.update({nascosto: hidden, ultima_modifica_da: viewer.utenteId})
		.in("tipologia_annuncio", availableAnnouncementTypes).is("eliminato_il", null).eq("uuid", announcementId)
		.select("uuid")
		.maybeSingle();

	if (error) {
		if (error.message === "ADMIN_ANNOUNCEMENT_HIDDEN") return {status: "error", message: "L’annuncio è oscurato dall’amministrazione. Non puoi renderlo visibile."};
		console.error("[profile-dashboard] Announcement visibility update failed", {code: error.code});
		return {status: "error", message: "Non è stato possibile aggiornare la visibilità dell’annuncio."};
	}
	if (!data) {
		return {status: "error", message: "L’annuncio non è più disponibile oppure non appartiene al tuo account."};
	}

	revalidatePath("/il-tuo-profilo");
	return {
		status: "success",
		message: hidden ? "L’annuncio è stato nascosto." : "L’annuncio è nuovamente visibile.",
	};
}

export async function setNewsletterSubscription(
	enabled: unknown,
): Promise<ProfileMutationResult> {
	if (typeof enabled !== "boolean") {
		return {status: "error", message: "La preferenza newsletter non è valida."};
	}

	const account = await getAuthenticatedViewer();
	if (!account?.utenteId || !account.registeredAt) {
		return {status: "error", message: "La sessione non è più valida. Accedi di nuovo."};
	}

	const changedAt = new Date().toISOString();
	const {data, error} = await createAdminClient()
		.from("utente")
		.update({
			consenso_newsletter: enabled,
			consenso_newsletter_aggiornato_il: changedAt,
			ultima_modifica_il: changedAt,
		})
		.eq("utente_uuid", account.utenteId)
		.eq("auth_user_uuid", account.authUserId)
		.select("utente_uuid")
		.maybeSingle();

	if (error) {
		console.error("[profile-dashboard] Newsletter preference update failed", {code: error.code});
		return {status: "error", message: "Non è stato possibile aggiornare la preferenza newsletter."};
	}
	if (!data) {
		return {status: "error", message: "L’account non è più disponibile."};
	}

	revalidatePath("/il-tuo-profilo");
	return {
		status: "success",
		message: enabled
			? "Riceverai notizie, newsletter e comunicazioni promozionali dalla piattaforma."
			: "Non riceverai notizie, newsletter e comunicazioni promozionali dalla piattaforma.",
	};
}

export async function removeAnnouncement(
	announcementId: unknown,
): Promise<ProfileMutationResult> {
	if (typeof announcementId !== "string" || !UUID_PATTERN.test(announcementId)) {
		return {status: "error", message: "L’annuncio selezionato non è valido."};
	}

	const userId = await authenticatedUserId();
	if (!userId) {
		return {status: "error", message: "La sessione non è più valida. Accedi di nuovo."};
	}

	const supabase = await createClient();
	const {data: mediaRows, error: mediaError} = await supabase
		.from("media_annuncio")
		.select("link_media, formato_media")
		.eq("uuid_annuncio", announcementId);
	if (mediaError) {
		console.error("[profile-dashboard] Announcement media lookup failed", {code: mediaError.code});
	}
	const imagePaths: string[] = [];
	for (const {link_media, formato_media} of mediaRows ?? []) {
		if (!link_media || !formato_media || !validAnnouncementKey(link_media, formato_media)) continue;
		const binding = await createAdminClient().rpc("announcement_image_bound_v1", {
			p_id: announcementId, p_path: link_media, p_mime: formato_media,
		});
		if (!binding.error && binding.data === true) imagePaths.push(link_media);
	}
	const {data, error} = await supabase
		.from("annuncio")
		.delete()
		.in("tipologia_annuncio", availableAnnouncementTypes).is("eliminato_il", null).eq("uuid", announcementId)
		.select("uuid")
		.maybeSingle();

	if (error) {
		console.error("[profile-dashboard] Announcement removal failed", {code: error.code});
		return {status: "error", message: "Non è stato possibile eliminare l’annuncio."};
	}
	if (!data) {
		return {status: "error", message: "L’annuncio non è più disponibile oppure non appartiene al tuo account."};
	}
	if (imagePaths.length > 0) {
		await removeUnreferencedAnnouncementImages(imagePaths);
	}

	revalidatePath("/il-tuo-profilo");
	return {status: "success", message: "L’annuncio è stato eliminato."};
}

import "server-only";

import type {AuthenticatedViewer} from "@/features/auth/server/queries";
import type {PublishAnnouncementResult} from "@/features/pubblica-annuncio/publish-model";
import type {parsePublishPayload} from "@/features/pubblica-annuncio/server/validation";
import {createAdminClient} from "@/lib/supabase/admin";
import {getRequiredBirthDateError} from "@/features/profilo/birth-date";
import {
	PROFESSIONAL_REGIONS_EMPTY_MESSAGE,
	professionalLocationsAllowed
} from "@/features/profilo/professional-regions";
import {announcementRegionsAllowed, PROFESSIONAL_AREA_ERROR} from "@/features/pubblica-annuncio/publish-model";

export async function checkPublicationProfile(
	account: AuthenticatedViewer,
	payload: ReturnType<typeof parsePublishPayload>,
): Promise<PublishAnnouncementResult | null> {
	if (payload.profileType === "servizi-consulenze" || payload.profileType === "creators") {
		if (!account.registeredAt || !account.utenteId) return {status: "error", step: 1, message: "Questo profilo richiede l’abilitazione dell’admin."};
		const admin = createAdminClient();
		const {data: baseProfile, error: baseError} = await admin.from("profilo").select("uuid").eq("uuid_utente", account.utenteId).eq("nascosto", false).maybeSingle();
		if (baseError || !baseProfile) return {status: "error", step: 1, message: "Non è stato possibile verificare l’abilitazione del profilo."};
		const {data: access, error: accessError} = await admin.from("restricted_profile_access").select("profile_id, allowed_regions").eq("profile_id", baseProfile.uuid).eq("profile_type", payload.profileType).maybeSingle();
		if (accessError || !access) return {status: "error", step: 1, message: "Questo profilo richiede l’abilitazione dell’admin."};
		if (payload.profileType === "servizi-consulenze") {
			if (access.allowed_regions.length === 0) return {status: "error", step: 2, message: PROFESSIONAL_REGIONS_EMPTY_MESSAGE};
			let allowedLocations = payload.profileUpdate?.locations;
			if (!allowedLocations) {
				const {data: savedLocations, error: locationError} = await admin.from("localita_profilo").select("regione, citta").eq("uuid_profilo", baseProfile.uuid).eq("sottoprofilo", "servizi-consulenze");
				if (locationError) return {status: "error", step: 2, message: "Non è stato possibile verificare le aree di interesse della tua attività."};
				allowedLocations = savedLocations ?? [];
			}
			if (!professionalLocationsAllowed(allowedLocations, access.allowed_regions)) {
				return {status: "error", step: 2, message: PROFESSIONAL_AREA_ERROR};
			}
			if (!announcementRegionsAllowed(payload.announcementLocations, access.allowed_regions)) {
				return {status: "error", step: 3, message: PROFESSIONAL_AREA_ERROR};
			}
		}
	}
	if (account.registeredAt && account.utenteId && !payload.profileUpdate) {
		const personTable = {
			giocatore: "profilo_giocatore",
			"staff-sportivo": "profilo_staff_sportivo",
			arbitro: "profilo_arbitro",
		} as const;
		const table = personTable[payload.profileType as keyof typeof personTable];
		if (table) {
			const admin = createAdminClient();
			const {data: baseProfile, error: baseError} = await admin.from("profilo").select("uuid").eq("uuid_utente", account.utenteId).eq("nascosto", false).maybeSingle();
			if (baseError || !baseProfile) return {status: "error", step: 2, message: "Non è stato possibile verificare il sottoprofilo selezionato."};
			const {data: person, error: personError} = await admin.from(table).select("giorno_nascita, mese_nascita, anno_nascita").eq("uuid_profilo", baseProfile.uuid).eq("nascosto", false).maybeSingle();
			if (personError || !person) return {status: "error", step: 2, message: "Non è stato possibile verificare il sottoprofilo selezionato."};
			const birthError = getRequiredBirthDateError({day: person.giorno_nascita, month: person.mese_nascita, year: person.anno_nascita});
			if (birthError) return {status: "error", step: 2, message: birthError};
		}
	}
	return null;
}

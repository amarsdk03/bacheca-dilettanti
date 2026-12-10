import type {ProfileDrafts, ProfileLocationDraft, ProfileLocations} from "@/features/profilo/profile-model";
import type {ProfileSocialLinksByType} from "@/features/profilo/profile-social-links";
import {
	getAnnouncementDetail,
	getDatabaseAnnouncementType,
	PUBLISH_PAYLOAD_VERSION,
	type AnnouncementContacts,
	type AnnouncementDetailsDrafts,
	type AnnouncementExtras,
	type PublishableProfileType,
	type PublishAnnouncementPayload,
	type TeamAnnouncementSubtype,
} from "./publish-model";
import {normalizeFacilityOpeningHours} from "./publish-field-validation";

export function buildPublicationPayload({
	profileType, teamSubtype, registered, profileUnlocked, profileDirty, profileDrafts, profileLocations,
	profileSocialLinks, announcementDrafts, announcementTitle, announcementLocations,
	contacts, extras, saveContacts, submissionId,
}: {
	profileType: PublishableProfileType | "";
	teamSubtype: TeamAnnouncementSubtype | null;
	registered: boolean;
	profileUnlocked: boolean;
	profileDirty: boolean;
	profileDrafts: ProfileDrafts;
	profileLocations: ProfileLocations;
	profileSocialLinks: ProfileSocialLinksByType;
	announcementDrafts: AnnouncementDetailsDrafts;
	announcementTitle: string;
	announcementLocations: ProfileLocationDraft[];
	contacts: AnnouncementContacts;
	extras: AnnouncementExtras;
	saveContacts: boolean;
	submissionId: string;
}): PublishAnnouncementPayload | null {
	if (!profileType) return null;
	const announcementType = getDatabaseAnnouncementType(profileType, teamSubtype);
	const draftDetail = getAnnouncementDetail(profileType, teamSubtype, announcementDrafts);
	const detail = draftDetail && profileType === "creators"
		? {...draftDetail, titolo_post: announcementTitle.trim() || "Annuncio creator"}
		: draftDetail;
	if (!announcementType || !detail) return null;
	const profile = {
		type: profileType,
		draft: profileDrafts[profileType],
		locations: profileLocations[profileType],
		socialLinks: profileSocialLinks[profileType],
	};
	return {
		version: PUBLISH_PAYLOAD_VERSION,
		saveContacts,
		submissionId,
		visibility: "gratuito",
		profileType,
		teamSubtype,
		anonymousProfile: registered ? null : profile,
		profileUpdate: registered && profileUnlocked && profileDirty ? profile : null,
		announcement: {
			type: announcementType,
			title: announcementTitle,
			detail,
			locations: profileType === "squadra" && teamSubtype === "cerca-sponsor" ? [] : announcementLocations,
			contacts,
			extras,
		},
		consents: {dataConfirmed: false, termsAccepted: false, privacyAccepted: false, newsletterSubscribed: false},
	};
}

export function prepareAnnouncementLocations(
	profileType: PublishableProfileType,
	locations: ProfileLocationDraft[],
	previousSnapshot: string | null,
) {
	const source = profileType === "campi-impianti-sportivi" ? locations.slice(0, 1) : locations;
	const snapshot = JSON.stringify(source);
	const copyLocations = snapshot !== previousSnapshot && (profileType !== "servizi-consulenze" || previousSnapshot === null);
	return {snapshot, locations: copyLocations ? structuredClone(source) : null};
}

export function seedAnnouncementDetails(
	profileType: PublishableProfileType,
	profileDrafts: ProfileDrafts,
	previous: AnnouncementDetailsDrafts,
): AnnouncementDetailsDrafts {
	if (profileType === "giocatore" && previous.giocatore.categorie_ricercate.length === 0) {
		return {
			...previous,
			giocatore: {
				...previous.giocatore,
				categorie_ricercate: [...(profileDrafts.giocatore.categorie_ricercate ?? [])],
			},
		};
	}
	if (profileType === "torneo-evento" && previous.torneoEvento.tipologie_sport.length === 0) {
		return {
			...previous,
			torneoEvento: {...previous.torneoEvento, tipologie_sport: [...(profileDrafts["torneo-evento"].tipologie_sport ?? [])]},
		};
	}
	if (profileType === "campi-impianti-sportivi") {
		const facility = profileDrafts["campi-impianti-sportivi"];
		const openingHours = normalizeFacilityOpeningHours(facility.orari);
		return {
			...previous,
			campoImpianto: {
				...previous.campoImpianto,
				tipologie_sport: previous.campoImpianto.tipologie_sport.length === 0 ? [...(facility.tipologie_sport ?? []).slice(0, 1)] : previous.campoImpianto.tipologie_sport,
				orari: previous.campoImpianto.orari.length === 0 && openingHours ? openingHours : previous.campoImpianto.orari,
				costo_partenza: previous.campoImpianto.costo_partenza || (facility.costo_partenza === null ? "" : String(facility.costo_partenza)),
				servizi_inclusi: previous.campoImpianto.servizi_inclusi || facility.servizi_inclusi || "",
				indirizzo: previous.campoImpianto.indirizzo || facility.indirizzo || "",
			},
		};
	}
	return previous;
}

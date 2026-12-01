import {
	type ComingSoonProfileType,
	isComingSoonProfileType,
	isRestrictedProfileType,
	type ProfileDrafts,
	type ProfileLocations,
	type ProfileType,
	RESTRICTED_PROFILE_TYPES,
} from "../profilo/profile-model.ts";
import type {ProfileSocialLinks, ProfileSocialLinksByType,} from "../profilo/profile-social-links.ts";
import {COOKIE_POLICY_VERSION, PRIVACY_VERSION, TERMS_VERSION} from "../legal/legal-versions.ts";
import {normalizeInvitationCode} from "../inviti/invitation-code.ts";

export const REGISTRATION_PAYLOAD_VERSION = 1 as const;
export const PRIMARY_REGISTRATION_PAYLOAD_VERSION = 2 as const;

export type RegistrableProfileType = Exclude<ProfileType, ComingSoonProfileType | typeof RESTRICTED_PROFILE_TYPES[number]>;

export interface RegistrationProfilePayload {
	type: RegistrableProfileType;
	draft: ProfileDrafts[RegistrableProfileType];
	locations: ProfileLocations[RegistrableProfileType];
	socialLinks: ProfileSocialLinks;
}

export interface RegistrationPayload {
	version: typeof REGISTRATION_PAYLOAD_VERSION;
	inviteCode: string | null;
	selectedProfileTypes: RegistrableProfileType[];
	primaryProfileType: RegistrableProfileType;
	profiles: RegistrationProfilePayload[];
	consents: {
		legalAccepted: boolean;
		newsletterSubscribed: boolean;
		termsVersion: typeof TERMS_VERSION;
		privacyVersion: typeof PRIVACY_VERSION;
		cookiePolicyVersion: typeof COOKIE_POLICY_VERSION;
	};
}

export function isRegistrableProfileType(
	type: ProfileType,
): type is RegistrableProfileType {
	return !isComingSoonProfileType(type) && !isRestrictedProfileType(type);
}

export function createRegistrationPayload(
	selectedProfileTypes: ProfileType[],
	primaryProfileType: ProfileType | "",
	drafts: ProfileDrafts,
	locations: ProfileLocations,
	socialLinks: ProfileSocialLinksByType,
	legalAccepted: boolean,
	newsletterSubscribed: boolean,
	inviteCode = "",
): RegistrationPayload | null {
	const registrableProfileTypes = selectedProfileTypes.filter(isRegistrableProfileType);
	if (
		registrableProfileTypes.length !== selectedProfileTypes.length
		|| !primaryProfileType
		|| !isRegistrableProfileType(primaryProfileType)
		|| !registrableProfileTypes.includes(primaryProfileType)
	) {
		return null;
	}

	const profiles = registrableProfileTypes
		.map((type) => ({
			type,
			draft: drafts[type],
			locations: locations[type],
			socialLinks: socialLinks[type],
		}));

	return {
		version: REGISTRATION_PAYLOAD_VERSION,
		inviteCode: normalizeInvitationCode(inviteCode) || null,
		selectedProfileTypes: registrableProfileTypes,
		primaryProfileType,
		profiles,
		consents: {
			legalAccepted,
			newsletterSubscribed,
			termsVersion: TERMS_VERSION,
			privacyVersion: PRIVACY_VERSION,
			cookiePolicyVersion: COOKIE_POLICY_VERSION,
		},
	};
}

const birthFields = ["giorno_nascita", "mese_nascita", "anno_nascita", "nome"] as const;

const requiredDraftKeys = {
	giocatore: [...birthFields, "genere", "disponibilita", "tipologie_sport", "ruoli_sport"],
	squadra: ["nome_societa", "tipologie_sport", "categoria_attuale"],
	"staff-sportivo": [...birthFields, "figure_professionali"],
	arbitro: birthFields,
	"torneo-evento": ["nome_organizzazione", "tipologie_sport"],
} as const satisfies Partial<Record<RegistrableProfileType, readonly string[]>>;

export type PrimaryRegistrationProfileType = keyof typeof requiredDraftKeys;

export function isPrimaryRegistrationProfileType(type: string): type is PrimaryRegistrationProfileType {
	return Object.hasOwn(requiredDraftKeys, type);
}

export function registrationRequiredDraft(type: PrimaryRegistrationProfileType, draft: Record<string, unknown>) {
	const fields = Object.fromEntries(requiredDraftKeys[type].map(key => [key, draft[key]]));
	if (type === "giocatore" && fields.ruoli_sport && typeof fields.ruoli_sport === "object") {
		fields.ruoli_sport = {principali: (fields.ruoli_sport as {principali?: unknown}).principali, specifici: []};
	}
	return fields;
}

export function createPrimaryRegistrationPayload(
	selectedProfileTypes: ProfileType[],
	primaryProfileType: ProfileType | "",
	drafts: ProfileDrafts,
	locations: ProfileLocations,
	legalAccepted: boolean,
	newsletterSubscribed: boolean,
	inviteCode = "",
) {
	if (!isPrimaryRegistrationProfileType(primaryProfileType) || !selectedProfileTypes.includes(primaryProfileType)
		|| !selectedProfileTypes.every(isPrimaryRegistrationProfileType)) return null;

	return {
		version: PRIMARY_REGISTRATION_PAYLOAD_VERSION,
		inviteCode: normalizeInvitationCode(inviteCode) || null,
		selectedProfileTypes,
		primaryProfileType,
		profiles: [{
			type: primaryProfileType,
			draft: registrationRequiredDraft(primaryProfileType, drafts[primaryProfileType]),
			locations: locations[primaryProfileType],
		}],
		consents: {
			legalAccepted,
			newsletterSubscribed,
			termsVersion: TERMS_VERSION,
			privacyVersion: PRIVACY_VERSION,
			cookiePolicyVersion: COOKIE_POLICY_VERSION,
		},
	};
}

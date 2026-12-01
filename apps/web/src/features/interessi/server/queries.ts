import {isSuspendedProfile, availableAnnouncementTypes} from "@/features/category-availability";
import "server-only";
import {loadContactDefaults} from "@/features/pubblica-annuncio/server/contact-defaults";
import {isProfileHeld} from "@bacheca/announcements/features/profilo/server/profile-state";
import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import {PROFILE_OPTIONS, type ProfileType} from "@/features/profilo/profile-model";
import {loadOwnedSubprofileIdentities} from "@/features/profilo/server/owned-subprofile-identities";
import type {InterestContext, InterestTarget} from "@/features/interessi/interest-model";
import {createAdminClient} from "@/lib/supabase/admin";
import {createClient} from "@/lib/supabase/server";

export const INTEREST_PROFILE_TABLES = {
	giocatore: "profilo_giocatore", squadra: "profilo_squadra", "staff-sportivo": "profilo_staff_sportivo",
	arbitro: "profilo_arbitro", "torneo-evento": "profilo_torneo_evento", "campi-impianti-sportivi": "profilo_campi_impianti",
	"servizi-consulenze": "profilo_servizi_consulenze", creators: "profilo_creator",
} as const satisfies Record<ProfileType, string>;

function listedInterestAnnouncements(admin: ReturnType<typeof createAdminClient>) {
	return admin.from("annuncio").select("uuid,autore_annuncio,creato_da").in("tipologia_annuncio", availableAnnouncementTypes)
		.is("eliminato_il", null).eq("profile_admin_hidden", false).eq("stato_annuncio", "pubblicato")
		.eq("nascosto", false).eq("privato", false);
}

type CardInterestAction = "bacheca" | "interest" | "unavailable";

function announcementInterestAction(
	account: Awaited<ReturnType<typeof getAuthenticatedViewer>>,
	creatorId: string | null,
	recipientId: string | null,
	registeredAt: string | null,
): CardInterestAction {
	if (account?.utenteId && (account.utenteId === creatorId || account.utenteId === recipientId)) return "unavailable";
	return account && registeredAt ? "interest" : "bacheca";
}

export async function getAnnouncementCardActions(ids: string[]): Promise<Record<string, CardInterestAction>> {
	const admin = createAdminClient();
	const [account, announcements] = await Promise.all([
		getAuthenticatedViewer(), listedInterestAnnouncements(admin).in("uuid", ids),
	]);
	if (announcements.error) throw new Error("INTEREST_TARGET_UNAVAILABLE");
	const profileIds = [...new Set(announcements.data.flatMap(row => row.autore_annuncio ? [row.autore_annuncio] : []))];
	if (!profileIds.length) return {};
	const profiles = await admin.from("profilo").select("uuid,uuid_utente").eq("nascosto", false).in("uuid", profileIds);
	if (profiles.error) throw new Error("INTEREST_RECIPIENT_UNAVAILABLE");
	const userIds = [...new Set(profiles.data.flatMap(row => row.uuid_utente ? [row.uuid_utente] : []))];
	const recipients = new Map(profiles.data.map(row => [row.uuid, row.uuid_utente]));
	const registration = new Map<string, string | null>();
	if (userIds.length) {
		const users = await admin.from("utente").select("utente_uuid,registrato_il").in("utente_uuid", userIds);
		if (users.error) throw new Error("INTEREST_RECIPIENT_UNAVAILABLE");
		for (const user of users.data) registration.set(user.utente_uuid, user.registrato_il);
	}
	return Object.fromEntries(announcements.data.flatMap(row => {
		const recipient = row.autore_annuncio ? recipients.get(row.autore_annuncio) : undefined;
		const registeredAt = recipient ? registration.get(recipient) : null;
		if (recipient === undefined || registeredAt === undefined) return [];
		return [[row.uuid, announcementInterestAction(account, row.creato_da, recipient, registeredAt)]];
	}));
}

export async function getInterestContext(target: InterestTarget): Promise<InterestContext> {
	try {
		const admin = createAdminClient();
		if (target.kind === "profilo" && isSuspendedProfile(target.profileType)) return {status: "unavailable"};
		let recipientProfileId = target.id;
		let creatorId: string | null = null;
		if (target.kind === "annuncio") {
			const {data, error} = await listedInterestAnnouncements(admin).eq("uuid", target.id).maybeSingle();
			if (error) throw new Error("INTEREST_TARGET_UNAVAILABLE");
			if (!data?.autore_annuncio) return {status: "unavailable"};
			recipientProfileId = data.autore_annuncio;
			creatorId = data.creato_da;
		} else {
      if (await isProfileHeld(admin, target.id, target.profileType)) return {status: "unavailable"};
			const {data, error} = await admin.from(INTEREST_PROFILE_TABLES[target.profileType]).select("id")
				.eq("uuid_profilo", target.id).eq("nascosto", false).maybeSingle();
			if (error) throw new Error("INTEREST_TARGET_UNAVAILABLE");
			if (!data) return {status: "unavailable"};
		}
		const {data: recipient, error: recipientError} = await admin.from("profilo").select("uuid_utente")
			.eq("uuid", recipientProfileId).eq("nascosto", false).maybeSingle();
		if (recipientError) throw new Error("INTEREST_RECIPIENT_UNAVAILABLE");
		if (!recipient) return {status: "unavailable"};
		const account = await getAuthenticatedViewer();
		if (account?.utenteId && (account.utenteId === creatorId || account.utenteId === recipient.uuid_utente)) return {status: "unavailable"};
		if (!recipient.uuid_utente) return {status: target.kind === "annuncio" ? "bacheca" : "unavailable"};
		const {data: recipientUser, error: recipientUserError} = await admin.from("utente").select("registrato_il")
			.eq("utente_uuid", recipient.uuid_utente).maybeSingle();
		if (recipientUserError) throw new Error("INTEREST_RECIPIENT_UNAVAILABLE");
		if (!recipientUser) return {status: "unavailable"};
		if (target.kind === "annuncio") {
			const action = announcementInterestAction(account, creatorId, recipient.uuid_utente, recipientUser.registrato_il);
			if (action !== "interest") return {status: action};
		} else if (!recipientUser.registrato_il) return {status: "unavailable"};
		if (!account) return {status: "guest"};
		if (!account.utenteId || !account.registeredAt) return {status: "registration-required"};
		const client = await createClient();
		const {data: profile, error} = await client.from("profilo").select("uuid, tipologia_principale")
			.eq("uuid_utente", account.utenteId).eq("nascosto", false).maybeSingle();
		if (error) throw new Error("INTEREST_PROFILES_UNAVAILABLE");
		if (!profile) return {status: "profile-required"};
		const profiles = await loadOwnedSubprofileIdentities(client, account.utenteId, profile.uuid);
		const defaults = await loadContactDefaults(client);
		const options = profiles.map(option => ({...option, contacts: defaults[option.type], label: PROFILE_OPTIONS.find(profile => profile.value === option.type)!.label, isPrimary: option.type === profile.tipologia_principale}));
		return options.length ? {status: "ready", profiles: options} : {status: "profile-required"};
	} catch (error) {
		console.error("[interests] Context lookup failed", {cause: error instanceof Error ? error.message : "unknown"});
		return {status: "error"};
	}
}

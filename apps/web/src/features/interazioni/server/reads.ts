import "server-only";

import type {SupabaseClient} from "@supabase/supabase-js";
import {loadPublicAnnouncementsByIds} from "@/features/annunci/server/queries";
import {loadPublicSubprofiles} from "@/features/profili/server/queries";
import {
	type DashboardInteractions,
	type InteractionList,
	type InteractionState,
	isInteractionId,
	type InteractionTarget,
	type RelationshipProfile,
	resolveSavedAnnouncements,
	type SavedAnnouncement,
} from "@/features/interazioni/interaction-model";
import {isProfileType} from "@/features/profilo/profile-model";
import {loadOwnedSubprofileIdentities} from "@/features/profilo/server/owned-subprofile-identities";
import type {Database, Tables} from "@/server/supabase";
import {logFailure} from "@/server/diagnostics";

const BATCH_SIZE = 250;
function validDate(value: unknown): value is string {
	return typeof value === "string" && Number.isFinite(Date.parse(value));
}

export async function readInteractionState(supabase: SupabaseClient<Database>, userId: string, target: InteractionTarget): Promise<InteractionState> {
	const targetId = target.id.toLowerCase();
	if (target.kind === "annuncio") {
		const {data, error} = await supabase.from("annuncio_salvato").select("uuid_annuncio")
			.eq("uuid_utente", userId).eq("uuid_annuncio", targetId).maybeSingle();
		if (error || (data && data.uuid_annuncio !== targetId)) throw new Error("SAVED_ANNOUNCEMENT_STATE_UNAVAILABLE");
		return {status: "ready", active: Boolean(data)};
	}
	const {data: own, error: ownError} = await supabase.from("profilo").select("uuid, tipologia_principale")
		.eq("uuid_utente", userId).eq("nascosto", false).maybeSingle();
	if (ownError || !own || !isInteractionId(own.uuid)) throw new Error("OWN_PROFILE_UNAVAILABLE");
	if (own.uuid === targetId) return {status: "own-profile"};
	if (!isProfileType(target.profileType)) return {status: "error"};
	const [options, follow, identities] = await Promise.all([
		loadPublicSubprofiles([own.uuid]),
		supabase.from("profilo_follow").select("sottoprofilo_follower")
			.eq("uuid_profilo_follower", own.uuid).eq("uuid_profilo_seguito", targetId)
			.eq("sottoprofilo_seguito", target.profileType).maybeSingle(),
		loadOwnedSubprofileIdentities(supabase, userId, own.uuid),
	]);
	if (follow.error || !options.length || (follow.data && !isProfileType(follow.data.sottoprofilo_follower))) throw new Error("FOLLOW_STATE_UNAVAILABLE");
	return {status: "ready", active: Boolean(follow.data),
		profiles: options.flatMap(({id, type}) => {
			const identity = identities.find(option => option.type === type);
			return identity ? [{id, ...identity, isPrimary: type === own.tipologia_principale}] : [];
		}),
		sourceType: follow.data && isProfileType(follow.data.sottoprofilo_follower) ? follow.data.sottoprofilo_follower : null,
	};
}

async function loadRelationships(
	supabase: SupabaseClient<Database>, profileId: string | null, direction: "followers" | "following",
): Promise<InteractionList<RelationshipProfile>> {
	if (!profileId) return {status: "success", items: []};
	try {
		const ownerColumn = direction === "followers" ? "uuid_profilo_seguito" : "uuid_profilo_follower";
		const otherColumn = direction === "followers" ? "uuid_profilo_follower" : "uuid_profilo_seguito";
		const rows: Tables<"profilo_follow">[] = [];
		for (let offset = 0; ; offset += BATCH_SIZE) {
			const {data, error} = await supabase.from("profilo_follow")
				.select("uuid_profilo_follower, uuid_profilo_seguito, sottoprofilo_follower, sottoprofilo_seguito, creato_il")
				.eq(ownerColumn, profileId).order("creato_il", {ascending: false})
				.order(otherColumn, {ascending: false}).order("sottoprofilo_seguito", {ascending: true}).range(offset, offset + BATCH_SIZE - 1);
			if (error || data.some(row => row[ownerColumn] !== profileId || !isInteractionId(row[otherColumn]) || !validDate(row.creato_il))) throw new Error("RELATIONSHIPS_UNAVAILABLE");
			rows.push(...data);
			if (data.length < BATCH_SIZE) break;
		}
		const profiles = await loadPublicSubprofiles([profileId, ...rows.map((row) => row[otherColumn])]);
		const byId = new Map(profiles.map((profile) => [`${profile.id}:${profile.type}`, profile]));
		return {status: "success", items: rows.flatMap((row) => {
			const type = direction === "followers" ? row.sottoprofilo_follower : row.sottoprofilo_seguito;
			const ownType = direction === "followers" ? row.sottoprofilo_seguito : row.sottoprofilo_follower;
			const profile = byId.get(`${row[otherColumn]}:${type}`);
			if (!profile || !isProfileType(ownType)) return [];
			const owned = byId.get(`${profileId}:${ownType}`);
			return [{id: profile.id, type: profile.type, title: profile.title,
				imageUrl: profile.imageUrl, followedAt: row.creato_il,
				ownedProfile: {id: profileId, type: ownType, title: owned?.title ?? "Profilo"},
			}];
		})};
	} catch {
		logFailure("interactions.relationships", "RELATIONSHIPS_UNAVAILABLE");
		return {status: "error"};
	}
}

async function loadSavedAnnouncements(
	supabase: SupabaseClient<Database>, userId: string,
): Promise<InteractionList<SavedAnnouncement>> {
	try {
		const rows: {uuid_annuncio: string; salvato_il: string}[] = [];
		for (let offset = 0; ; offset += BATCH_SIZE) {
			const {data, error} = await supabase.from("annuncio_salvato").select("uuid_annuncio, salvato_il")
				.eq("uuid_utente", userId).order("salvato_il", {ascending: false})
				.order("uuid_annuncio", {ascending: false}).range(offset, offset + BATCH_SIZE - 1);
			if (error || data.some(row => !isInteractionId(row.uuid_annuncio) || !validDate(row.salvato_il))) throw new Error("SAVED_ANNOUNCEMENTS_UNAVAILABLE");
			rows.push(...data);
			if (data.length < BATCH_SIZE) break;
		}
		const announcements = await loadPublicAnnouncementsByIds(rows.map((row) => row.uuid_annuncio));
		return {status: "success", items: resolveSavedAnnouncements(rows, announcements)};
	} catch {
		logFailure("interactions.bookmarks", "BOOKMARKS_UNAVAILABLE");
		return {status: "error"};
	}
}

export async function getDashboardInteractions(
	supabase: SupabaseClient<Database>, userId: string, profileId: string | null,
): Promise<DashboardInteractions> {
	const [followers, following, savedAnnouncements] = await Promise.all([
		loadRelationships(supabase, profileId, "followers"),
		loadRelationships(supabase, profileId, "following"),
		loadSavedAnnouncements(supabase, userId),
	]);
	return {followers, following, savedAnnouncements};
}

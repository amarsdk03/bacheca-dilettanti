import "server-only";

import type {SupabaseClient} from "@supabase/supabase-js";
import {availableAnnouncementTypes} from "@/features/category-availability";
import type {InteractionResult, InteractionTarget} from "@/features/interazioni/interaction-model";
import {isProfileType, type ProfileType} from "@/features/profilo/profile-model";
import type {Database} from "@/server/supabase";

export const INTERACTION_UNAVAILABLE = {status: "error", message: "Operazione momentaneamente non disponibile. Riprova."} as const;
const FOLLOW_ERRORS = {
	FOLLOW_DAILY_LIMIT: "Hai raggiunto il limite di 30 nuovi Follow al giorno. Riprova domani.",
	FOLLOW_SELF: "Non puoi seguire un profilo del tuo account.",
	FOLLOW_PROFILE_UNAVAILABLE: "Questo sottoprofilo non è più disponibile. Ricarica la pagina e riprova.",
};
type FollowWriter = {
	rpc(name: "set_profile_follow_v2", args: Database["public"]["Functions"]["set_profile_follow_v2"]["Args"]):
		PromiseLike<{data: unknown; error: {message: string} | null}>;
};

export async function writeProfileFollow(
	client: FollowWriter, userId: string, target: Extract<InteractionTarget, {kind: "profilo"}>,
	followed: boolean, sourceType: ProfileType | null,
): Promise<InteractionResult> {
	const {data, error} = await client.rpc("set_profile_follow_v2", {
		p_user: userId, p_target: target.id.toLowerCase(), p_target_type: target.profileType,
		p_source_type: sourceType, p_followed: followed,
	});
	if (error) {
		const failure = Object.entries(FOLLOW_ERRORS).find(([code]) => error.message.includes(code));
		if (failure) return {status: "error", message: failure[1]};
		throw new Error("FOLLOW_WRITE_FAILED");
	}
	if (!data || typeof data !== "object" || Array.isArray(data) || !("active" in data) || data.active !== followed || !("sourceType" in data)) {
		throw new Error("INVALID_FOLLOW_RESULT");
	}
	const source = data.sourceType;
	if (followed ? typeof source !== "string" || !isProfileType(source) : source !== null) throw new Error("INVALID_FOLLOW_SOURCE");
	return {status: "success", active: followed, sourceType: source as ProfileType | null};
}

export async function writeAnnouncementBookmark(
	client: Pick<SupabaseClient<Database>, "from">, userId: string, announcementId: string, saved: boolean,
): Promise<InteractionResult> {
	if (saved) {
		const {data, error} = await client.from("annuncio").select("uuid")
			.in("tipologia_annuncio", availableAnnouncementTypes).is("eliminato_il", null).eq("uuid", announcementId)
			.eq("stato_annuncio", "pubblicato").eq("nascosto", false).eq("privato", false).eq("profile_admin_hidden", false).maybeSingle();
		if (error) throw new Error("BOOKMARK_TARGET_LOOKUP_FAILED");
		if (!data) return {status: "error", message: "Questo annuncio non è più disponibile."};
		if (data.uuid !== announcementId) throw new Error("INVALID_BOOKMARK_TARGET");
	}
	const {error} = saved
		? await client.from("annuncio_salvato").upsert({uuid_utente: userId, uuid_annuncio: announcementId}, {
			onConflict: "uuid_utente,uuid_annuncio", ignoreDuplicates: true,
		})
		: await client.from("annuncio_salvato").delete().eq("uuid_utente", userId).eq("uuid_annuncio", announcementId);
	if (error) throw new Error("BOOKMARK_WRITE_FAILED");
	return {status: "success", active: saved};
}

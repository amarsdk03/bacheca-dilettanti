"use server";

import "server-only";
import {revalidatePath} from "next/cache";
import {isSuspendedProfile} from "@/features/category-availability";
import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import {isInteractionId, type InteractionResult, type InteractionTarget} from "@/features/interazioni/interaction-model";
import {isProfileType, type ProfileType} from "@/features/profilo/profile-model";
import {createAdminClient} from "@/lib/supabase/admin";
import {logFailure} from "@/server/diagnostics";
import {writeAnnouncementBookmark, writeProfileFollow, INTERACTION_UNAVAILABLE} from "./writes";

export async function setProfileFollow(target: InteractionTarget, followed: boolean, sourceType?: ProfileType): Promise<InteractionResult> {
	if (!target || target.kind !== "profilo" || !isInteractionId(target.id) || !isProfileType(target.profileType)
		|| isSuspendedProfile(target.profileType) || isSuspendedProfile(sourceType)
		|| typeof followed !== "boolean" || (followed && (!sourceType || !isProfileType(sourceType)))) {
		return {status: "error", message: "Il profilo indicato non è valido."};
	}
	try {
		const account = await getAuthenticatedViewer();
		if (!account) return {status: "guest"};
		if (!account.utenteId || !account.registeredAt) return {status: "registration-required"};
		const result = await writeProfileFollow(createAdminClient(), account.utenteId, target, followed, sourceType ?? null);
		if (result.status === "success") {
			revalidatePath("/il-tuo-profilo");
			revalidatePath("/dettagli-profilo");
		}
		return result;
	} catch {
		logFailure("interactions.follow", "FOLLOW_UNAVAILABLE");
		return INTERACTION_UNAVAILABLE;
	}
}

export async function setAnnouncementSaved(announcementId: string, saved: boolean): Promise<InteractionResult> {
	if (!isInteractionId(announcementId) || typeof saved !== "boolean") {
		return {status: "error", message: "L’annuncio indicato non è valido."};
	}
	try {
		const account = await getAuthenticatedViewer();
		if (!account) return {status: "guest"};
		if (!account.utenteId || !account.registeredAt) return {status: "registration-required"};
		const result = await writeAnnouncementBookmark(createAdminClient(), account.utenteId, announcementId.toLowerCase(), saved);
		if (result.status === "success") {
			revalidatePath("/il-tuo-profilo");
			revalidatePath("/dettagli-annuncio");
		}
		return result;
	} catch {
		logFailure("interactions.bookmark", "BOOKMARK_UNAVAILABLE");
		return INTERACTION_UNAVAILABLE;
	}
}

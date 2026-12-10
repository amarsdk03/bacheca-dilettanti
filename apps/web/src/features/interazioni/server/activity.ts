import "server-only";

import {isProfileType} from "@/features/profilo/profile-model";
import type {Database} from "@/server/supabase";

type ActivityReader = {
	rpc(name: "get_profile_activity_v1", args: Database["public"]["Functions"]["get_profile_activity_v1"]["Args"]):
		PromiseLike<{data: unknown; error: unknown}>;
};

export async function loadDirectoryActivity(client: ActivityReader, ids: readonly string[]) {
	const activity = new Map<string, string>();
	const uniqueIds = [...new Set(ids)];
	for (let offset = 0; offset < uniqueIds.length; offset += 200) {
		const batch = uniqueIds.slice(offset, offset + 200);
		const requested = new Set(batch);
		const {data, error} = await client.rpc("get_profile_activity_v1", {p_ids: batch});
		if (error || !Array.isArray(data)) throw new Error("PROFILE_ACTIVITY_UNAVAILABLE");
		for (const item of data) {
			if (!item || typeof item !== "object" || Array.isArray(item)) throw new Error("INVALID_PROFILE_ACTIVITY");
			const {profile_id, profile_type, last_activity} = item as Record<string, unknown>;
			if (typeof profile_id !== "string" || !requested.has(profile_id)
				|| typeof profile_type !== "string" || !isProfileType(profile_type)
				|| typeof last_activity !== "string" || !Number.isFinite(Date.parse(last_activity))) throw new Error("INVALID_PROFILE_ACTIVITY");
			const identity = `${profile_id}:${profile_type}`;
			if (activity.has(identity)) throw new Error("DUPLICATE_PROFILE_ACTIVITY");
			activity.set(identity, last_activity);
		}
	}
	return activity;
}

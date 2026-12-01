import "server-only";

import type {SupabaseClient} from "@supabase/supabase-js";

import {PROFILE_IMAGE_MEDIA_FORMAT, profileImageRowsToMap,} from "@bacheca/announcements/features/profilo/profile-image";
import type {Database} from "@bacheca/database";

export async function loadProfileImageUrlMap(
	supabase: SupabaseClient<Database>,
	profileIds: readonly string[],
) {
	const ids = [...new Set(profileIds.filter(Boolean))];
	if (ids.length === 0) return new Map<string, string>();

	const rows = [];
	for (let offset = 0; offset < ids.length; offset += 100) {
		const {data, error} = await supabase
			.from("media_profilo")
			.select("uuid_profilo, sottoprofilo, link_media")
			.in("uuid_profilo", ids.slice(offset, offset + 100))
			.eq("formato_media", PROFILE_IMAGE_MEDIA_FORMAT)
			.not("sottoprofilo", "is", null);
		if (error) throw error;
		rows.push(...(data ?? []));
	}

	return profileImageRowsToMap(rows);
}

const imageHeaders = {"Cache-Control": "private, no-store, max-age=0", "X-Content-Type-Options": "nosniff"};

export function missingProfileImage() {
  return new Response(null, {status: 404, headers: imageHeaders});
}

export async function serveProfileImage(client: SupabaseClient<Database>, path: string | null) {
  if (!path) return missingProfileImage();
  const {data, error} = await client.storage.from("immagini_profili").download(path, {}, {cache: "no-store"});
  if (error || !data) return missingProfileImage();
  return new Response(data, {headers: {...imageHeaders, "Content-Type": "image/webp"}});
}

import "server-only";
import {validProfileKey, validStoredImage} from "../../pubblica-annuncio/server/media-validation";
import type {SupabaseClient} from "@supabase/supabase-js";
import type {Database} from "@bacheca/database";
export {loadProfileImageUrlMap} from "@bacheca/backend/profile-images";

const imageHeaders = {"Cache-Control": "private, no-store, max-age=0", "X-Content-Type-Options": "nosniff"};

export function missingProfileImage() {
  return new Response(null, {status: 404, headers: imageHeaders});
}

export async function serveProfileImage(client: SupabaseClient<Database>, path: string | null, profileId: string, scope: string) {
  if (!path || !validProfileKey(path, profileId, scope)) return missingProfileImage();
  const {data, error} = await client.storage.from("immagini_profili").download(path, {}, {cache: "no-store"});
  if (error || !data || !await validStoredImage(data, "image/webp", 2 * 1024 * 1024)) return missingProfileImage();
  return new Response(data, {headers: {...imageHeaders, "Content-Type": "image/webp"}});
}

import "server-only";
import {randomUUID} from "node:crypto";
import type {createAdminClient} from "@/lib/supabase/admin";
import {profileImageHref, PROFILE_IMAGES_BUCKET, type ProfileImageScope} from "@/features/profilo/profile-image";

type Client = ReturnType<typeof createAdminClient>;

export async function cleanupProfileImages(client: Client) {
  try {
    const {data, error} = await client.rpc("cleanup_profile_images_v1", {});
    if (error) throw error;
    const paths = data.map(row => row.path);
    if (!paths.length) return;
    const removed = await client.storage.from(PROFILE_IMAGES_BUCKET).remove(paths);
    if (removed.error) throw removed.error;
    const ack = await client.rpc("cleanup_profile_images_v1", {p_removed: paths});
    if (ack.error) throw ack.error;
  } catch {
    console.error("[profile-images] Cleanup will be retried");
  }
}

export async function changeProfileImage(client: Client, auth: string, profile: string, scope: ProfileImageScope, bytes: Buffer | null) {
  const revision = randomUUID();
  const args = {p_auth: auth, p_profile: profile, p_scope: scope, p_revision: revision};
  if (bytes) {
    const reserved = await client.rpc("reserve_profile_image_v1", args);
    if (reserved.error || !reserved.data) throw new Error("IMAGE_RESERVATION_FAILED");
    try {
      const upload = await client.storage.from(PROFILE_IMAGES_BUCKET).upload(reserved.data, bytes, {
        contentType: "image/webp", cacheControl: "0", upsert: false,
      });
      if (upload.error) throw upload.error;
    } catch (error) {
      await client.rpc("resolve_profile_image_v1", {p_profile: profile, p_scope: scope, p_revision: revision});
      await cleanupProfileImages(client);
      throw error;
    }
  }
  try {
    const changed = await client.rpc("change_profile_image_v1", {...args, p_remove: bytes === null});
    if (changed.error) throw changed.error;
  } catch (error) {
    // The database may have committed even if the response never reached the action.
    const resolved = await client.rpc("resolve_profile_image_v1", {p_profile: profile, p_scope: scope, p_revision: revision});
    if (resolved.error || !resolved.data) {
      await cleanupProfileImages(client);
      throw error;
    }
  }
  await cleanupProfileImages(client);
  return bytes ? profileImageHref(profile, scope, revision) : null;
}

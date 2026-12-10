import {isValidAnnouncementId} from "@bacheca/announcements/features/annunci/announcement-model";
import {isProfileImageScope} from "@bacheca/announcements/features/profilo/profile-image";
import {missingProfileImage, serveProfileImage} from "@bacheca/announcements/features/profilo/server/profile-images";
import {requireAdminSession} from "@/features/auth/server/queries";
import {createClient} from "@/lib/supabase/server";

export async function GET(request: Request) {
  const params = new URL(request.url).searchParams;
  const id = params.get("id"), scope = params.get("type");
  if (!id || !isValidAnnouncementId(id) || !isProfileImageScope(scope)) return missingProfileImage();
  try {
    await requireAdminSession();
    const client = await createClient();
    const {data, error} = await client.rpc("admin_profile_image_path_v1", {p_id: id, p_scope: scope});
    return error ? missingProfileImage() : await serveProfileImage(client, data, id, scope);
  } catch {
    return missingProfileImage();
  }
}

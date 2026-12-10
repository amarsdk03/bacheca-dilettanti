import {isValidAnnouncementId} from "@bacheca/announcements/features/annunci/announcement-model";
import {isProfileImageScope} from "@bacheca/announcements/features/profilo/profile-image";
import {missingProfileImage, serveProfileImage} from "@bacheca/announcements/features/profilo/server/profile-images";
import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import {createAdminClient} from "@/lib/supabase/admin";

export async function GET(request: Request) {
  const params = new URL(request.url).searchParams;
  const id = params.get("id"), scope = params.get("type");
  if (!id || !isValidAnnouncementId(id) || !isProfileImageScope(scope)) return missingProfileImage();
  const viewer = await getAuthenticatedViewer();
  const client = createAdminClient();
  const {data, error} = await client.rpc("web_profile_image_path_v1", {p_id: id, p_scope: scope, p_viewer: viewer?.utenteId ?? null});
  return error ? missingProfileImage() : serveProfileImage(client, data, id, scope);
}

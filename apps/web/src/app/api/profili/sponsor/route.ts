import {validStoredImage} from "@bacheca/announcements/features/pubblica-annuncio/server/media-validation";
import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import {loadTeamSponsors} from "@/features/profilo/server/team-sponsors";
import {isSponsorId, TEAM_SPONSOR_BUCKET} from "@/features/profilo/team-sponsors";
import {createAdminClient} from "@/lib/supabase/admin";

const HEADERS = {"Cache-Control": "private, no-store, max-age=0", "X-Content-Type-Options": "nosniff"};
const missing = () => new Response(null, {status: 404, headers: HEADERS});

export async function GET(request: Request) {
	const {searchParams} = new URL(request.url);
	const profileId = searchParams.get("id"), imageId = searchParams.get("image");
	if (!isSponsorId(profileId) || !isSponsorId(imageId)) return missing();
	const admin = createAdminClient();
	const viewer = await getAuthenticatedViewer();
	const snapshot = await loadTeamSponsors(admin, profileId, viewer?.utenteId ?? null);
	const image = snapshot?.items.find(item => item.imageId === imageId);
	if (!image) return missing();
	const {data, error} = await admin.storage.from(TEAM_SPONSOR_BUCKET).download(image.imageId, {}, {cache: "no-store"});
	if (error || !data || !await validStoredImage(data, image.mime)) return missing();
	return new Response(data.stream(), {headers: {...HEADERS, "Content-Type": image.mime}});
}

import "server-only";

import sharp from "sharp";
import {detectAnnouncementImageMime} from "@bacheca/announcements/features/pubblica-annuncio/types/announcementExtras";
import {
	parseTeamSponsorSnapshot, sponsorImageError, TEAM_SPONSOR_BUCKET, type TeamSponsorSave,
} from "@/features/profilo/team-sponsors";
import type {createAdminClient} from "@/lib/supabase/admin";

type AdminClient = ReturnType<typeof createAdminClient>;

export async function loadTeamSponsors(admin: AdminClient, profileId: string, viewer: string | null = null) {
	try {
		const {data, error} = await admin.rpc("get_team_sponsors_v1", {p_profile: profileId, p_viewer: viewer});
		if (error) throw error;
		return parseTeamSponsorSnapshot(data);
	} catch {
		console.error("[team-sponsors] Sponsor list unavailable");
		return null;
	}
}

export async function verifyTeamSponsorImages(admin: AdminClient, authId: string, sponsors: TeamSponsorSave) {
	const {data, error} = await admin.rpc("team_sponsor_uploads_v1", {
		p_auth_id: authId, p_ids: sponsors.items.map(item => item.imageId),
	});
	if (error) throw error;
	const bucket = admin.storage.from(TEAM_SPONSOR_BUCKET);
	return Promise.all(data.map(async ({id, mime}) => {
		const {data: file, error: downloadError} = await bucket.download(id, {}, {cache: "no-store"});
		if (downloadError || !file || sponsorImageError({size: file.size, type: mime})) {
			throw new Error("INVALID_TEAM_SPONSOR_IMAGE");
		}
		const bytes = Buffer.from(await file.arrayBuffer());
		if (detectAnnouncementImageMime(bytes) !== mime) throw new Error("INVALID_TEAM_SPONSOR_IMAGE");
		const metadata = await sharp(bytes).metadata().catch(() => null);
		if (!metadata?.width || !metadata.height || "image/" + metadata.format !== mime) throw new Error("INVALID_TEAM_SPONSOR_IMAGE");
		return id;
	}));
}

export async function cleanupTeamSponsorImages(admin: AdminClient) {
	try {
		const {data, error} = await admin.rpc("cleanup_team_sponsor_images_v1", {p_removed: null});
		if (error) throw error;
		const ids = data.map(item => item.image_id);
		if (!ids.length) return;
		const {error: removeError} = await admin.storage.from(TEAM_SPONSOR_BUCKET).remove(ids);
		if (removeError) throw removeError;
		const {error: acknowledgeError} = await admin.rpc("cleanup_team_sponsor_images_v1", {p_removed: ids});
		if (acknowledgeError) throw acknowledgeError;
	} catch {
		console.error("[team-sponsors] Image cleanup will be retried");
	}
}

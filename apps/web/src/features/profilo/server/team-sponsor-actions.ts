"use server";

import {randomUUID} from "node:crypto";
import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import {isSponsorImageMime, TEAM_SPONSOR_BUCKET} from "@/features/profilo/team-sponsors";
import {createAdminClient} from "@/lib/supabase/admin";
import {cleanupTeamSponsorImages} from "./team-sponsors";

export async function prepareTeamSponsorUpload(mime: unknown) {
	const account = await getAuthenticatedViewer();
	if (!account?.utenteId || !account.registeredAt || !isSponsorImageMime(mime)) return null;
	const admin = createAdminClient();
	await cleanupTeamSponsorImages(admin);
	const id = randomUUID();
	const {data, error: signingError} = await admin.storage.from(TEAM_SPONSOR_BUCKET).createSignedUploadUrl(id, {upsert: false});
	if (signingError || !data) return null;
	const {error} = await admin.rpc("reserve_team_sponsor_image_v1", {p_auth_id: account.authUserId, p_mime: mime, p_id: id});
	return !error ? {id, token: data.token} : null;
}

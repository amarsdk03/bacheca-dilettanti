"use server";

import "server-only";
import {publicContactText} from "@bacheca/announcements/features/annunci/public-contact-text";
import {loadPublicAnnouncementsByIds} from "@/features/annunci/server/queries";
import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import {loadPublicSubprofiles} from "@/features/profili/server/queries";
import {createClient} from "@/lib/supabase/server";
import {
	type InterestHistoryCursor, type InterestHistoryDirection, type InterestHistoryPage, type InterestHistoryReference,
	isInterestHistoryCursor, isInterestHistoryDirection
} from "../history-model";

async function withPublicLabels(page: InterestHistoryPage): Promise<InterestHistoryPage> {
	const profiles = new Set<string>();
	const announcements = new Set<string>();
	for (const item of page.items) {
		for (const {href} of [item.sender, item.target]) {
			const match = href?.match(/^\/dettagli-(profilo|annuncio)\?id=([0-9a-f-]{36})(?:&type=[a-z-]+)?$/);
			if (match) (match[1] === "profilo" ? profiles : announcements).add(match[2]);
		}
	}
	const [profileLabels, announcementLabels] = await Promise.all([
		profiles.size ? loadPublicSubprofiles([...profiles]).catch(() => []) : [],
		announcements.size ? loadPublicAnnouncementsByIds([...announcements]).catch(() => []) : [],
	]);
	const labels = new Map([
		...profileLabels.map(({id, type, title}) => ["/dettagli-profilo?id=" + id + "&type=" + type, title] as const),
		...announcementLabels.map(({id, title}) => ["/dettagli-annuncio?id=" + id, title] as const),
	]);
	const display = ({label, href}: InterestHistoryReference): InterestHistoryReference => {
		const title = href ? labels.get(href) : undefined;
		return {label: publicContactText(title ?? (href ? "Contenuto non disponibile" : label)), href: title ? href : null};
	};
	return {...page, items: page.items.map(item => ({...item, sender: display(item.sender), target: display(item.target)}))};
}

export async function loadInterestHistory(
	direction: InterestHistoryDirection,
	cursor: InterestHistoryCursor | null,
): Promise<{status: "success"; page: InterestHistoryPage} | {status: "unavailable"}> {
	if (!isInterestHistoryDirection(direction) || (cursor !== null && !isInterestHistoryCursor(cursor))) return {status: "unavailable"};
	try {
		const account = await getAuthenticatedViewer();
		if (!account?.utenteId || !account.registeredAt) return {status: "unavailable"};
		const client = await createClient();
		const {data, error} = await client.rpc("my_interest_history", {
			p_direction: direction,
			p_cursor_date: cursor?.date ?? null,
			p_cursor_id: cursor?.id ?? null,
		});
		if (error || !data || typeof data !== "object" || Array.isArray(data) || !Array.isArray(data.items)
			|| data.items.length > 20 || (data.nextCursor !== null && !isInterestHistoryCursor(data.nextCursor))) {
			return {status: "unavailable"};
		}
		return {status: "success", page: await withPublicLabels(data as unknown as InterestHistoryPage)};
	} catch {
		return {status: "unavailable"};
	}
}

"use server";

import {isInteractionId} from "@/features/interazioni/interaction-model";
import {getAnnouncementCardActions, getInterestContext} from "./queries";

export async function loadAnnouncementCardActions(ids: string[]) {
	if (!Array.isArray(ids) || ids.length > 50 || ids.some(id => !isInteractionId(id))) return {};
	if (!ids.length) return {};
	try {
		return await getAnnouncementCardActions([...new Set(ids.map(id => id.toLowerCase()))]);
	} catch {
		return {};
	}
}

export async function openAnnouncementCardInterest(id: string) {
	if (!isInteractionId(id)) return {status: "unavailable"} as const;
	return getInterestContext({kind: "annuncio", id: id.toLowerCase()});
}

import {
	ANNOUNCEMENT_IMAGE_MIME_TYPES, getAnnouncementImageError, isLinkAnnuncioValid
} from "@bacheca/announcements/features/pubblica-annuncio/types/announcementExtras";

export const TEAM_SPONSOR_BUCKET = "immagini_sponsor";
export const MAX_TEAM_SPONSORS = 3;
export const MAX_SPONSOR_NAME = 120;
export type SponsorImageMime = typeof ANNOUNCEMENT_IMAGE_MIME_TYPES[number];
export type TeamSponsor = {id: string; name: string; link: string | null; imageId: string};
export type TeamSponsorImage = TeamSponsor & {mime: SponsorImageMime};
export type TeamSponsorSnapshot = {teamId: string | null; revision: string | null; items: TeamSponsorImage[]};
export type TeamSponsorSave = Omit<TeamSponsorSnapshot, "items"> & {operationId: string; items: TeamSponsor[]};

export function isSponsorId(value: unknown): value is string {
	return typeof value === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(value);
}

export function isSponsorImageMime(value: unknown): value is SponsorImageMime {
	return ANNOUNCEMENT_IMAGE_MIME_TYPES.some(mime => mime === value);
}

export function sponsorImageError(file: Pick<File, "size" | "type">) {
	return file.size === 0 ? "Seleziona un’immagine valida." : getAnnouncementImageError(file);
}

export function sponsorLink(value: string) {
	const link = value.trim();
	if (!isLinkAnnuncioValid(link)) return undefined;
	if (!link) return null;
	const url = new URL(link);
	return url.username || url.password || !isLinkAnnuncioValid(url.href) ? undefined : url.href;
}

export function teamSponsorImageHref(profileId: string, imageId: string) {
	return "/api/profili/sponsor?" + new URLSearchParams({id: profileId, image: imageId});
}

function record(value: unknown): value is Record<string, unknown> {
	return value !== null && typeof value === "object" && !Array.isArray(value);
}

function parseSponsor(value: unknown): TeamSponsor | null {
	if (!record(value) || !isSponsorId(value.id) || !isSponsorId(value.imageId) || typeof value.name !== "string"
		|| (value.link !== null && typeof value.link !== "string")) return null;
	const name = value.name.trim(), link = sponsorLink(value.link ?? "");
	if (!name || name.length > MAX_SPONSOR_NAME || link === undefined) return null;
	return {id: value.id.toLowerCase(), name, link, imageId: value.imageId.toLowerCase()};
}

function isTeamId(value: unknown): value is string {
	return typeof value === "string" && /^[1-9]\d{0,18}$/.test(value)
		&& BigInt(value) <= BigInt("9223372036854775807");
}

export function parseTeamSponsorSave(value: unknown): TeamSponsorSave | null {
	if (!record(value) || !isSponsorId(value.operationId)
		|| (value.teamId !== null && !isTeamId(value.teamId))
		|| (value.revision !== null && !isSponsorId(value.revision))
		|| !Array.isArray(value.items) || value.items.length > MAX_TEAM_SPONSORS) return null;
	const items: TeamSponsor[] = [];
	for (const raw of value.items) {
		const item = parseSponsor(raw);
		if (!item || items.some(({id, imageId}) => id === item.id || imageId === item.imageId)) return null;
		items.push(item);
	}
	return {teamId: value.teamId, revision: value.revision, operationId: value.operationId, items};
}

export function parseTeamSponsorSnapshot(value: unknown): TeamSponsorSnapshot | null {
	if (!record(value) || !isTeamId(value.teamId) || (value.revision !== null && !isSponsorId(value.revision))
		|| !Array.isArray(value.items) || value.items.length > MAX_TEAM_SPONSORS) return null;
	const items: TeamSponsorImage[] = [];
	for (const raw of value.items) {
		const item = parseSponsor(raw);
		if (!item || !record(raw) || !isSponsorImageMime(raw.mime)) return null;
		items.push({...item, mime: raw.mime});
	}
	return {teamId: value.teamId, revision: value.revision, items};
}

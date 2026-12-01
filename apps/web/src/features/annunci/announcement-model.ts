export * from "@bacheca/announcements/features/annunci/announcement-model";

import {ANNOUNCEMENT_DIRECTORY_OPTIONS as allOptions, parseAnnouncementDirectoryQuery as parseDirectoryQuery, type RawAnnouncementSearchParams} from "@bacheca/announcements/features/annunci/announcement-model";
import {isSuspendedProfile} from "@/features/category-availability";

export const ANNOUNCEMENT_DIRECTORY_OPTIONS = allOptions.filter(option => !isSuspendedProfile(option.profileType));

export function parseAnnouncementDirectoryQuery(params: RawAnnouncementSearchParams) {
	const types = Array.isArray(params.type) ? params.type : params.type ? [params.type] : [];
	return parseDirectoryQuery({...params, type: types.filter(type =>
		type === "annuncio_squadra" || ANNOUNCEMENT_DIRECTORY_OPTIONS.some(option => option.value === type)
	)});
}

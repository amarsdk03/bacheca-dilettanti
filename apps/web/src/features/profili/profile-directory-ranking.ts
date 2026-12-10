import type {DirectoryProfile} from "./profile-directory-model";

export interface RankedDirectoryProfile {
	profile: DirectoryProfile;
	completionPercentage: number;
	lastActivityAt: string | null;
}

function activityTime(value: string | null): number {
	const time = value ? Date.parse(value) : NaN;
	return Number.isFinite(time) ? time : 0;
}

export function directoryHash(input: string, initial = 2166136261): number {
	let hash = initial;
	for (let index = 0; index < input.length; index += 1) {
		hash = Math.imul(hash ^ input.charCodeAt(index), 16777619);
	}
	return hash >>> 0;
}

export function sortRankedDirectoryProfiles(profiles: RankedDirectoryProfile[], seed: string): RankedDirectoryProfile[] {
	const prefix = directoryHash(seed);
	const tieBreak = (profile: DirectoryProfile) => directoryHash(`:${profile.id}:${profile.type}`, prefix);
	return profiles.sort((left, right) =>
		right.completionPercentage - left.completionPercentage
		|| activityTime(right.lastActivityAt) - activityTime(left.lastActivityAt)
		|| tieBreak(left.profile) - tieBreak(right.profile)
		|| `${left.profile.id}:${left.profile.type}`.localeCompare(`${right.profile.id}:${right.profile.type}`),
	);
}

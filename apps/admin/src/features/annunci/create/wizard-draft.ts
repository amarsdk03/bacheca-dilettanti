import {migrateCanonicalDraft, type CanonicalDraft} from "./canonical-draft";
import type {AuthorProfile, CreationInput, CreationResult, FieldIssue} from "./contracts";
import {prepareCreationInput} from "./input-defaults";
import {TEAM_OPTIONS, type MockProfileType, type MockTeamType, type MockValues} from "./prototype-model";
import type {DraftData, LocalDraft} from "./store";

export const EMPTY_DRAFT: LocalDraft = {values: {}, image: null};

export function selectCreationDraft({
	mode, whatsappAnalysis, whatsappAuthorMode, userIds, authorEmails, manualAnonymousType,
	authors, profilesByUser, teamTypes, drafts, profileDrafts,
}: Pick<DraftData, "mode" | "whatsappAnalysis" | "whatsappAuthorMode" | "userIds" | "authorEmails" |
	"manualAnonymousType" | "authors" | "profilesByUser" | "teamTypes" | "drafts" | "profileDrafts">) {
	const whatsapp = mode === "whatsapp";
	const userScope = whatsapp ? "whatsapp" : "manual";
	const whatsappTarget = whatsappAnalysis?.target;
	const authorMode = whatsapp ? whatsappAuthorMode : mode;
	const userId = userIds[userScope] ?? "";
	const authorEmail = authorEmails[userScope] ?? "";
	const anonymousType = whatsapp ? whatsappTarget?.profileType ?? "" : manualAnonymousType;
	const user = authors.find(item => item.id === userId);
	const availableProfiles = user?.profiles.filter(item => !whatsapp || item.type === whatsappTarget?.profileType) ?? [];
	const profileKey = `${userScope}:${userId}`;
	const profile = availableProfiles.find(item => item.id === profilesByUser[profileKey]);
	const type = whatsapp ? whatsappTarget?.profileType : authorMode === "registered" ? profile?.type : anonymousType || undefined;
	const authorKey = authorMode === "registered"
		? profile?.id ?? (whatsapp ? `pending:${type}` : "")
		: anonymousType ? `anonymous:${anonymousType}` : "";
	const ownerKey = `${whatsapp ? "whatsapp:" : ""}${authorKey}`;
	const teamType = whatsapp ? whatsappTarget?.teamType ?? TEAM_OPTIONS[0] : teamTypes[ownerKey] ?? TEAM_OPTIONS[0];
	const draftKey = `${ownerKey}:${type === "squadra" ? teamType : "default"}`;
	const profileDraftKey = `${whatsapp ? "whatsapp:" : ""}${anonymousType}`;
	return {
		userScope, whatsappTarget, authorMode, userId, authorEmail, anonymousType, user, availableProfiles, profileKey,
		profile, type, ownerKey, teamType, draftKey, draft: drafts[draftKey] ?? EMPTY_DRAFT,
		profileValues: profileDrafts[profileDraftKey] ?? {},
	};
}

export function resolveCreationDraft(
	draft: LocalDraft, type: MockProfileType | undefined, teamType: MockTeamType,
	profileValues: MockValues, authorMode: CreationInput["authorMode"], profile?: AuthorProfile,
): CanonicalDraft | null {
	if (!type) return draft.canonical ?? null;
	const canonical = draft.canonical ?? migrateCanonicalDraft({
		profileType: type, teamType, profile: profileValues, announcement: draft.values,
	});
	const prepared = prepareCreationInput({
		version: 2, canonical, authorMode, profileType: type, teamType, profile: {}, announcement: draft.values,
		profileId: profile?.id ?? null, submissionId: "", authorized: true, referenceEmail: "", provenance: draft.provenance,
	}).canonical!;
	if (!profile || authorMode !== "registered") return prepared;
	return {
		...prepared,
		profiles: {...prepared.profiles, [type]: {...prepared.profiles[type], ...profile.draft}},
		profileLocations: {...prepared.profileLocations, [type]: profile.locations},
	} as CanonicalDraft;
}

export function creationIssueTab(issues: FieldIssue[]) {
	const first = issues.find(issue => issue.severity === "error");
	return first?.path.startsWith("author.review.") ? "review" : first?.tab;
}

export function isCreationLocked(result: CreationResult | null) {
	return result?.status === "unknown" || result?.status === "conflict" || result?.status === "consumed";
}

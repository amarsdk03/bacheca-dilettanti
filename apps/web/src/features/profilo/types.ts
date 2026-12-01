import type {ProfileDraft, ProfileDrafts, ProfileLocations, ProfileType,} from "@/features/profilo/profile-model";
import type {ProfileSocialLinks, ProfileSocialLinksByType} from "@/features/profilo/profile-social-links";
import type {AnnouncementType} from "@/features/annunci/announcement-model";
import type {DashboardInteractions} from "@/features/interazioni/interaction-model";
import type {TeamSponsorSave, TeamSponsorSnapshot} from "@/features/profilo/team-sponsors";

export type ProfileDashboardSection = "profilo" | "annunci" | "relazioni" | "salvati" | "manifestazioni-interesse" | "impostazioni";

export interface ManagedProfile {
  officialVerified?: boolean;
  adminHidden?: boolean;
	id: string;
	profileId: string;
	type: ProfileType;
	isPrimary: boolean;
	imageUrl: string | null;
	hasCustomImage: boolean;
}

export type AnnouncementVisibility = "visible" | "hidden";
export type AnnouncementFilter = "all" | AnnouncementVisibility;

export interface ManagedAnnouncement {
	id: string;
	announcementType: AnnouncementType | null;
	profileType: ProfileType;
	type: string;
	subtype: string;
	title: string;
	description: string;
	location: string;
	createdAt: string | null;
	level: string | null;
	visibility: AnnouncementVisibility;
	isPrivate: boolean;
	regionSuspended: boolean;
	adminHidden: boolean;
	moderationStatus: string | null;
	moderationInfo: string | null;
}

export interface ProfileEditorSavePayload {
	type: ProfileType;
	draft: ProfileDraft;
	locations: ProfileLocations[ProfileType];
	socialLinks: ProfileSocialLinks;
	sponsors?: TeamSponsorSave;
}

export interface ProfileDashboardData {
	teamSponsors?: TeamSponsorSnapshot | null;
	interactions: DashboardInteractions;
	newsletterSubscribed: boolean;
	invitationCode: string;
	confirmedInvitations: number;
	mainImageUrl: string | null;
	hasMainImage: boolean;
	profiles: ManagedProfile[];
	profileReminders: ProfileType[];
	restrictedProfileAccess: Array<"servizi-consulenze" | "creators">;
	professionalRegions: string[];
	drafts: ProfileDrafts;
	locations: ProfileLocations;
	socialLinks: ProfileSocialLinksByType;
	announcements: ManagedAnnouncement[];
}

export type ProfileMutationResult =
	| {status: "success"; message: string}
	| {status: "error"; message: string};

export type ProfileImageMutationResult =
	| {status: "success"; message: string; imageUrl: string | null}
	| {status: "error"; message: string};

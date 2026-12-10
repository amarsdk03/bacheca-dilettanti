import type {Dispatch, ReactNode, SetStateAction} from "react";
import type {ProfileLocationDraft} from "@bacheca/announcements/features/profilo/profile-model";
import type {AnnouncementDetailsDrafts, AnnouncementValidationErrors} from "@bacheca/announcements/features/pubblica-annuncio/publish-model";

export interface AnnouncementTypeFieldsProps {
	drafts: AnnouncementDetailsDrafts;
	onDraftsChange: Dispatch<SetStateAction<AnnouncementDetailsDrafts>>;
	updateDraft: <Key extends keyof AnnouncementDetailsDrafts, FieldName extends keyof AnnouncementDetailsDrafts[Key]>(
		key: Key, field: FieldName, value: AnnouncementDetailsDrafts[Key][FieldName],
	) => void;
	errors: AnnouncementValidationErrors;
	announcementLocations: ReactNode;
	locations: ProfileLocationDraft[];
	onLocationsChange: (value: ProfileLocationDraft[]) => void;
	allowedRegions?: readonly string[];
}

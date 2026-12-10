import type {ReactNode} from "react";
import type {ProfileDrafts, ProfileDraftUpdater, ProfileLocationDraft, ProfileType} from "@bacheca/announcements/features/profilo/profile-model";
import type {ProfileValidationErrors} from "@bacheca/announcements/features/profilo/profile-required-fields";

export interface ProfileSectionProps<Type extends ProfileType> {
	draft: ProfileDrafts[Type];
	prefix: string;
	onChange: ProfileDraftUpdater;
	profileLocation: ReactNode;
	requiredFields: boolean;
	requiredOnly: boolean;
	errors: ProfileValidationErrors;
}

export type FacilitySectionProps = Omit<ProfileSectionProps<"campi-impianti-sportivi">, "profileLocation" | "requiredOnly"> & {
	locations: ProfileLocationDraft[];
	onLocationsChange: (locations: ProfileLocationDraft[]) => void;
};

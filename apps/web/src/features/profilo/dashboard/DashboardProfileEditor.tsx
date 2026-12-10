import type {ProfileType} from "@/features/profilo/profile-model";
import ProfileEditorDialog from "@/features/profilo/ProfileEditorDialog";
import {saveProfile} from "@/features/profilo/server/actions";
import type {ProfileDashboardData} from "@/features/profilo/types";

export interface DashboardProfileEditorSelection {
	mode: "add" | "edit";
	profileType: ProfileType;
}

export function DashboardProfileEditor({selection, data, onClose}: {
	selection: DashboardProfileEditorSelection;
	data: Pick<ProfileDashboardData, "professionalRegions" | "profiles" | "teamSponsors" | "drafts" | "locations" | "socialLinks">;
	onClose: () => void;
}) {
	return (
		<ProfileEditorDialog
			key={`${selection.mode}:${selection.profileType}`}
			mode={selection.mode}
			professionalRegions={data.professionalRegions}
			profileType={selection.profileType}
			profileId={data.profiles.find(profile => profile.type === "squadra")?.profileId}
			teamSponsors={data.teamSponsors}
			drafts={data.drafts}
			locations={data.locations}
			socialLinks={data.socialLinks}
			onClose={onClose}
			onSave={saveProfile}
		/>
	);
}

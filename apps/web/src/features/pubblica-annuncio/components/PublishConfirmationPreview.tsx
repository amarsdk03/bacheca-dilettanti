import {ExternalNavigationProvider} from "@/components/navigation/ExternalNavigation";
import type {ProfileDrafts, ProfileLocationDraft} from "@/features/profilo/profile-model";
import {buildPublishPreview} from "../announcement-preview";
import type {PublishAnnouncementPayload} from "../publish-model";
import AnnouncementPreviewCard from "./AnnouncementPreviewCard";

export function PublishConfirmationPreview({payload, profileDrafts, profileLocations, imagePreviewUrl, imageName}: {
	payload: PublishAnnouncementPayload;
	profileDrafts: ProfileDrafts;
	profileLocations: ProfileLocationDraft[];
	imagePreviewUrl: string | null;
	imageName: string | null;
}) {
	const preview = buildPublishPreview(payload, profileDrafts, imagePreviewUrl, imageName, profileLocations);
	const announcementCount = payload.announcement.type === "annuncio_squadra_cerca_sponsor"
		? 1
		: Math.max(1, new Set(payload.announcement.locations.map(item => item.regione)).size);

	return <>
		{announcementCount > 1 && <p className="text-sm">Questo invio creerà <strong>{announcementCount} annunci separati</strong>, uno per regione.</p>}
		<ExternalNavigationProvider>
			<AnnouncementPreviewCard preview={preview} />
		</ExternalNavigationProvider>
	</>;
}

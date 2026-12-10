"use client";

import {useState} from "react";
import {Tabs, TabsContent} from "@/components/ui/tabs";
import GradientBackground from "@/components/styling/GradientBackground";
import {useProfileDashboardSection} from "@/features/profilo/useProfileDashboardSection";
import type {ViewerDTO} from "@/features/auth/types";
import type {ProfileDashboardData, ProfileDashboardSection} from "@/features/profilo/types";
import {RelationshipsSection, SavedAnnouncementsSection} from "@/features/interazioni/DashboardSections";
import InterestHistorySection from "@/features/interessi/InterestHistorySection";

import {AccountOverview} from "./dashboard/AccountOverview";
import {AnnouncementsSection} from "./dashboard/AnnouncementsSection";
import {DashboardNavigation} from "./dashboard/DashboardNavigation";
import {DashboardProfileEditor, type DashboardProfileEditorSelection} from "./dashboard/DashboardProfileEditor";
import {ProfilesSection} from "./dashboard/ProfilesSection";
import {SettingsSection} from "./dashboard/SettingsSection";

interface IlTuoProfiloProps {
	viewer: ViewerDTO;
	data: ProfileDashboardData;
	passwordUpdated: boolean;
	initialSection: ProfileDashboardSection;
}

export default function IlTuoProfilo({
	viewer,
	data,
	passwordUpdated,
	initialSection,
}: IlTuoProfiloProps) {
	const {mainImageUrl, hasMainImage, profiles, drafts, locations, announcements} = data;
	const [section, setSection] = useProfileDashboardSection(initialSection);
	// Keep the dialog mounted when browser history changes the active panel.
	const [editor, setEditor] = useState<DashboardProfileEditorSelection | null>(null);

	return (
		<GradientBackground className="profile-dashboard min-h-screen py-6 sm:py-8">
			<div className="relative mx-auto flex max-w-6xl flex-col gap-6 px-4 sm:gap-8 sm:px-6 lg:px-8">
				<header>
					<AccountOverview
						viewer={viewer}
						imageUrl={mainImageUrl}
						hasMainImage={hasMainImage}
						profiles={profiles}
						invitationCode={data.invitationCode}
						confirmedInvitations={data.confirmedInvitations}
					/>
				</header>

				<Tabs
					orientation="horizontal"
					value={section}
					onValueChange={setSection}
					className="min-w-0 gap-6 sm:gap-8"
				>
					<DashboardNavigation section={section} />
					<div className="min-w-0">
						<TabsContent value="profilo">
							<ProfilesSection
								profiles={profiles}
								profileReminders={data.profileReminders}
								restrictedProfileAccess={data.restrictedProfileAccess}
								drafts={drafts}
								locations={locations}
								onEnable={(profileType) => setEditor({mode: "add", profileType})}
								onEdit={(profileType) => setEditor({mode: "edit", profileType})}
							/>
						</TabsContent>
						<TabsContent value="annunci">
							<AnnouncementsSection announcements={announcements} />
						</TabsContent>
						<TabsContent value="salvati">
							<SavedAnnouncementsSection list={data.interactions.savedAnnouncements} />
						</TabsContent>
						<TabsContent value="relazioni">
							<RelationshipsSection followers={data.interactions.followers} following={data.interactions.following} />
						</TabsContent>
						<TabsContent value="manifestazioni-interesse">
							<InterestHistorySection />
						</TabsContent>
						<TabsContent value="impostazioni">
							<SettingsSection
								viewer={viewer}
								passwordUpdated={passwordUpdated}
								initialNewsletterSubscribed={data.newsletterSubscribed}
							/>
						</TabsContent>
					</div>
				</Tabs>
			</div>

			{editor && <DashboardProfileEditor selection={editor} data={data} onClose={() => setEditor(null)} />}
		</GradientBackground>
	);
}

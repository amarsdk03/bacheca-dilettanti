import {HeartIcon, ListChecksIcon, MessageCircleMore, SettingsIcon, UserRoundIcon, UsersIcon} from "lucide-react";
import {TabsList, TabsTrigger} from "@/components/ui/tabs";
import ProfileSectionNavigation from "@/components/navigation/ProfileSectionNavigation";
import type {ProfileDashboardSection} from "@/features/profilo/types";

const DASHBOARD_ITEMS = [
	{value: "profilo", label: "Il tuo profilo", icon: UserRoundIcon},
	{value: "annunci", label: "I tuoi annunci", icon: ListChecksIcon},
	{value: "salvati", label: "Annunci salvati", icon: HeartIcon},
	{value: "relazioni", label: "Follower e seguiti", icon: UsersIcon},
	{value: "manifestazioni-interesse", label: "Manifestazioni d’interesse", icon: MessageCircleMore},
	{value: "impostazioni", label: "Impostazioni", icon: SettingsIcon},
] as const;

export function DashboardNavigation({section}: {section: ProfileDashboardSection}) {
	return (
		<ProfileSectionNavigation activeValue={section} className="profile-dashboard-navigation">
			<TabsList variant="line" className="profile-dashboard-tab-list profile-section-tab-list" aria-label="Sezioni dell’area personale">
				{DASHBOARD_ITEMS.map(({value, label, icon: Icon}) => (
					<TabsTrigger key={value} value={value} data-dashboard-section={value} className="profile-dashboard-tab profile-section-tab">
						<Icon data-icon="inline-start" aria-hidden="true" />
						{label}
					</TabsTrigger>
				))}
			</TabsList>
		</ProfileSectionNavigation>
	);
}

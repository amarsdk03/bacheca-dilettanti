import {MegaphoneIcon, TriangleAlertIcon} from "lucide-react";
import {Alert, AlertDescription, AlertTitle} from "@/components/ui/alert";
import {Empty, EmptyDescription, EmptyHeader, EmptyMedia, EmptyTitle} from "@/components/ui/empty";
import type {AnnouncementDirectoryItem} from "@/features/annunci/announcement-model";
import AnnouncementCard from "../cards/AnnouncementCard";
import {AnnouncementCardActionsProvider} from "../cards/AnnouncementCardActions";

export default function SimilarAnnouncements({announcements, unavailable}: {announcements: AnnouncementDirectoryItem[]; unavailable: boolean}) {
	return (
		<section aria-labelledby="similar-announcements-title" className="flex flex-col gap-4">
			<h2 id="similar-announcements-title" className="font-home-display text-2xl font-medium uppercase">Annunci simili</h2>
			{unavailable ? <Alert variant="destructive">
				<TriangleAlertIcon aria-hidden="true" />
				<AlertTitle>Annunci simili temporaneamente non disponibili</AlertTitle>
				<AlertDescription>Le informazioni dell’annuncio restano consultabili. Riprova più tardi.</AlertDescription>
			</Alert> : announcements.length === 0 ? <Empty className="min-h-56 border bg-card">
				<EmptyHeader><EmptyMedia variant="icon"><MegaphoneIcon aria-hidden="true" /></EmptyMedia>
					<EmptyTitle>Nessun annuncio simile</EmptyTitle>
					<EmptyDescription>Non ci sono ancora altri annunci pubblici dello stesso tipo.</EmptyDescription>
				</EmptyHeader>
			</Empty> : <AnnouncementCardActionsProvider ids={announcements.map(item => item.id)}>
				<ul className="grid gap-4 md:grid-cols-2 xl:grid-cols-3">
					{announcements.map(announcement => <li key={announcement.id} className="min-w-0"><AnnouncementCard announcement={announcement} /></li>)}
				</ul>
			</AnnouncementCardActionsProvider>}
		</section>
	);
}

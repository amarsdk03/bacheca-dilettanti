import Image from "next/image";
import {NetworkIcon} from "lucide-react";
import {Card, CardContent, CardHeader, CardTitle} from "@/components/ui/card";
import {ExternalLink} from "@/components/navigation/ExternalNavigation";
import type {GenericProfileDetail} from "../profile-detail-model";
import ProfileSectionHeading from "./ProfileSectionHeading";

export default function ProfileEcosystemCard({name, sponsors}: {name: string; sponsors?: GenericProfileDetail["sponsors"]}) {
	return <Card className="min-w-0">
		<CardHeader><CardTitle><ProfileSectionHeading icon={NetworkIcon}>Ecosistema {name}</ProfileSectionHeading></CardTitle></CardHeader>
		<CardContent className="flex flex-col items-center gap-4">
			{sponsors ? <ul className="grid w-full gap-3">
				{sponsors.map(({id, name, imageUrl, link}) => {
					const content = <>
						<Image unoptimized src={imageUrl} width={384} height={108} alt="" className="h-24 w-full rounded-md object-contain" />
						<span className="font-semibold wrap-anywhere">{name}</span>
					</>;
					return <li key={id} className="grid gap-2 rounded-lg border p-3 text-center">
						{link ? <ExternalLink href={link} target="_blank" rel="noopener noreferrer" className="grid gap-2 hover:underline">
							{content}<span className="sr-only"> (si apre in una nuova scheda)</span>
						</ExternalLink> : content}
					</li>;
				})}
			</ul> : <>
				<p className="text-center text-sm font-semibold uppercase tracking-widest text-muted-foreground">Powered by</p>
				<Image src="/banner-pubblicita/placeholder.png" sizes="(max-width: 480px) calc(100vw - 2rem), 448px" width={384} height={108} alt="Spazio pubblicitario per sponsor" className="h-auto w-full max-w-md rounded-xl object-contain" />
			</>}
		</CardContent>
	</Card>;
}

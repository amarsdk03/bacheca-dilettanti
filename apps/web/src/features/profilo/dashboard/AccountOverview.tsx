import {useFormStatus} from "react-dom";
import Link from "next/link";
import {ClipboardPenIcon, LoaderCircleIcon, LogOutIcon, ShieldCheckIcon, StarIcon} from "lucide-react";
import {Badge} from "@/components/ui/badge";
import {Button} from "@/components/ui/button";
import {Card, CardDescription, CardFooter, CardHeader} from "@/components/ui/card";
import {signOut} from "@/features/auth/server/actions";
import {isRestrictedProfileType, MAX_PROFILE_COUNT, PROFILE_OPTIONS} from "@/features/profilo/profile-model";
import {type ViewerDTO} from "@/features/auth/types";
import ProfileImageEditor from "@/features/profilo/ProfileImageEditor";
import type {ManagedProfile} from "@/features/profilo/types";
import InviteFriendDialog from "@/features/inviti/InviteFriendDialog";

function LogoutButton() {
	const {pending} = useFormStatus();

	return (
		<Button
			type="submit"
			variant="ghost"
			size="sm"
			disabled={pending}
		>
			{pending ? <LoaderCircleIcon className="animate-spin" data-icon="inline-start" aria-hidden="true" /> : <LogOutIcon data-icon="inline-start" aria-hidden="true" />}
			{pending ? "Logout in corso…" : "Logout"}
		</Button>
	);
}

export function AccountOverview({viewer, imageUrl, hasMainImage, profiles, invitationCode, confirmedInvitations}: {
	viewer: ViewerDTO;
	imageUrl: string | null;
	hasMainImage: boolean;
	profiles: ManagedProfile[];
	invitationCode: string;
	confirmedInvitations: number;
}) {
	const primaryProfile = profiles.find(({isPrimary}) => isPrimary);
	const primaryLabel = PROFILE_OPTIONS.find(({value}) => value === primaryProfile?.type)?.label;

	return (
		<Card className="profile-dashboard-card profile-dashboard-overview">
			<CardHeader className="gap-5 md:grid-cols-[minmax(0,1fr)_auto] md:items-center">
				<div className="flex min-w-0 items-center gap-4 sm:gap-5">
					<ProfileImageEditor
						scope="main"
						imageUrl={imageUrl ?? viewer.avatarUrl}
						hasCustomImage={hasMainImage}
						fallback={<span>{viewer.initials}</span>}
						title="Foto profilo principale"
						description="Questa foto rappresenta il tuo account e può essere usata anche dai sottoprofili senza foto dedicata."
						alt={`Foto profilo di ${viewer.fullName}`}
						avatarClassName="size-16 text-lg sm:size-20 sm:text-xl"
					/>
					<div className="flex min-w-0 flex-col gap-1.5">
						<p className="profile-dashboard-eyebrow">Area personale</p>
						<h1 className="wrap-anywhere text-2xl font-semibold tracking-tight sm:text-3xl">{viewer.fullName}</h1>
						<CardDescription className="break-all">{viewer.email}</CardDescription>
					</div>
				</div>
				<div className="grid gap-2 sm:grid-cols-2 md:grid-cols-1">
					<Button variant={"outline"} render={<Link href="/pubblica-annuncio" />} nativeButton={false} className="min-h-11 px-5">
						<ClipboardPenIcon data-icon="inline-start" className="ms-3" aria-hidden="true" />
						Pubblica annuncio
					</Button>
					<InviteFriendDialog code={invitationCode} confirmedCount={confirmedInvitations} />
				</div>
			</CardHeader>
			<CardFooter className="flex-wrap gap-x-3 gap-y-2">
				<div className="flex min-w-0 flex-1 flex-wrap items-center gap-2">
					<Badge variant="secondary"><ShieldCheckIcon data-icon="inline-start" aria-hidden="true" /> Account autenticato</Badge>
					{primaryLabel && (
						<Badge variant="outline" className="max-w-full" title={`Profilo principale: ${primaryLabel}`}>
							<StarIcon data-icon="inline-start" aria-hidden="true" /><span className="truncate">Principale: {primaryLabel}</span>
						</Badge>
					)}
					<span className="text-xs text-muted-foreground ms-2 mt-0.5"><span className="font-medium text-foreground">{profiles.filter(({type}) => !isRestrictedProfileType(type)).length}/{MAX_PROFILE_COUNT}</span> sottoprofili ordinari{profiles.some(({type}) => isRestrictedProfileType(type)) && ` · ${profiles.filter(({type}) => isRestrictedProfileType(type)).length} riservati`}</span>
				</div>
				<form action={signOut} className="ml-auto"><LogoutButton /></form>
			</CardFooter>
		</Card>
	);
}

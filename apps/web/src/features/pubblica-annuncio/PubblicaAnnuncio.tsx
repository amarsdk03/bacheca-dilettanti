"use client";

import {type ReactNode, useLayoutEffect, useState} from "react";
import Link from "next/link";
import {ClipboardPenIcon, MailCheckIcon} from "lucide-react";

import GradientBackground from "@/components/styling/GradientBackground";
import {Alert, AlertDescription, AlertTitle} from "@/components/ui/alert";
import {Button} from "@/components/ui/button";
import {Card, CardContent} from "@/components/ui/card";
import {Tabs, TabsContent, TabsList, TabsTrigger} from "@/components/ui/tabs";
import {Tooltip, TooltipContent, TooltipTrigger} from "@/components/ui/tooltip";
import AnnouncementDetailsForm, {PrivateContactFields} from "@/features/pubblica-annuncio/components/AnnouncementDetailsForm";
import ConfermaInvioAnnuncio from "@/features/pubblica-annuncio/components/ConfermaInvioAnnuncio";
import PublishProfileStep from "@/features/pubblica-annuncio/components/PublishProfileStep";
import SelezionaTipologiaAnnuncio from "@/features/pubblica-annuncio/components/SelezionaTipologiaAnnuncio";
import type {PublishProfileContext} from "./publish-model";
import {usePublicationWizard} from "./usePublicationWizard";
import {Checkbox} from "@/components/ui/checkbox";
import {getMinorContactNotice} from "@bacheca/announcements/features/pubblica-annuncio/minor-contact-notice";

interface PubblicaAnnuncioProps {
	authenticated: boolean;
	registered: boolean;
	initialEmail: string;
	profileContext: PublishProfileContext | null;
}

function PublishStepTab({value, locked, reason, resetKey, children}: {
	value: string;
	locked: boolean;
	reason: string;
	resetKey: string;
	children: ReactNode;
}) {
	const tab = <TabsTrigger value={value} disabled={locked} className="w-full">{children}</TabsTrigger>;
	if (!locked) return tab;
	return <Tooltip key={resetKey}>
		<TooltipTrigger render={<span className="w-full" />}>{tab}</TooltipTrigger>
		<TooltipContent><p>{reason}</p></TooltipContent>
	</Tooltip>;
}

export default function PubblicaAnnuncio(props: PubblicaAnnuncioProps) {
	const [visit, setVisit] = useState(0);
	useLayoutEffect(() => {
		const resetVisit = () => setVisit((previous) => previous + 1);
		const restoreVisit = (event: PageTransitionEvent) => {
			if (event.persisted) resetVisit();
		};
		window.addEventListener("pageshow", restoreVisit);
		return () => {
			window.removeEventListener("pageshow", restoreVisit);
			// Also runs when Next hides a cached route through Activity.
			resetVisit();
		};
	}, []);
	return <PublishAnnouncementForm key={`${props.profileContext?.profileId ?? props.initialEmail}:${props.registered}:${visit}`} {...props} />;
}

function PublishAnnouncementForm({
	authenticated,
	registered,
	profileContext,
}: PubblicaAnnuncioProps) {
	const {
		step, step1Valid, step2Valid, step3Valid, goToStep, handleTabChange,
		handleProfileTypeChange, handleTeamSubtypeChange, prepareAnnouncementStep, continueToConfirmation,
		profileType, teamSubtype, enabledProfileTypes, authorizedRestrictedProfileTypes, submissionId,
		profileDrafts, profileLocations, profileSocialLinks, profileUnlocked, setProfileUnlocked,
		professionalRegions, updateProfileDraft, updateProfileLocations, updateProfileSocialLinks, profileValidationErrors,
		contacts, setContacts, contactErrors, saveContacts, setSaveContacts,
		allowedAnnouncementRegions, announcementDrafts, setAnnouncementDrafts, announcementTitle, setAnnouncementTitle,
		announcementLocations, setAnnouncementLocations, extras, setExtras,
		announcementImage, announcementImagePreviewUrl, updateAnnouncementImage, announcementValidationErrors, payload,
	} = usePublicationWizard(registered, profileContext);
	const tooltipResetKey = `${profileType}:${teamSubtype ?? ""}`;

	return (
		<GradientBackground className="min-h-screen bg-muted/30 py-16">
			<div className="relative z-10 mx-auto max-w-4xl px-4">
				<section className="mx-auto mb-4 max-w-3xl text-center sm:mb-8" aria-labelledby="publish-title">
					<div className="flex items-center justify-center gap-2">
						<ClipboardPenIcon className="size-7" />
						<h1 id="publish-title" className="text-2xl sm:text-4xl font-semibold tracking-tight text-foreground">Pubblica un annuncio</h1>
					</div>
					<p className="mt-3 text-base text-muted-foreground">
						Scegli la categoria, inserisci le informazioni e pubblica il tuo annuncio.</p>
				</section>

				{registered && enabledProfileTypes.length === 0 && (
					<Alert variant="destructive" className="mb-10">
						<AlertTitle>Nessun sottoprofilo disponibile</AlertTitle>
						<AlertDescription>Abilita o completa un sottoprofilo da <Link href="/il-tuo-profilo?sezione=profilo">Il tuo profilo</Link> prima di pubblicare.</AlertDescription>
					</Alert>
				)}

				<Tabs value={`tab-${step}`} onValueChange={handleTabChange}>
					<TabsList variant="line" className="grid w-full grid-cols-4">
						<TabsTrigger value="tab-1">
							<span className="hidden sm:block">1. Tipo annuncio</span>
							<span className="sm:hidden">Tipo</span>
						</TabsTrigger>
						<PublishStepTab value="tab-2" locked={!step1Valid} reason="Seleziona prima il tipo di annuncio." resetKey={tooltipResetKey}>
							<span className="hidden sm:block">2. Dati profilo</span>
							<span className="sm:hidden">Profilo</span>
						</PublishStepTab>
						<PublishStepTab value="tab-3" locked={!step2Valid} reason="Completa i dati essenziali del profilo." resetKey={tooltipResetKey}>
							<span className="hidden sm:block">3. Dati annuncio</span>
							<span className="sm:hidden">Annuncio</span>
						</PublishStepTab>
						<PublishStepTab value="tab-4" locked={!step3Valid} reason="Completa i dati dell’annuncio." resetKey={tooltipResetKey}>
							<span className="hidden sm:block">4. Conferma e invia</span>
							<span className="sm:hidden">Invia</span>
						</PublishStepTab>
					</TabsList>

					<TabsContent value="tab-1">
						<Card className="my-4 pt-4">
							<CardContent>
								{
									!registered && (
										<div className="mx-auto mb-6 flex items-start gap-3 rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-950">
											<MailCheckIcon className="mt-0.5 size-4 shrink-0" aria-hidden="true" />
											<p>
												<strong>Pubblicazione senza profilo:</strong> prima dell’invio,
												verificheremo il tuo indirizzo email con un codice monouso. Senza
												profilo, è possibile pubblicare <b>massimo 1 annuncio</b> ogni 24 ore: {" "}
												<Link
													href={"/registrati"}
													className={"text-violet-800 underline decoration-violet-400 underline-offset-2"}
												>
													registrati per accedere a tutti i vantaggi!
												</Link>
											</p>
										</div>
									)
								}
								<SelezionaTipologiaAnnuncio
									tipologia={profileType}
									sottotipologia={teamSubtype ?? ""}
									onTipologiaChangeAction={handleProfileTypeChange}
									onSottotipologiaChangeAction={handleTeamSubtypeChange}
									onContinueAction={() => goToStep(2)}
									registered={registered}
										enabledProfileTypes={enabledProfileTypes}
										authorizedRestrictedProfileTypes={authorizedRestrictedProfileTypes}
								/>
							</CardContent>
						</Card>
					</TabsContent>

					<TabsContent value="tab-2">
						<Card className="my-4 pt-6">
							<CardContent className="grid gap-8">
								{profileType && (
									<PublishProfileStep
										key={submissionId}
										profileType={profileType}
										registered={registered}
										unlocked={profileUnlocked}
										onUnlock={() => setProfileUnlocked(true)}
										drafts={profileDrafts}
										locations={profileLocations}
										professionalRegions={professionalRegions}
										onChange={updateProfileDraft}
										onLocationsChange={updateProfileLocations}
										socialLinks={profileSocialLinks[profileType]}
										onSocialLinksChange={(platform, value) => updateProfileSocialLinks(profileType, platform, value)}
										errors={profileValidationErrors}
									/>
								)}
								{profileType && <PrivateContactFields contacts={contacts} onContactsChange={setContacts}
									showMinorContactNotice={getMinorContactNotice(profileType, profileDrafts)} errors={contactErrors} />}
								{profileType && registered && (
									<label className="flex items-center gap-3">
										<Checkbox checked={saveContacts} onCheckedChange={setSaveContacts} />
										Usa questi recapiti per i prossimi annunci di questo sottoprofilo
									</label>
								)}
								<div className="flex justify-between gap-3">
									<Button variant="outline" onClick={() => goToStep(1)}>Indietro</Button>
									<Button onClick={prepareAnnouncementStep}>Avanti</Button>
								</div>
							</CardContent>
						</Card>
					</TabsContent>

					<TabsContent value="tab-3">
						<Card className="my-4 pt-6">
							<CardContent className="grid gap-8">
								{profileType && (
									<AnnouncementDetailsForm
										showPrivateContacts={false}
										key={submissionId}
										allowedRegions={allowedAnnouncementRegions}
										profileType={profileType}
										teamSubtype={teamSubtype}
										announcementTitle={announcementTitle}
										onAnnouncementTitleChange={setAnnouncementTitle}
										drafts={announcementDrafts}
										onDraftsChange={setAnnouncementDrafts}
										locations={announcementLocations}
										onLocationsChange={setAnnouncementLocations}
										contacts={contacts}
										onContactsChange={setContacts}
										registered={registered}
										showMinorContactNotice={getMinorContactNotice(profileType, profileDrafts)}
										extras={extras}
										onExtrasChange={setExtras}
										image={announcementImage}
										onImageChange={updateAnnouncementImage}
										errors={announcementValidationErrors}
									/>
								)}
								<div className="flex justify-between gap-3">
									<Button variant="outline" onClick={() => goToStep(2)}>Indietro</Button>
									<Button onClick={continueToConfirmation}>Avanti</Button>
								</div>
							</CardContent>
						</Card>
					</TabsContent>

					<TabsContent value="tab-4">
						<Card className="my-4 pt-6">
							<CardContent>
								{payload && profileType && <ConfermaInvioAnnuncio key={submissionId} payload={payload} image={announcementImage} imagePreviewUrl={announcementImagePreviewUrl} profileDrafts={profileDrafts} profileLocations={profileLocations[profileType]} authenticated={authenticated} registered={registered} onEditStep={goToStep} />}
							</CardContent>
						</Card>
					</TabsContent>
				</Tabs>
			</div>
		</GradientBackground>
	);
}

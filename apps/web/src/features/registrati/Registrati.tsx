"use client";

import {type SubmitEvent, useActionState, useEffect, useRef, useState} from "react";
import {useFormStatus} from "react-dom";
import {ArrowLeftIcon, ArrowRightIcon, CheckIcon, CircleAlertIcon, UserPlusIcon} from "lucide-react";
import {Alert, AlertDescription, AlertTitle} from "@/components/ui/alert";
import {Badge} from "@/components/ui/badge";
import {Button} from "@/components/ui/button";
import {CardContent, CardDescription, CardFooter, CardHeader, CardTitle} from "@/components/ui/card";
import {Spinner} from "@/components/ui/spinner";
import {getProfileRequiredFieldErrors} from "@/features/profilo/profile-required-fields";
import {signUpWithPassword} from "@/features/auth/server/actions";
import {createProfileDrafts, createProfileLocations, PROFILE_OPTIONS, type ProfileDrafts, type ProfileLocationDraft, type ProfileType} from "@/features/profilo/profile-model";
import {type AuthActionState, INITIAL_AUTH_STATE} from "@/features/auth/types";
import {createPrimaryRegistrationPayload, type RegistrableProfileType} from "@/features/registrati/registration-payload";
import {cn} from "@/lib/utils";
import {AccountStep} from "./AccountStep";
import {ProfileTypesStep} from "./ProfileTypesStep";
import {ProfileDataStep} from "./ProfileDataStep";
import {useRegistrationAccount} from "./useRegistrationAccount";
import {useRegistrationProfiles} from "./useRegistrationProfiles";

interface RegistratiProps {
	nextPath: string;
	existingSessionEmail: string | null;
	initialInviteCode: string;
}

type RegistrationStep = 1 | 2 | 3;

const STEPS = ["Account", "Tipo di profilo", "Dati profilo"] as const;

function SubmitButton({consentAccepted}: {consentAccepted: boolean}) {
	const {pending} = useFormStatus();

	return (
		<Button type="submit" size="lg" disabled={pending || !consentAccepted} aria-busy={pending}>
			{pending ? <Spinner data-icon="inline-start" aria-hidden="true" /> : <UserPlusIcon data-icon="inline-start" />}
			{pending ? "Creazione in corso…" : "Crea account"}
		</Button>
	);
}

function RegistrationProgress({step}: {step: RegistrationStep}) {
	return (
		<nav aria-label="Avanzamento registrazione" className="mx-auto w-full max-w-lg">
			<ol className="grid grid-cols-3 gap-2">
				{STEPS.map((label, index) => {
					const stepNumber = (index + 1) as RegistrationStep;
					const completed = stepNumber < step;
					const current = stepNumber === step;

					return (
						<li
							key={label}
							aria-current={current ? "step" : undefined}
							className="flex min-w-0 flex-col items-center gap-1.5 text-center"
						>
							<Badge variant={stepNumber <= step ? "default" : "outline"} className="size-7 justify-center rounded-full p-0">
								{completed ? <CheckIcon aria-label="Completato" /> : stepNumber}
							</Badge>
							<span className={cn("truncate text-xs", current ? "font-medium text-foreground" : "text-muted-foreground")}>{label}</span>
						</li>
					);
				})}
			</ol>
		</nav>
	);
}

export default function Registrati({nextPath, existingSessionEmail, initialInviteCode}: RegistratiProps) {
	const [state, formAction] = useActionState(signUpWithPassword, INITIAL_AUTH_STATE);
	const [step, setStep] = useState<RegistrationStep>(1);
	const [legalAccepted, setLegalAccepted] = useState(false);
	const [newsletterSubscribed, setNewsletterSubscribed] = useState(false);
	const [legalConsentError, setLegalConsentError] = useState<string>();
	const [profileDrafts, setProfileDrafts] = useState(createProfileDrafts);
	const [profileLocations, setProfileLocations] = useState(createProfileLocations);
	const [profileValidationVisible, setProfileValidationVisible] = useState<Partial<Record<RegistrableProfileType, boolean>>>({});
	const [handledServerError, setHandledServerError] = useState<AuthActionState | null>(null);

	const registrationHeaderRef = useRef<HTMLDivElement>(null);
	const formRef = useRef<HTMLFormElement>(null);
	const hasUnhandledServerError = state.status === "error" && state !== handledServerError;
	const visibleStep = hasUnhandledServerError ? state.step ?? 1 : step;
	const scrollToHeader = () => {
		const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
		registrationHeaderRef.current?.scrollIntoView({behavior: reduce ? "instant" : "smooth", block: "start"});
	};
	useEffect(() => {
		if (!hasUnhandledServerError) return;
		const form = formRef.current;
		const field = form?.querySelector<HTMLElement>('[aria-invalid="true"]:is(input, select, textarea, button)');
		(field ?? form?.querySelector<HTMLElement>("[data-registration-error]"))?.focus();
	}, [hasUnhandledServerError, state]);

	const acknowledgeServerError = () => {
		if (!hasUnhandledServerError) return;
		setHandledServerError(state);
		setStep(visibleStep);
	};

	const accountModel = useRegistrationAccount(existingSessionEmail, initialInviteCode, acknowledgeServerError);
	const profiles = useRegistrationProfiles(acknowledgeServerError);
	const {
		account, clientFieldErrors, verifiedSessionEmail, registeredEmail, requestEmailRecovery, validateAccountStep,
		registrationEmailStatus, resolvedEmail, normalizedAccountEmail, emailRecoveryBusy, verifyRecoveryCode, emailLocked,
	} = accountModel;
	const {
		currentProfileType, primaryProfileType, selectedProfileTypes, registrableProfileTypes, selectedProfilesInCatalogOrder,
		setProfileSelectionError, setShowPrimaryProfileError, validateSelection,
	} = profiles;
	const currentProfile = PROFILE_OPTIONS.find(option => option.value === currentProfileType);
	const fieldErrors = {
		...(hasUnhandledServerError ? state.fieldErrors : {}),
		...clientFieldErrors,
	};
	const currentProfileErrors = currentProfileType && profileValidationVisible[currentProfileType]
		? getProfileRequiredFieldErrors(
			currentProfileType,
			profileDrafts[currentProfileType],
			profileLocations[currentProfileType],
		)
		: {};
	const serverRequiresEmailRecovery = hasUnhandledServerError && state.reason === "email_verification_required";
	const emailAlreadyRegistered = registeredEmail || (hasUnhandledServerError && state.reason === "already_registered");
	const registrationPayload = createPrimaryRegistrationPayload(
		selectedProfilesInCatalogOrder,
		primaryProfileType,
		profileDrafts,
		profileLocations,
		legalAccepted,
		newsletterSubscribed,
		account.inviteCode,
	);

	const advanceFromAccount = () => {
		setStep(2);
		scrollToHeader();
	};

	const continueFromAccount = async () => {
		acknowledgeServerError();
		if (verifiedSessionEmail && !serverRequiresEmailRecovery) {
			if (validateAccountStep()) advanceFromAccount();
			return;
		}
		await requestEmailRecovery(true);
		requestAnimationFrame(() => formRef.current
			?.querySelector<HTMLElement>('input[aria-invalid="true"]:not(:disabled)')?.focus());
	};

	const continueFromProfileTypes = () => {
		acknowledgeServerError();
		if (!validateSelection()) return;

		setProfileSelectionError(undefined);
		setShowPrimaryProfileError(false);
		setStep(3);
		scrollToHeader();
	};

	const updateProfileDraft = <
		Type extends ProfileType,
		Field extends keyof ProfileDrafts[Type],
	>(type: Type, field: Field, value: ProfileDrafts[Type][Field]) => {
		acknowledgeServerError();
		setProfileDrafts((previous) => ({
			...previous,
			[type]: {...previous[type], [field]: value},
		}) as ProfileDrafts);
	};

	const updateProfileLocations = (type: ProfileType, locations: ProfileLocationDraft[]) => {
		acknowledgeServerError();
		setProfileLocations((previous) => ({...previous, [type]: locations}));
	};

	const goBack = () => {
		acknowledgeServerError();
		setStep(visibleStep === 3 ? 2 : 1);
		scrollToHeader();
	};

	const handleSubmit = (event: SubmitEvent<HTMLFormElement>) => {
		if (visibleStep === 1) {
			event.preventDefault();
			if (registrationEmailStatus === "sent" && resolvedEmail === normalizedAccountEmail) {
				void verifyRecoveryCode();
			} else if (!emailRecoveryBusy) {
				void continueFromAccount();
			}
			return;
		}

		acknowledgeServerError();
		if (!validateAccountStep()) {
			event.preventDefault();
			setStep(1);
			return;
		}

		if (!validateSelection() || !currentProfileType) {
			event.preventDefault();
			setStep(2);
			return;
		}
		const errors = getProfileRequiredFieldErrors(
			currentProfileType, profileDrafts[currentProfileType], profileLocations[currentProfileType],
		);
		if (Object.keys(errors).length > 0) {
			event.preventDefault();
			setProfileValidationVisible(previous => ({...previous, [currentProfileType]: true}));
			setStep(3);
			scrollToHeader();
			return;
		}

		if (!legalAccepted) {
			event.preventDefault();
			setLegalConsentError("Per creare l’account devi accettare Termini di servizio, Privacy policy e Cookie policy.");
			setStep(3);
			scrollToHeader();
			return;
		}

		if (!registrationPayload) {
			event.preventDefault();
			setProfileSelectionError("Rivedi la selezione dei profili e riprova.");
			setStep(2);
		}
	};

	const title = visibleStep === 1
		? "Crea il tuo account"
		: visibleStep === 2
			? "Scegli i tuoi profili"
			: currentProfile?.label ?? "Completa i tuoi profili";
	const description = visibleStep === 1
		? verifiedSessionEmail
			? "Completa l’account verificato scegliendo una password."
			: "Verifica la tua email per iniziare la registrazione."
		: visibleStep === 2
			? "Seleziona le categorie che rappresentano meglio i tuoi interessi e obiettivi."
			: "Compila i dati essenziali indicati. I campi facoltativi potranno essere modificati anche in seguito.";

	// noinspection PointlessBooleanExpressionJS
	return (
		<form ref={formRef} action={formAction} onSubmit={handleSubmit} className="flex w-full flex-col gap-6">
			<input
				type="hidden"
				name="registrationPayload"
				value={registrationPayload ? JSON.stringify(registrationPayload) : ""}
			/>
			{visibleStep !== 1 && (
				<>
					<input type="hidden" name="email" value={account.email} />
					<input type="hidden" name="password" value={account.password} />
					<input type="hidden" name="confirmPassword" value={account.confirmPassword} />
				</>
			)}

			<CardHeader
				ref={registrationHeaderRef}
				className="scroll-mt-4 flex flex-col items-stretch gap-6"
			>
				<RegistrationProgress step={visibleStep} />
				<div className="flex flex-col gap-1 text-center mb-4">
					<CardTitle>
						<h1 className="text-2xl font-medium">{title}</h1>
					</CardTitle>
					<CardDescription className="text-balance">{description}</CardDescription>
				</div>
			</CardHeader>

			<CardContent>
				{hasUnhandledServerError && state.message && (
					<Alert variant="destructive" className="mb-6" aria-live="polite" tabIndex={-1} data-registration-error>
						<CircleAlertIcon aria-hidden="true" />
						<AlertTitle>Registrazione non completata</AlertTitle>
						<AlertDescription>{state.message}</AlertDescription>
					</Alert>
				)}
				{visibleStep === 1 && <AccountStep model={accountModel} nextPath={nextPath} fieldErrors={fieldErrors} emailAlreadyRegistered={emailAlreadyRegistered} />}
				{visibleStep === 2 && <ProfileTypesStep model={profiles} />}
				{visibleStep === 3 && currentProfileType && (
					<ProfileDataStep
						form={{
							type: currentProfileType,
							mode: "registration",
							drafts: profileDrafts,
							locations: profileLocations,
							onChange: updateProfileDraft,
							onLocationsChange: updateProfileLocations,
							errors: currentProfileErrors,
						}}
						legalAccepted={legalAccepted}
						legalConsentError={legalConsentError}
						newsletterSubscribed={newsletterSubscribed}
						onLegalChange={value => {
							setLegalAccepted(value);
							setLegalConsentError(undefined);
						}}
						onNewsletterChange={setNewsletterSubscribed}
					/>
				)}
			</CardContent>

			<CardFooter className={cn("flex-wrap gap-3", visibleStep === 1 ? "justify-end" : "justify-between")}>
				{visibleStep > 1 && (
					<Button type="button" variant="outline" size="lg" onClick={goBack}>
						<ArrowLeftIcon data-icon="inline-start" />
						Indietro
					</Button>
				)}
				{visibleStep === 1 && registrationEmailStatus !== "sent" && registrationEmailStatus !== "verifying" && !(registrationEmailStatus === "checking" && resolvedEmail === normalizedAccountEmail) && (
					<Button type="button" size="lg" onClick={continueFromAccount} disabled={emailRecoveryBusy} aria-busy={registrationEmailStatus === "checking"}>
						{registrationEmailStatus === "checking" && <Spinner data-icon="inline-start" aria-hidden="true" />}
						{registrationEmailStatus === "checking" ? "Verifica email…" : emailLocked ? "Continua" : "Richiedi codice"}
						{registrationEmailStatus !== "checking" && <ArrowRightIcon data-icon="inline-end" />}
					</Button>
				)}
				{visibleStep === 2 && (selectedProfileTypes.length === 0 || registrableProfileTypes.length > 0) && (
					<Button type="button" size="lg" onClick={continueFromProfileTypes}>
						Continua
						<ArrowRightIcon data-icon="inline-end" />
					</Button>
				)}
				{visibleStep === 3 && <SubmitButton consentAccepted={legalAccepted} />}
			</CardFooter>
		</form>
	);
}

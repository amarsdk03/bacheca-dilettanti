"use client";

import {createContext, type FormEvent, type ReactNode, type RefObject, useContext, useId, useRef, useState} from "react";
import Link from "next/link";
import {useRouter} from "next/navigation";
import {LoaderCircleIcon, MessageCircleMore} from "lucide-react";
import {
	AlertDialog,
	AlertDialogCancel,
	AlertDialogContent,
	AlertDialogDescription,
	AlertDialogFooter,
	AlertDialogHeader,
	AlertDialogTitle,
	AlertDialogTrigger
} from "@/components/ui/alert-dialog";
import {Alert, AlertDescription} from "@/components/ui/alert";
import {Button} from "@/components/ui/button";
import {Checkbox} from "@/components/ui/checkbox";
import {
	Field,
	FieldContent,
	FieldDescription,
	FieldError,
	FieldGroup,
	FieldLabel,
	FieldLegend,
	FieldSet
} from "@/components/ui/field";
import {Input} from "@/components/ui/input";
import {Textarea} from "@/components/ui/textarea";
import SubprofileSelect from "@/features/profilo/SubprofileSelect";
import type {ProfileType} from "@/features/profilo/profile-model";
import {toast} from "@/components/ui/toast";
import {
	INTEREST_MESSAGE_LIMIT,
	INTEREST_MESSAGE_LIMIT_ERROR,
	INTEREST_OWNERSHIP_CONSENT,
	INTEREST_SHARING_CONSENT,
	type InterestContext,
	type InterestField,
	type InterestResult,
	type InterestTarget,
	interestMessageLength,
	validateInterestForm
} from "./interest-model";
import {submitInterest} from "./server/actions";

import {CONTACT_EMAIL, CONTACT_PHONE} from "@/const/contactConstants";

const InterestAvailabilityContext = createContext<string | null>(null);

export function InterestDialogTrigger({inline = false, section = false}: {inline?: boolean; section?: boolean}) {
	const label = useContext(InterestAvailabilityContext);
	if (!label) return inline ? <span>Manifesta interesse</span> : null;
	const trigger = (
		<AlertDialogTrigger render={<Button type="button" variant={inline ? "link" : "default"} className={inline ? "h-auto p-0 align-baseline [font-size:inherit]" : "min-h-11 gap-2 px-4"} />}>
			{!inline && <MessageCircleMore className="ms-1.5" data-icon="inline-start" aria-hidden="true" />}{label}
		</AlertDialogTrigger>
	);
	return section ? (
		<section aria-label="Contatta" className="grid gap-3 rounded-xl border bg-card p-4">
			<h2 className="font-home-display text-xl uppercase">Contatta</h2>
			{trigger}
		</section>
	) : trigger;
}

export function InterestDialogProvider({target, context, href, children, title, initiallyOpen = false, returnFocus, onDismiss}: {
	title?: string; target: InterestTarget; context: InterestContext; href: string; children?: ReactNode;
	initiallyOpen?: boolean; returnFocus?: RefObject<HTMLElement | null>; onDismiss?: () => void;
}) {
	const id = useId();
	const router = useRouter();
	const [open, setOpen] = useState(initiallyOpen);
	const [pending, setPending] = useState(false);
	const inFlight = useRef(false);
	const profiles = context.status === "ready" ? context.profiles : [];
	const defaultProfile = profiles.find((profile) => profile.isPrimary)?.type ?? profiles[0]?.type ?? "";
	const [profileType, setProfileType] = useState<ProfileType | "">(defaultProfile);
	const defaults = profiles.find(profile => profile.type === defaultProfile)?.contacts;
	const [email, setEmail] = useState(defaults?.email ?? "");
	const [phone, setPhone] = useState(defaults?.phone ?? "");
	const [message, setMessage] = useState("");
	const [ownershipConsent, setOwnershipConsent] = useState(false);
	const [sharingConsent, setSharingConsent] = useState(false);
	const [result, setResult] = useState<InterestResult | null>(null);
	const status = result?.status === "guest" || result?.status === "registration-required" ? result.status : context.status;
	const errors: Partial<Record<InterestField, string>> = result?.status === "error" ? result.fieldErrors ?? {} : {};
	const messageLength = interestMessageLength(message);
	const messageError = messageLength > INTEREST_MESSAGE_LIMIT ? INTEREST_MESSAGE_LIMIT_ERROR : errors.message;
	const inputId = (name: string) => `${id}-${name}`;
	const onOpenChangeComplete = (isOpen: boolean) => {if (!isOpen) onDismiss?.();};

	function changeOpen(next: boolean) {
		if (inFlight.current) return;
		setOpen(next);
		if (next) {
			setProfileType(defaultProfile);
			setEmail(defaults?.email ?? "");
			setPhone(defaults?.phone ?? "");
			setMessage("");
			setOwnershipConsent(false);
			setSharingConsent(false);
			setResult(null);
		}
	}

	async function send(event: FormEvent<HTMLFormElement>) {
		event.preventDefault();
		if (inFlight.current) return;
		const form = new FormData(event.currentTarget);
		const {fieldErrors} = validateInterestForm(form);
		if (Object.keys(fieldErrors).length) {
			setResult({status: "error", message: "Controlla i campi indicati.", fieldErrors});
			return;
		}
		inFlight.current = true;
		setPending(true);
		setResult(null);
		try {
			const response = await submitInterest(target, form);
			setResult(response);
			if (response.status === "success") {
				setOpen(false);
				toast.add({type: "success", title: response.awaitingModeration
					? "Manifestazione in attesa di approvazione"
					: "Manifestazione di interesse inviata"});
			}
		} catch {
			setResult({status: "error", message: "Non è stato possibile inviare la manifestazione di interesse. Riprova tra poco."});
		} finally {
			inFlight.current = false;
			setPending(false);
		}
	}

	if (context.status === "unavailable") return <InterestAvailabilityContext.Provider value={null}>{children}</InterestAvailabilityContext.Provider>;
	if (context.status === "bacheca" && target.kind === "annuncio") {
		const message = `Buongiorno, vorrei informazioni sull’annuncio “${title ?? ""}” (UUID ${target.id}).`;
		return <InterestAvailabilityContext.Provider value="Contatti per questo annuncio">
			<AlertDialog open={open} onOpenChange={changeOpen} onOpenChangeComplete={onOpenChangeComplete}>{children}<AlertDialogContent finalFocus={returnFocus}>
				<AlertDialogHeader><AlertDialogTitle>Contatti per questo annuncio</AlertDialogTitle>
				<AlertDialogDescription>Contatta Bacheca Dilettanti indicando il titolo e il codice dell’annuncio.</AlertDialogDescription></AlertDialogHeader>
				<a href={`mailto:${CONTACT_EMAIL}`}>{CONTACT_EMAIL}</a>
				<a href={`tel:${CONTACT_PHONE}`}>{CONTACT_PHONE}</a>
				<p>{message}</p>
				<AlertDialogFooter><AlertDialogCancel>Chiudi</AlertDialogCancel><Button onClick={async () => {
					try { await navigator.clipboard.writeText(message); toast.add({type: "success", title: "Messaggio copiato"}); }
					catch { toast.add({type: "error", title: "Seleziona e copia il messaggio mostrato"}); }
				}}>Copia messaggio</Button></AlertDialogFooter>
			</AlertDialogContent></AlertDialog>
		</InterestAvailabilityContext.Provider>;
	}
	const dialog = (
		<AlertDialog open={open} onOpenChange={changeOpen} onOpenChangeComplete={onOpenChangeComplete}>
			{children}
			<AlertDialogContent finalFocus={returnFocus} size="lg" className="max-h-[calc(100dvh-2rem)] overflow-y-auto data-[size=lg]:sm:max-w-lg data-[size=lg]:lg:max-w-lg">
				<AlertDialogHeader>
					<AlertDialogTitle>Manifesta interesse</AlertDialogTitle>
					<AlertDialogDescription>{status === "guest" ? "Accedi per manifestare il tuo interesse!" : "Scegli il tuo profilo e il contatto da condividere con il destinatario."}</AlertDialogDescription>
				</AlertDialogHeader>
				{status === "ready" ? (
					<form onSubmit={send} noValidate aria-busy={pending} className="flex flex-col gap-5">
						<FieldGroup>
							<Field data-disabled={pending || profiles.length === 1} data-invalid={Boolean(errors.profileType)}>
								<FieldLabel htmlFor={inputId("profile")}>Con quale profilo vuoi manifestare interesse?</FieldLabel>
								<input type="hidden" name="profileType" value={profileType} />
								<SubprofileSelect profiles={profiles} value={profileType} onValueChange={value => {
                                    const next = profiles.find(profile => profile.type === value)?.contacts;
                                    setProfileType(value ?? "");
                                    setEmail(next?.email ?? "");
                                    setPhone(next?.phone ?? "");
                                    setResult(null);
                                }}
									disabled={pending || profiles.length === 1} id={inputId("profile")} label="Con quale profilo vuoi manifestare interesse?"
									invalid={Boolean(errors.profileType)} describedBy={errors.profileType ? inputId("profile-error") : undefined} />
								<FieldError id={inputId("profile-error")}>{errors.profileType}</FieldError>
							</Field>
							<FieldSet disabled={pending}>
								<FieldLegend variant="label">Quale contatto vuoi condividere?</FieldLegend>
								<FieldDescription id={inputId("contacts-description")}>Inserisci almeno un contatto tra email e telefono.</FieldDescription>
								<FieldGroup>
									<Field data-invalid={Boolean(errors.email || errors.contacts)}>
										<FieldLabel htmlFor={inputId("email")}>Indirizzo email</FieldLabel>
										<Input id={inputId("email")} name="email" type="email" maxLength={254} value={email} onChange={(event) => setEmail(event.target.value)} aria-invalid={Boolean(errors.email || errors.contacts)} aria-describedby={`${inputId("contacts-description")} ${inputId("email-error")} ${inputId("contacts-error")}`} />
										<FieldError id={inputId("email-error")}>{errors.email}</FieldError>
									</Field>
									<Field data-invalid={Boolean(errors.phone || errors.contacts)}>
										<FieldLabel htmlFor={inputId("phone")}>Telefono</FieldLabel>
										<Input id={inputId("phone")} name="phone" type="tel" maxLength={40} value={phone} onChange={(event) => setPhone(event.target.value)} aria-invalid={Boolean(errors.phone || errors.contacts)} aria-describedby={`${inputId("contacts-description")} ${inputId("phone-error")} ${inputId("contacts-error")}`} />
										<FieldError id={inputId("phone-error")}>{errors.phone}</FieldError>
									</Field>
								</FieldGroup>
								<FieldError id={inputId("contacts-error")}>{errors.contacts}</FieldError>
							</FieldSet>
							<Field data-invalid={Boolean(messageError)} data-disabled={pending}>
								<FieldLabel htmlFor={inputId("message")}>Messaggio <span className="font-normal text-muted-foreground">(facoltativo)</span></FieldLabel>
								<Textarea id={inputId("message")} name="message" value={message} rows={3} disabled={pending}
									onChange={event => setMessage(event.target.value)} aria-invalid={Boolean(messageError)}
									aria-describedby={`${inputId("message-count")} ${inputId("message-error")}`} />
								<FieldDescription id={inputId("message-count")}>{messageLength}/{INTEREST_MESSAGE_LIMIT} caratteri</FieldDescription>
								<FieldError id={inputId("message-error")}>{messageError}</FieldError>
							</Field>
							<FieldSet disabled={pending}>
								<FieldLegend variant="label">Conferme obbligatorie</FieldLegend>
								<FieldGroup>
									{([
										["ownershipConsent", ownershipConsent, setOwnershipConsent, INTEREST_OWNERSHIP_CONSENT],
										["sharingConsent", sharingConsent, setSharingConsent, INTEREST_SHARING_CONSENT],
									] as const).map(([name, checked, onCheckedChange, label]) => (
										<Field key={name} orientation="horizontal" data-invalid={Boolean(errors[name])}>
											<Checkbox id={inputId(name)} name={name} value="on" checked={checked} onCheckedChange={onCheckedChange} required disabled={pending} aria-invalid={Boolean(errors[name])} aria-describedby={errors[name] ? inputId(`${name}-error`) : undefined} />
											<FieldContent><FieldLabel htmlFor={inputId(name)}>{label}</FieldLabel><FieldError id={inputId(`${name}-error`)}>{errors[name]}</FieldError></FieldContent>
										</Field>
									))}
								</FieldGroup>
							</FieldSet>
						</FieldGroup>
						{result?.status === "error" && !result.fieldErrors && <Alert variant="destructive"><AlertDescription role="alert">{result.message}</AlertDescription></Alert>}
						<AlertDialogFooter>
							<AlertDialogCancel disabled={pending}>Annulla</AlertDialogCancel>
							<Button type="submit" disabled={pending || !ownershipConsent || !sharingConsent}>
								{pending ? <LoaderCircleIcon data-icon="inline-start" className="animate-spin" aria-hidden="true" /> : <MessageCircleMore data-icon="inline-start" aria-hidden="true" />}{pending ? "Invio…" : "Invia"}
							</Button>
						</AlertDialogFooter>
					</form>
				) : (
					<>
						{status !== "guest" && <Alert><AlertDescription>{status === "registration-required" ? "Completa la registrazione per manifestare interesse." : status === "profile-required" ? "Crea un sottoprofilo per manifestare interesse." : "Non è stato possibile caricare il modulo. Riprova tra poco."}</AlertDescription></Alert>}
						<AlertDialogFooter>
							<AlertDialogCancel>Chiudi</AlertDialogCancel>
							{status === "error" ? <Button onClick={() => router.refresh()}>Riprova</Button> : <Button nativeButton={false} render={<Link href={status === "guest" ? `/accedi?${new URLSearchParams({next: href})}` : status === "registration-required" ? "/registrati" : "/il-tuo-profilo"} />}>{status === "guest" ? "Accedi" : status === "registration-required" ? "Completa registrazione" : "Completa profilo"}</Button>}
						</AlertDialogFooter>
					</>
				)}
			</AlertDialogContent>
		</AlertDialog>
	);
	return <InterestAvailabilityContext.Provider value="Manifesta interesse">{dialog}</InterestAvailabilityContext.Provider>;
}

export default function InterestDialog({target, context, href}: {target: InterestTarget; context: InterestContext; href: string}) {
	return <InterestDialogProvider target={target} context={context} href={href}><InterestDialogTrigger /></InterestDialogProvider>;
}

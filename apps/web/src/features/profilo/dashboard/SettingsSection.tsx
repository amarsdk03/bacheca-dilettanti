import BrowserNotificationSettings from "@/features/notifiche/BrowserNotificationSettings";
import {useActionState} from "react";
import {useFormStatus} from "react-dom";
import {
	BadgeCheckIcon,
	InfoIcon,
	KeyRoundIcon,
	LoaderCircleIcon,
	MailIcon,
	ShieldCheckIcon,
	UserRoundIcon,
} from "lucide-react";
import {Alert, AlertDescription, AlertTitle} from "@/components/ui/alert";
import {Button} from "@/components/ui/button";
import {Card, CardContent, CardDescription, CardFooter, CardHeader, CardTitle} from "@/components/ui/card";
import {requestCurrentUserPasswordReset} from "@/features/auth/server/actions";
import {INITIAL_AUTH_STATE, type ViewerDTO} from "@/features/auth/types";

import {FaqSection} from "./FaqSection";
import {formatDate} from "./format-date";
import {NewsletterPreference} from "./NewsletterPreference";

function PasswordResetButton() {
	const {pending} = useFormStatus();

	return (
		<Button type="submit" disabled={pending} className="min-h-10 w-full sm:w-auto">
			{pending ? <LoaderCircleIcon className="animate-spin" data-icon="inline-start" aria-hidden="true" /> : <KeyRoundIcon data-icon="inline-start" aria-hidden="true" />}
			{pending ? "Invio in corso…" : "Invia link di ripristino"}
		</Button>
	);
}

export function SettingsSection({viewer, passwordUpdated, initialNewsletterSubscribed}: {viewer: ViewerDTO; passwordUpdated: boolean; initialNewsletterSubscribed: boolean}) {
	const [state, formAction] = useActionState(requestCurrentUserPasswordReset, INITIAL_AUTH_STATE);

	return (
		<section aria-labelledby="settings-heading" className="grid gap-6">
			<div className="flex flex-col gap-1.5">
				<h2 id="settings-heading" className="text-xl font-semibold tracking-tight">Impostazioni</h2>
				<p className="text-sm leading-6 text-muted-foreground">Controlla i dati di accesso e la sicurezza dell’account.</p>
			</div>

			{passwordUpdated && (
				<Alert aria-live="polite">
					<BadgeCheckIcon aria-hidden="true" />
					<AlertTitle>Password aggiornata</AlertTitle>
					<AlertDescription>La nuova password è attiva. Da ora puoi utilizzarla per i prossimi accessi.</AlertDescription>
				</Alert>
			)}

			<div className="grid gap-4 lg:grid-cols-2">
				<Card className="profile-dashboard-card">
					<CardHeader className="gap-3">
						<span className="profile-dashboard-emblem flex size-10 items-center justify-center rounded-xl"><UserRoundIcon className="size-5" aria-hidden="true" /></span>
						<CardTitle>Informazioni di accesso</CardTitle>
						<CardDescription>Dati forniti dal tuo account autenticato.</CardDescription>
					</CardHeader>
					<CardContent>
						<dl className="profile-dashboard-account-details grid gap-4 sm:grid-cols-2">
							<div><dt>Email</dt><dd className="break-all">{viewer.email}</dd></div>
							<div><dt>Metodo di accesso</dt><dd className="wrap-anywhere">{viewer.authMethod}</dd></div>
							<div><dt>Stato email</dt><dd>{viewer.emailConfirmedAt ? `Verificata il ${formatDate(viewer.emailConfirmedAt)}` : "Da verificare"}</dd></div>
							<div><dt>Ultimo accesso</dt><dd>{formatDate(viewer.lastSignInAt)}</dd></div>
						</dl>
					</CardContent>
				</Card>

				<Card className="profile-dashboard-card">
					<CardHeader className="gap-3">
						<span className="profile-dashboard-emblem flex size-10 items-center justify-center rounded-xl"><ShieldCheckIcon className="size-5" aria-hidden="true" /></span>
						<CardTitle>Sicurezza</CardTitle>
						<CardDescription>Ricevi via email un link sicuro per scegliere una nuova password.</CardDescription>
					</CardHeader>
					<CardContent className="flex flex-1 flex-col gap-4">
						<div className="flex items-start gap-3">
							<MailIcon className="mt-1 size-4 shrink-0 text-muted-foreground" aria-hidden="true" />
							<p className="min-w-0 text-sm leading-6 text-muted-foreground">Il link verrà inviato all’indirizzo <span className="break-all font-medium text-foreground">{viewer.email}</span>.</p>
						</div>
						{state.message && (
							<Alert variant={state.status === "error" ? "destructive" : "default"} aria-live="polite">
								{state.status === "success" ? <BadgeCheckIcon aria-hidden="true" /> : <InfoIcon aria-hidden="true" />}
								<AlertTitle>{state.status === "success" ? "Email inviata" : "Invio non riuscito"}</AlertTitle>
								<AlertDescription>{state.message}</AlertDescription>
							</Alert>
						)}
					</CardContent>
					<CardFooter><form action={formAction} className="w-full"><PasswordResetButton /></form></CardFooter>
				</Card>

				<NewsletterPreference initialNewsletterSubscribed={initialNewsletterSubscribed} />
				<BrowserNotificationSettings account={viewer.email} variant="settings" />
			</div>
			<FaqSection />
		</section>
	);
}

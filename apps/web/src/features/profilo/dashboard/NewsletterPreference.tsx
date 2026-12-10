import {useState, useTransition} from "react";
import {MailIcon} from "lucide-react";
import {Checkbox} from "@/components/ui/checkbox";
import {Field, FieldContent, FieldDescription, FieldLabel} from "@/components/ui/field";
import {Card, CardContent, CardDescription, CardHeader, CardTitle} from "@/components/ui/card";
import {toast} from "@/components/ui/toast";
import {setNewsletterSubscription} from "@/features/profilo/server/actions";

export function NewsletterPreference({initialNewsletterSubscribed}: {initialNewsletterSubscribed: boolean}) {
	const [newsletterSubscribed, setNewsletterSubscribed] = useState(initialNewsletterSubscribed);
	const [newsletterPending, startNewsletterTransition] = useTransition();

	const updateNewsletterSubscription = (enabled: boolean) => {
		const previous = newsletterSubscribed;
		setNewsletterSubscribed(enabled);
		startNewsletterTransition(async () => {
			try {
				const result = await setNewsletterSubscription(enabled);
				if (result.status === "error") setNewsletterSubscribed(previous);
				toast.add({
					title: result.status === "success" ? "Preferenza aggiornata" : "Modifica non riuscita",
					description: result.message,
					type: result.status,
				});
			} catch {
				setNewsletterSubscribed(previous);
				toast.add({title: "Modifica non riuscita", description: "La richiesta non è stata completata. Riprova.", type: "error"});
			}
		});
	};

	return (
		<Card className="profile-dashboard-card">
			<CardHeader className="gap-3">
				<span className="profile-dashboard-emblem flex size-10 items-center justify-center rounded-xl"><MailIcon className="size-5" aria-hidden="true" /></span>
				<CardTitle>Notizie e comunicazioni</CardTitle>
				<CardDescription>Scegli se ricevere aggiornamenti e comunicazioni dalla piattaforma.</CardDescription>
			</CardHeader>
			<CardContent>
				<Field orientation="horizontal" data-disabled={newsletterPending}>
					<Checkbox
						id="settings-newsletter"
						checked={newsletterSubscribed}
						onCheckedChange={(checked) => updateNewsletterSubscription(Boolean(checked))}
						disabled={newsletterPending}
					/>
					<FieldContent>
						<FieldLabel htmlFor="settings-newsletter" className="font-normal">Ricevi notizie, newsletter e comunicazioni promozionali</FieldLabel>
						<FieldDescription>{newsletterPending ? "Salvataggio in corso…" : "Puoi cambiare questa scelta in qualsiasi momento."}</FieldDescription>
					</FieldContent>
				</Field>
			</CardContent>
		</Card>
	);
}

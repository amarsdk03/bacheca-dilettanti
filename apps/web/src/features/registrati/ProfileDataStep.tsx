import Link from "next/link";
import {Checkbox} from "@/components/ui/checkbox";
import {Field, FieldContent, FieldDescription, FieldError, FieldGroup, FieldLabel, FieldLegend, FieldSet} from "@/components/ui/field";
import ProfileDetailsForm from "@/features/profilo/ProfileDetailsForm";
import {RequiredMark} from "@/features/pubblica-annuncio/components/InputFields/FieldRequirementIndicator";
import type {ComponentProps} from "react";

interface ProfileDataStepProps {
	form: Extract<ComponentProps<typeof ProfileDetailsForm>, {mode: "registration"}>;
	legalConsentError?: string;
	legalAccepted: boolean;
	newsletterSubscribed: boolean;
	onLegalChange: (value: boolean) => void;
	onNewsletterChange: (value: boolean) => void;
}

export function ProfileDataStep({form, legalConsentError, legalAccepted, newsletterSubscribed, onLegalChange, onNewsletterChange}: ProfileDataStepProps) {
	return (
		<FieldGroup spacing="sections">
			<ProfileDetailsForm key={form.type} {...form} />
			<FieldSet>
				<FieldLegend variant="label" className={"text-base"}>
					<span className={"text-base"}>
					Consensi e comunicazioni:
					</span>
				</FieldLegend>
				<FieldGroup className="gap-3 mt-1">
					<Field orientation="horizontal" data-invalid={Boolean(legalConsentError)}>
						<Checkbox
							id="registration-legal-consent"
							checked={legalAccepted}
							onCheckedChange={(checked) => onLegalChange(Boolean(checked))}
							required
							aria-required="true"
							aria-invalid={Boolean(legalConsentError)}
							aria-describedby={legalConsentError ? "registration-legal-consent-error" : undefined}
						/>
						<FieldContent>
							<FieldLabel htmlFor="registration-legal-consent" className="inline font-normal">
								Confermo di aver letto e accettato i{" "}
								<Link
									href="/termini-di-servizio"
									target="_blank"
									rel="noopener noreferrer"
									className="font-medium text-brand-link underline underline-offset-2 transition-all duration-200 hover:text-violet-800 hover:underline-offset-4"
								>
									Termini di servizio
								</Link>, la{" "}
								<Link
									href="/privacy-policy"
									target="_blank"
									rel="noopener noreferrer"
									className="font-medium text-brand-link underline underline-offset-2 transition-all duration-200 hover:text-violet-800 hover:underline-offset-4"
								>
									Privacy policy
								</Link> e la{" "}
								<Link
									href="/cookie-policy"
									target="_blank"
									rel="noopener noreferrer"
									className="font-medium text-brand-link underline underline-offset-2 transition-all duration-200 hover:text-violet-800 hover:underline-offset-4"
								>
									Cookie policy
								</Link>.{" "}
								<RequiredMark />
							</FieldLabel>
							{legalConsentError && <FieldError id="registration-legal-consent-error">{legalConsentError}</FieldError>}
						</FieldContent>
					</Field>
					<Field orientation="horizontal">
						<Checkbox id="registration-newsletter" checked={newsletterSubscribed} onCheckedChange={(checked) => onNewsletterChange(Boolean(checked))} />
						<FieldContent>
									<FieldLabel htmlFor="registration-newsletter" className="font-normal">Desidero ricevere notizie, newsletter e comunicazioni promozionali da Bacheca Dilettanti.</FieldLabel>
							<FieldDescription>Puoi modificare questa scelta in qualsiasi momento dalle impostazioni del profilo.</FieldDescription>
						</FieldContent>
					</Field>
				</FieldGroup>
			</FieldSet>
		</FieldGroup>
	);
}

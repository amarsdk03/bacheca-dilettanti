import {type Dispatch, type SetStateAction} from "react";
import {MailIcon, PhoneIcon} from "lucide-react";
import {Field, FieldDescription, FieldError, FieldGroup, FieldLabel, FieldLegend, FieldSet} from "../../../components/ui/field";
import {Input} from "../../../components/ui/input";
import {RequiredMark} from "./InputFields/FieldRequirementIndicator";
import OptionalLabel from "./InputFields/OptionalLabel";
import type {AnnouncementContacts, AnnouncementValidationErrors} from "@bacheca/announcements/features/pubblica-annuncio/publish-model";

export interface PrivateContactFieldsProps {
	contacts: AnnouncementContacts;
	onContactsChange: Dispatch<SetStateAction<AnnouncementContacts>>;
	showMinorContactNotice: boolean;
	errors?: AnnouncementValidationErrors;
}

export function PrivateContactFields({contacts, onContactsChange, showMinorContactNotice, errors = {}}: PrivateContactFieldsProps) {
	return (
		<FieldSet>
			<FieldLegend variant="label" className="field-legend-title mb-1.5">
				Contatti annuncio (privati) <RequiredMark />
			</FieldLegend>
			<FieldDescription>
				Inserisci almeno un’email o un telefono. I recapiti sono riservati a te e agli amministratori.
			</FieldDescription>
			<Field data-invalid={Boolean(errors.contacts)}>
				<FieldGroup className="grid gap-4 sm:grid-cols-2">
					<FieldGroup className="gap-4">
						<Field data-invalid={Boolean(errors.contacts || errors.email)}>
							<FieldLabel htmlFor="announcement-contact-email" className="flex items-center gap-2"><MailIcon className="size-4" /> Email <OptionalLabel value="facoltativa" /></FieldLabel>
							<Input id="announcement-contact-email" type="email" maxLength={254} value={contacts.email} onChange={(event) => onContactsChange((previous) => ({...previous, email: event.target.value}))} placeholder="nome@email.it" aria-invalid={Boolean(errors.contacts || errors.email)} />
							{errors.email && <FieldError>{errors.email}</FieldError>}
						</Field>
						<Field data-invalid={Boolean(errors.contacts || errors.phone)}>
							<FieldLabel htmlFor="announcement-contact-phone" className="flex items-center gap-2"><PhoneIcon className="size-4" /> Telefono <OptionalLabel value="facoltativo" /></FieldLabel>
							<Input id="announcement-contact-phone" type="tel" maxLength={40} value={contacts.phone} onChange={(event) => onContactsChange((previous) => ({...previous, phone: event.target.value}))} placeholder="+39 333 123 4567" aria-invalid={Boolean(errors.contacts || errors.phone)} />
							{errors.phone && <FieldError>{errors.phone}</FieldError>}
						</Field>
					</FieldGroup>
					<Field data-invalid={Boolean(errors.contactRole)}>
						<FieldLabel htmlFor="announcement-contact-role">Referente / ruolo contatto <OptionalLabel /></FieldLabel>
						<Input id="announcement-contact-role" maxLength={120} value={contacts.contactRole ?? ""} onChange={(event) => onContactsChange((previous) => ({...previous, contactRole: event.target.value}))} placeholder="Es. Mister, segreteria, genitore" aria-invalid={Boolean(errors.contactRole)} />
						{errors.contactRole && <FieldError>{errors.contactRole}</FieldError>}
					</Field>
				</FieldGroup>
				{errors.contacts && <FieldError>{errors.contacts}</FieldError>}
			</Field>
			{showMinorContactNotice && (
				<FieldDescription className="mt-2">
					Se sei minorenne, inserisci il numero di telefono o l’indirizzo e-mail di un genitore/tutore con la sua autorizzazione.
				</FieldDescription>
			)}
		</FieldSet>
	);
}


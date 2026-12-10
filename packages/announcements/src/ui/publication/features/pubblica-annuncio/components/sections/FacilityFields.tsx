import {Field, FieldError, FieldGroup, FieldLabel, FieldLegend, FieldSet} from "../../../../components/ui/field";
import {Input} from "../../../../components/ui/input";
import {REGIONI_ITALIANE} from "@bacheca/announcements/const/defaultConstants";
import {TIPOLOGIA_CALCIO_OPTIONS} from "@bacheca/announcements/features/pubblica-annuncio/types/tipologie-calcio";
import MoneyField from "../InputFields/MoneyField";
import {Select, SelectContent, SelectItem, SelectTrigger, SelectValue} from "../../../../components/ui/select";
import {OpeningHoursField} from "../../../profilo/OpeningHoursField";
import {RequiredMark} from "../InputFields/FieldRequirementIndicator";
import type {AnnouncementDetailsDrafts} from "@bacheca/announcements/features/pubblica-annuncio/publish-model";
import type {Json} from "@bacheca/database";
import {DescriptionField} from "../announcement-fields";
import type {AnnouncementTypeFieldsProps} from "../announcement-type-fields-props";

export function FacilityFields({drafts, errors, updateDraft, locations, onLocationsChange, allowedRegions}: AnnouncementTypeFieldsProps) {
	return (
		<FieldGroup>
			<Field>
				<FieldLabel htmlFor="facility-sport-type">
					Tipologia campo da pubblicizzare <RequiredMark />
				</FieldLabel>
				<Select value={drafts.campoImpianto.tipologie_sport[0] ?? null} onValueChange={(value) => updateDraft("campoImpianto", "tipologie_sport", value ? [value] : [])}>
					<SelectTrigger id="facility-sport-type" className="w-full" aria-required="true" aria-invalid={Boolean(errors.sports)}><SelectValue placeholder="Seleziona una tipologia di campo" /></SelectTrigger>
					<SelectContent>{TIPOLOGIA_CALCIO_OPTIONS.map((option) => <SelectItem key={option} value={option}>{option}</SelectItem>)}</SelectContent>
				</Select>
				{errors.sports && <FieldError>{errors.sports}</FieldError>}
			</Field>
			<FieldSet data-invalid={Boolean(errors.locations || errors.facilityAddress)}>
				<FieldLegend variant="label" className="field-legend-title">Indirizzo del campo</FieldLegend>
				<FieldGroup className="grid gap-4 sm:grid-cols-2">
					<Field data-invalid={Boolean(errors.locations)}>
						<FieldLabel htmlFor="facility-announcement-region">Regione <RequiredMark /></FieldLabel>
						<Select value={locations[0]?.regione ?? null} onValueChange={(region) => onLocationsChange(region ? [{regione: region, citta: null}] : [])}>
							<SelectTrigger id="facility-announcement-region" className="w-full" aria-required="true" aria-invalid={Boolean(errors.locations)}><SelectValue placeholder="Seleziona una regione" /></SelectTrigger>
							<SelectContent>{REGIONI_ITALIANE.filter(({nome}) => !allowedRegions || allowedRegions.includes(nome))
								.map(({nome}) => <SelectItem key={nome} value={nome}>{nome}</SelectItem>)}</SelectContent>
						</Select>
					</Field>
					<Field data-invalid={Boolean(errors.locations && locations[0]?.regione)}>
						<FieldLabel htmlFor="facility-announcement-city">Città/comune <RequiredMark /></FieldLabel>
						<Input id="facility-announcement-city" value={locations[0]?.citta ?? ""} onChange={(event) => onLocationsChange([{regione: locations[0]?.regione ?? "", citta: event.target.value || null}])} disabled={!locations[0]?.regione} maxLength={120} required aria-required="true" aria-invalid={Boolean(errors.locations && locations[0]?.regione)} placeholder="Es. Roma" />
					</Field>
					<Field data-invalid={Boolean(errors.facilityAddress)} className="sm:col-span-2">
						<FieldLabel htmlFor="facility-announcement-address">Indirizzo <RequiredMark /></FieldLabel>
						<Input id="facility-announcement-address" value={drafts.campoImpianto.indirizzo} onChange={(event) => updateDraft("campoImpianto", "indirizzo", event.target.value)} maxLength={160} required aria-required="true" aria-invalid={Boolean(errors.facilityAddress)} placeholder="Via, numero civico e altri dettagli" />
						{errors.facilityAddress && <FieldError>{errors.facilityAddress}</FieldError>}
					</Field>
				</FieldGroup>
				{errors.locations && <FieldError>{errors.locations}</FieldError>}
			</FieldSet>
			<OpeningHoursField idPrefix="facility-announcement-hours" value={drafts.campoImpianto.orari as unknown as Json} onChange={(value) => updateDraft("campoImpianto", "orari", value as unknown as AnnouncementDetailsDrafts["campoImpianto"]["orari"])} error={errors.facilityHours} />
			<MoneyField id="facility-cost" label="Prezzo orario" max={999_999.99} value={drafts.campoImpianto.costo_partenza} onChange={(value) => updateDraft("campoImpianto", "costo_partenza", value)} placeholder="A partire da..." unit="/ 1h" error={errors.facilityCost} />
			<DescriptionField id="facility-services" label="Servizi inclusi" value={drafts.campoImpianto.servizi_inclusi} onChange={(value) => updateDraft("campoImpianto", "servizi_inclusi", value)} placeholder="Spogliatoi, illuminazione, parcheggio, bar..." />
			<DescriptionField id="facility-description" label="Informazioni aggiuntive" value={drafts.campoImpianto.descrizione_aggiuntiva} onChange={(value) => updateDraft("campoImpianto", "descrizione_aggiuntiva", value)} placeholder="Descrivi tipologia del terreno, dimensioni, presenza porte/attrezzatura..." />
		</FieldGroup>
	);
}

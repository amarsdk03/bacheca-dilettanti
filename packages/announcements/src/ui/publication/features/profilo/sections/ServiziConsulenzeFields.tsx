"use client";

import {FieldDescription, FieldError, FieldGroup, FieldLegend, FieldSet} from "../../../components/ui/field";
import {normalizeProfessionalAvailability, PROFESSIONAL_AVAILABILITY_OPTIONS} from "@bacheca/announcements/features/profilo/professional-availability";
import TipologiaCalcioMultiselectField from "../../pubblica-annuncio/components/InputFields/TipologiaCalcioMultiselectField";
import type {ProfileSectionProps} from "../profile-form-section";
import {RequiredMark, ProfileTextField, ProfileTextareaField, ProfileSelectField} from "../profile-form-fields";

export function ServiziConsulenzeFields({draft, prefix, onChange, profileLocation, requiredFields, errors}: ProfileSectionProps<"servizi-consulenze">) {
	const type = "servizi-consulenze";
	return <>
		<ProfileTextField id={`${prefix}-nome`} label="Nome, Cognome o Ragione Sociale" value={draft.nome}
		                  onChange={value => onChange(type, "nome", value)} required={requiredFields}
		                  error={errors.name}/>
		<FieldSet>
			<FieldLegend variant="label">Contatti <RequiredMark/></FieldLegend>
			<FieldDescription>Inserisci almeno un recapito tra email e telefono. Sono visibili agli utenti
				autenticati.</FieldDescription>
			<FieldGroup className="grid gap-4 sm:grid-cols-2">
				<ProfileTextField id={`${prefix}-email`} label="Contatto email" type="email"
				                  value={draft.contatto_email}
				                  onChange={value => onChange(type, "contatto_email", value)} maxLength={254}
				                  error={errors.email}/>
				<ProfileTextField id={`${prefix}-telefono`} label="Contatto telefonico" type="tel"
				                  value={draft.contatto_telefono}
				                  onChange={value => onChange(type, "contatto_telefono", value)} maxLength={40}
				                  error={errors.phone}/>
			</FieldGroup>
			{errors.contacts && <FieldError>{errors.contacts}</FieldError>}
		</FieldSet>
		{profileLocation}
		<ProfileTextField id={`${prefix}-specializzazioni`} label="Tipo di azienda / professione"
		                  value={draft.specializzazioni}
		                  onChange={value => onChange(type, "specializzazioni", value)} maxLength={5000}/>
		<ProfileTextField id={`${prefix}-sede`} label="Sede Azienda / Professionista"
		                  value={draft.sede_professionista}
		                  onChange={value => onChange(type, "sede_professionista", value)}/>
		<FieldGroup className="grid gap-4 sm:grid-cols-2">
			<TipologiaCalcioMultiselectField value={draft.tipologie_sport ?? []}
			                                 onValueChange={value => onChange(type, "tipologie_sport", value)}/>
			<ProfileSelectField id={`${prefix}-disponibilita`} label="Disponibilità"
			                    value={normalizeProfessionalAvailability(draft.disponibilita) === "non-specificare" ? null : draft.disponibilita}
			                    options={PROFESSIONAL_AVAILABILITY_OPTIONS.slice(1)}
			                    onChange={value => onChange(type, "disponibilita", value || "non-specificare")}/>
		</FieldGroup>
		<ProfileTextareaField id={`${prefix}-presentazione`} label="Presentazione" value={draft.presentazione}
		                      onChange={value => onChange(type, "presentazione", value)}/>
		<ProfileTextareaField id={`${prefix}-presentazione-servizi`} label="Presentazione servizi"
		                      value={draft.presentazione_servizi}
		                      onChange={value => onChange(type, "presentazione_servizi", value)}/>
	</>;
}

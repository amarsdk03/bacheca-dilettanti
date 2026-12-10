"use client";

import {Checkbox} from "../../../components/ui/checkbox";
import {Field, FieldGroup, FieldLabel} from "../../../components/ui/field";
import DisponibilitaProfiloSelect from "../../pubblica-annuncio/components/InputFields/DisponibilitaProfiloSelect";
import EsperienzeAnnuncioFields from "../../pubblica-annuncio/components/InputFields/EsperienzeAnnuncioFields";
import FiguraProfessionaleMultiselectField from "../../pubblica-annuncio/components/InputFields/FiguraProfessionaleMultiselectField";
import TipologiaCalcioMultiselectField from "../../pubblica-annuncio/components/InputFields/TipologiaCalcioMultiselectField";
import type {ProfileSectionProps} from "../profile-form-section";
import {toAvailability, toExperiences, experienceSetter} from "../profile-form-values";
import {ProfileTextField, ProfileTextareaField, PersonalDataFields, AnonymousNameField} from "../profile-form-fields";
import {CareerHistoryFields} from "../CareerHistoryFields";

export function StaffSportivoFields({draft, prefix, onChange, profileLocation, requiredFields, requiredOnly, errors}: ProfileSectionProps<"staff-sportivo">) {
	const type = "staff-sportivo";
	return (
		<>
			<PersonalDataFields
				prefix={prefix}
				nome={draft.nome}
				giornoNascita={draft.giorno_nascita}
				meseNascita={draft.mese_nascita}
				annoNascita={draft.anno_nascita}
				onNomeChange={(value) => onChange(type, "nome", value)}
				onGiornoNascitaChange={(value) => onChange(type, "giorno_nascita", value)}
				onMeseNascitaChange={(value) => onChange(type, "mese_nascita", value)}
				onAnnoNascitaChange={(value) => onChange(type, "anno_nascita", value)}
				nameRequired={requiredFields}
				nameError={errors.name}
				yearRequired
				yearError={errors.birthYear}
			/>
			<FiguraProfessionaleMultiselectField label="Figure professionali"
			                                                                    value={draft.figure_professionali ?? []}
			                                                                    onValueChange={(value) => onChange(type, "figure_professionali", value)}
			                                                                    required={requiredFields}
			                                                                    error={errors.professionalRole}/>
			{profileLocation}
			{!requiredOnly && (<>
				<ProfileTextField id={`${prefix}-cognome`} label="Cognome" value={draft.cognome}
					onChange={(value) => onChange(type, "cognome", value)} placeholder="Rossi"/>
				<AnonymousNameField type="staff-sportivo" prefix={prefix} checked={draft.nominativo_anonimo}
				                    onChange={onChange}/>
				<FieldGroup className="grid gap-4 sm:grid-cols-2">
					<TipologiaCalcioMultiselectField label="Tipologie calcio" value={draft.tipologie_sport ?? []}
					                                 onValueChange={(value) => onChange(type, "tipologie_sport", value)}/>
					<DisponibilitaProfiloSelect id={`${prefix}-disponibilita`}
					                            value={toAvailability(draft.disponibilita)}
					                            onValueChange={(value) => onChange(type, "disponibilita", value)}/>
				</FieldGroup>
				<Field orientation="horizontal">
					<Checkbox id={`${prefix}-disponibile-remoto`} checked={draft.disponibile_remoto}
					          onCheckedChange={(checked) => onChange(type, "disponibile_remoto", checked)}/>
					<FieldLabel htmlFor={`${prefix}-disponibile-remoto`}>Disponibile anche da remoto</FieldLabel>
				</Field>
				<ProfileTextareaField id={`${prefix}-presentazione`} label="Presentazione" value={draft.presentazione}
				                      onChange={(value) => onChange(type, "presentazione", value)}
				                      placeholder="Esperienze, competenze, disponibilità e metodo di lavoro..."/>
				<CareerHistoryFields idPrefix={`${prefix}-lista-esperienze`} staff
				                     esperienze={toExperiences(draft.lista_esperienze)}
				                     setEsperienze={experienceSetter(draft.lista_esperienze, (value) => onChange(type, "lista_esperienze", value))}/>
				<EsperienzeAnnuncioFields idPrefix={`${prefix}-qualifiche`} titolo="Qualifiche / Licenze" requireState
				                          freeTextOrganization error={errors.qualificationState}
				                          esperienze={toExperiences(draft.qualifiche_licenze)}
				                          setEsperienze={experienceSetter(draft.qualifiche_licenze, (value) => onChange(type, "qualifiche_licenze", value))}/>
			</>)}
		</>
	);
}

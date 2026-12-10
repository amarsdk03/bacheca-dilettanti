"use client";

import DisponibilitaProfiloSelect from "../../pubblica-annuncio/components/InputFields/DisponibilitaProfiloSelect";
import EsperienzeAnnuncioFields from "../../pubblica-annuncio/components/InputFields/EsperienzeAnnuncioFields";
import TipologiaCalcioMultiselectField from "../../pubblica-annuncio/components/InputFields/TipologiaCalcioMultiselectField";
import type {ProfileSectionProps} from "../profile-form-section";
import {toAvailability, toExperiences, experienceSetter} from "../profile-form-values";
import {ProfileTextField, ProfileTextareaField, PersonalDataFields, AnonymousNameField} from "../profile-form-fields";
import {CareerHistoryFields} from "../CareerHistoryFields";

export function ArbitroFields({draft, prefix, onChange, profileLocation, requiredFields, requiredOnly, errors}: ProfileSectionProps<"arbitro">) {
	const type = "arbitro";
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
			{profileLocation}
			{!requiredOnly && (<>
				<ProfileTextField id={`${prefix}-cognome`} label="Cognome" value={draft.cognome}
					onChange={(value) => onChange(type, "cognome", value)} placeholder="Rossi"/>
				<AnonymousNameField type="arbitro" prefix={prefix} checked={draft.nominativo_anonimo}
				                    onChange={onChange}/>
				<TipologiaCalcioMultiselectField label="Tipologie calcio" value={draft.tipologie_sport ?? []}
				                                 onValueChange={(value) => onChange(type, "tipologie_sport", value)}/>
				<DisponibilitaProfiloSelect id={`${prefix}-disponibilita`} value={toAvailability(draft.disponibilita)}
				                            onValueChange={(value) => onChange(type, "disponibilita", value)}
				                            hideContract/>
				<ProfileTextareaField id={`${prefix}-presentazione`} label="Presentazione" value={draft.presentazione}
				                      onChange={(value) => onChange(type, "presentazione", value)}
				                      placeholder="Esperienza arbitrale, categorie seguite e disponibilità..."/>
				<CareerHistoryFields idPrefix={`${prefix}-lista-esperienze`} staff referee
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

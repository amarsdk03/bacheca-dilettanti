"use client";

import TipologiaCalcioMultiselectField from "../../pubblica-annuncio/components/InputFields/TipologiaCalcioMultiselectField";
import type {ProfileSectionProps} from "../profile-form-section";
import {ProfileTextField, ProfileTextareaField} from "../profile-form-fields";

export function TorneoEventoFields({draft, prefix, onChange, profileLocation, requiredFields, requiredOnly, errors}: ProfileSectionProps<"torneo-evento">) {
	const type = "torneo-evento";
	return (
		<>
			<ProfileTextField id={`${prefix}-nome-organizzazione`} label="Nome organizzazione"
			                  value={draft.nome_organizzazione}
			                  onChange={(value) => onChange(type, "nome_organizzazione", value)}
			                  placeholder="A.S.D. o ente organizzatore" required={requiredFields}
			                  error={errors.name}/>
			<TipologiaCalcioMultiselectField value={draft.tipologie_sport ?? []}
			                                 onValueChange={(value) => onChange(type, "tipologie_sport", value)}
			                                 required={requiredFields} error={errors.sports}/>
			{profileLocation}
			{!requiredOnly && (<>
				<ProfileTextareaField id={`${prefix}-presentazione`} label="Presentazione torneo"
				                      value={draft.presentazione}
				                      onChange={(value) => onChange(type, "presentazione", value)}
				                      placeholder="Descrivi l'organizzazione e le sue attività..."/>
			</>)}
		</>
	);
}

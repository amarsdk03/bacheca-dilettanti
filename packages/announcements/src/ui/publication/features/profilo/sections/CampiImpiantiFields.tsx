"use client";

import TipologiaCalcioMultiselectField from "../../pubblica-annuncio/components/InputFields/TipologiaCalcioMultiselectField";
import type {FacilitySectionProps} from "../profile-form-section";
import {ProfileTextField, ProfileTextareaField, FacilityLocationField} from "../profile-form-fields";

export function CampiImpiantiFields({draft, prefix, onChange, requiredFields, errors, locations, onLocationsChange}: FacilitySectionProps) {
	return (
		<>
			<ProfileTextField id={`${prefix}-nome-organizzazione`} label="Nome campo/struttura"
			                  value={draft.nome_organizzazione}
			                  onChange={(value) => onChange("campi-impianti-sportivi", "nome_organizzazione", value)}
			                  placeholder="Centro Sportivo Esempio" required={requiredFields} error={errors.name}/>
			<TipologiaCalcioMultiselectField label="Tipologia campi disponibili" value={draft.tipologie_sport ?? []}
			                                 onValueChange={(value) => onChange("campi-impianti-sportivi", "tipologie_sport", value)}
			                                 required={requiredFields} error={errors.sports}/>
			<FacilityLocationField prefix={prefix} locations={locations}
			                       onLocationsChange={onLocationsChange}
			                       address={draft.indirizzo}
			                       onAddressChange={(value) => onChange("campi-impianti-sportivi", "indirizzo", value)}
			                       error={errors.locations}/>
			<ProfileTextareaField id={`${prefix}-presentazione`} label="Presentazione" value={draft.presentazione}
			                      onChange={(value) => onChange("campi-impianti-sportivi", "presentazione", value)}
			                      placeholder="Descrivi la tua organizzazione, gli obiettivi, le modalità operative..."/>
			<ProfileTextareaField id={`${prefix}-info-aggiuntive`} label="Informazioni aggiuntive"
			                      value={draft.info_aggiuntive}
			                      onChange={(value) => onChange("campi-impianti-sportivi", "info_aggiuntive", value)}
			                      placeholder="Modalità di prenotazione, regolamenti..."/>
		</>
	);
}

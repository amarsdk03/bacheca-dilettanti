"use client";

import type {ProfileSectionProps} from "../profile-form-section";
import {ProfileTextField, ProfileTextareaField} from "../profile-form-fields";

export function CreatorFields({draft, prefix, onChange, profileLocation, requiredFields, errors}: ProfileSectionProps<"creators">) {
	const type = "creators";
	return (
		<>
			<ProfileTextField id={`${prefix}-nome-creator`} label="Nome creator" value={draft.nome_creator}
			                  onChange={(value) => onChange(type, "nome_creator", value)}
			                  placeholder="Nome del creator o del progetto" required={requiredFields}
			                  error={errors.name}/>
			{profileLocation}
			<ProfileTextField id={`${prefix}-tipologia-contenuti`} label="Tipologia contenuti"
			                  value={draft.tipologia_contenuti}
			                  onChange={(value) => onChange(type, "tipologia_contenuti", value)}
			                  placeholder="Video, podcast, analisi, interviste..."/>
			<ProfileTextField id={`${prefix}-email`} label="Contatto email" type="email"
			                  value={draft.contatto_email}
			                  onChange={value => onChange(type, "contatto_email", value)} maxLength={254}
			                  error={errors.email}/>
			<ProfileTextareaField id={`${prefix}-presentazione`} label="Presentazione" value={draft.presentazione}
			                      onChange={(value) => onChange(type, "presentazione", value)}
			                      placeholder="Racconta chi sei e quali contenuti sportivi condividi..."/>
		</>
	);
}

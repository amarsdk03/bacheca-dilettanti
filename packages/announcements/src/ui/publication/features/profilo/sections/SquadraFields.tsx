"use client";

import {Field, FieldLabel} from "../../../components/ui/field";
import TeamProfileComboboxField from "../TeamProfileComboboxField";
import {isTournamentCategory} from "@bacheca/announcements/features/profilo/current-team";
import OptionalLabel from "../../pubblica-annuncio/components/InputFields/OptionalLabel";
import {TIPOLOGIA_CALCIO_OPTIONS} from "@bacheca/announcements/features/pubblica-annuncio/types/pubblicaAnnuncio";
import {isTeamCategoryForSport, teamCategoryGroupsForSport} from "@bacheca/announcements/features/profilo/team-category-catalog";
import {categoryKey} from "@bacheca/announcements/features/pubblica-annuncio/types/category-catalog";
import type {ProfileSectionProps} from "../profile-form-section";
import {ProfileTextField, ProfileTextareaField, ProfileSelectField, AnonymousNameField} from "../profile-form-fields";

export function SquadraFields({draft, prefix, onChange, profileLocation, requiredFields, requiredOnly, errors}: ProfileSectionProps<"squadra">) {
	const type = "squadra";
	return (
		<>
			<ProfileTextField id={`${prefix}-nome-societa`} label="Nome società" value={draft.nome_societa}
			                  onChange={(value) => onChange(type, "nome_societa", value)}
			                  placeholder="A.S.D. Esempio Calcio" required={requiredFields} error={errors.name}/>
			<ProfileSelectField id={`${prefix}-tipologia`} label="Tipologia calcio"
			                    value={draft.tipologie_sport?.length === 1 ? draft.tipologie_sport[0] : ""}
			                    onChange={(value) => {
				                    onChange(type, "tipologie_sport", value ? [value] : []);
				                    if (!isTeamCategoryForSport(draft.categoria_attuale, value)) {
					                    onChange(type, "categoria_attuale", "");
					                    onChange(type, "torneo_attuale_nome", "");
					                    onChange(type, "torneo_attuale_id", null);
				                    }
			                    }}
			                    options={TIPOLOGIA_CALCIO_OPTIONS.map((value) => ({value, label: value}))}
			                    placeholder="Seleziona una tipologia" required={requiredFields}
			                    error={errors.sports}/>
			<ProfileSelectField id={`${prefix}-categoria-attuale`} label="Categoria attuale Prima Squadra"
			                    value={draft.categoria_attuale}
			                    onChange={(value) => {
				                    onChange(type, "categoria_attuale", value);
				                    if (!isTournamentCategory(value)) {
				                    onChange(type, "torneo_attuale_nome", "");
				                    onChange(type, "torneo_attuale_id", null);
				                    }
			                    }}
			                    groups={teamCategoryGroupsForSport(draft.tipologie_sport?.length === 1 ? draft.tipologie_sport[0] : "").map(({gruppo, opzioni}) => ({
				                    label: gruppo,
				                    options: opzioni.map(item => ({
					                    value: categoryKey(gruppo, item),
					                    label: `${gruppo} — ${item}`
				                    }))
			                    }))} placeholder="Seleziona una categoria" required={requiredFields}
			                    error={errors.category}/>
			{profileLocation}
			{!requiredOnly && (<>
				{isTournamentCategory(draft.categoria_attuale) && <Field>
					<FieldLabel htmlFor={`${prefix}-nome-torneo`}>Nome torneo <OptionalLabel /></FieldLabel>
					<TeamProfileComboboxField id={`${prefix}-nome-torneo`} kind="torneo-evento" maxLength={160}
						value={draft.torneo_attuale_nome ?? ""} placeholder="Cerca o inserisci il nome del torneo"
						onValueChange={(name, _profileId, item) => {
							onChange(type, "torneo_attuale_nome", name);
							onChange(type, "torneo_attuale_id", item?.subprofileId ?? null);
						}} />
				</Field>}
				<AnonymousNameField type="squadra" prefix={prefix} checked={draft.nominativo_anonimo}
				                    onChange={onChange}/>
				<ProfileTextareaField id={`${prefix}-presentazione`} label="Presentazione" value={draft.presentazione}
				                      onChange={(value) => onChange(type, "presentazione", value)}
				                      placeholder="Ambiente, obiettivi, gruppi squadra... fai capire perché il tuo club è quello giusto in cui giocare o lavorare!"/>
			</>)}
		</>
	);
}

"use client";

import {CircleHelpIcon} from "lucide-react";
import {Checkbox} from "../../../components/ui/checkbox";
import {Field, FieldContent, FieldGroup, FieldLabel} from "../../../components/ui/field";
import {Input} from "../../../components/ui/input";
import PlayerNationalityField from "../PlayerNationalityField";
import {CurrentPlayerCareerFields, CurrentPlayerTeamSelect} from "../CurrentPlayerTeamFields";
import {currentCategoryLabel, isTournamentCategory} from "@bacheca/announcements/features/profilo/current-team";
import DisponibilitaProfiloSelect from "../../pubblica-annuncio/components/InputFields/DisponibilitaProfiloSelect";
import LinkAnnuncioField from "../../pubblica-annuncio/components/InputFields/LinkAnnuncioField";
import MultiselectField from "../../pubblica-annuncio/components/InputFields/MultiselectField";
import RuoloPrincipaleMultiselectField from "../../pubblica-annuncio/components/InputFields/RuoloPrincipaleMultiselectField";
import TipologiaCalcioMultiselectField from "../../pubblica-annuncio/components/InputFields/TipologiaCalcioMultiselectField";
import {RUOLI_SPECIFICI_PER_RUOLO} from "@bacheca/announcements/features/pubblica-annuncio/types/pubblicaAnnuncio";
import {Tooltip, TooltipContent, TooltipTrigger} from "../../../components/ui/tooltip";
import {getPlayerSpecificRoleGroups, getPlayerSpecificRoleOptions} from "@bacheca/announcements/features/profilo/player-roles";
import {categoryKey, categoryLabel, isPlayerCurrentCategory, PLAYER_CURRENT_CATEGORY_GROUPS} from "@bacheca/announcements/features/pubblica-annuncio/types/category-catalog";
import type {ProfileSectionProps} from "../profile-form-section";
import {toAvailability, toExperiences, experienceSetter, toSportsRoles} from "../profile-form-values";
import {ProfileTextField, ProfileMeasurementField, ProfileTextareaField, ProfileSelectField, PersonalDataFields, AnonymousNameField} from "../profile-form-fields";
import {CareerHistoryFields} from "../CareerHistoryFields";

const MAIN_FOOT_OPTIONS = [
	{value: "Destro", label: "Destro"},
	{value: "Sinistro", label: "Sinistro"},
	{value: "Ambidestro", label: "Ambidestro"},
] as const;

export function GiocatoreFields({
	                         draft,
	                         prefix,
	                         onChange,
	                         profileLocation,
	                         requiredFields,
	                         requiredOnly,
	                         errors,
                         }: ProfileSectionProps<"giocatore">) {
	const roles = toSportsRoles(draft.ruoli_sport);
	const specificRoleOptions = getPlayerSpecificRoleOptions(roles.principali);
	const specificRoleGroups = getPlayerSpecificRoleGroups(roles.principali);

	return (
		<>
			<PersonalDataFields
				prefix={prefix}
				nome={draft.nome}
				giornoNascita={draft.giorno_nascita}
				meseNascita={draft.mese_nascita}
				annoNascita={draft.anno_nascita}
				onNomeChange={(value) => onChange("giocatore", "nome", value)}
				onGiornoNascitaChange={(value) => onChange("giocatore", "giorno_nascita", value)}
				onMeseNascitaChange={(value) => onChange("giocatore", "mese_nascita", value)}
				onAnnoNascitaChange={(value) => onChange("giocatore", "anno_nascita", value)}
				nameRequired={requiredFields}
				nameError={errors.name}
				yearRequired
				yearError={errors.birthYear}
			/>
			<ProfileSelectField id={`${prefix}-genere`} label="Genere" value={draft.genere}
			                    onChange={(value) => onChange("giocatore", "genere", value)}
			                    options={[{value: "Uomo", label: "Uomo"}, {value: "Donna", label: "Donna"}]}
			                    placeholder="Seleziona il genere" required={requiredFields} error={errors.gender}/>
			<FieldGroup className="grid gap-4 sm:grid-cols-2">
				<TipologiaCalcioMultiselectField
					value={draft.tipologie_sport ?? []}
					onValueChange={(value) => onChange("giocatore", "tipologie_sport", value)}
					required={requiredFields}
					error={errors.sports}
				/>
				<DisponibilitaProfiloSelect id={`${prefix}-disponibilita`} value={toAvailability(draft.disponibilita)}
				                            onValueChange={(value) => {
					                            onChange("giocatore", "disponibilita", value);
					                            if (value === "svincolato") {
					                            onChange("giocatore", "categoria_attuale", "");
					                            onChange("giocatore", "squadra_attuale_id", null);
					                            onChange("giocatore", "squadra_attuale_profilo_id", null);
					                            onChange("giocatore", "squadra_attuale_nome", "");
					                            onChange("giocatore", "squadra_attuale_categoria", "");
					                            onChange("giocatore", "squadra_attuale_torneo", "");
					                            onChange("giocatore", "squadra_attuale_dal", "");
					                            }
				                            }} player required={requiredFields} error={errors.availability}/>
			</FieldGroup>
			<RuoloPrincipaleMultiselectField
				label="Ruoli principali"
				value={roles.principali}
				onValueChange={(principali) => onChange("giocatore", "ruoli_sport", {
					principali,
					specifici: roles.specifici.filter((role) => principali.some((mainRole) => (RUOLI_SPECIFICI_PER_RUOLO[mainRole] ?? []).includes(role))),
				})}
				required={requiredFields}
				error={errors.mainRole}
			/>
			{profileLocation}
			{!requiredOnly && (<>
				<MultiselectField
					label="Ruoli specifici"
					options={specificRoleOptions}
					groups={specificRoleGroups}
					value={roles.specifici}
					onValueChange={(specifici) => onChange("giocatore", "ruoli_sport", {...roles, specifici})}
					placeholder={roles.principali.length > 0 ? "Seleziona i ruoli specifici..." : "Seleziona prima uno o più ruoli principali"}
				/>
				<ProfileTextField id={`${prefix}-cognome`} label="Cognome" value={draft.cognome}
					onChange={(value) => onChange("giocatore", "cognome", value)} placeholder="Rossi"/>
				<AnonymousNameField type="giocatore" prefix={prefix} checked={draft.nominativo_anonimo} onChange={onChange}/>
				<PlayerNationalityField id={`${prefix}-nazionalita`} value={draft.nazionalita}
				                        onChangeAction={(value) => onChange("giocatore", "nazionalita", value)}
				                        error={errors.nationality}/>
				<FieldGroup className="grid gap-4 sm:grid-cols-2">
				<CurrentPlayerTeamSelect prefix={prefix} draft={draft} onChange={onChange} />
				{draft.squadra_attuale_id ? <Field data-disabled><FieldLabel htmlFor={`${prefix}-categoria-ereditata`}>Categoria attuale</FieldLabel><Input id={`${prefix}-categoria-ereditata`} disabled value={currentCategoryLabel(draft.categoria_attuale, draft.squadra_attuale_torneo)} /></Field> : <ProfileSelectField
					id={`${prefix}-categoria-attuale`}
					label="Categoria attuale"
					value={draft.categoria_attuale}
					onChange={(value) => {
						onChange("giocatore", "categoria_attuale", value);
						if (!isTournamentCategory(value)) onChange("giocatore", "squadra_attuale_torneo", "");
					}}
					groups={[...(draft.categoria_attuale && !isPlayerCurrentCategory(draft.categoria_attuale) ? [{label: "Categoria salvata", options: [{value: draft.categoria_attuale, label: currentCategoryLabel(draft.categoria_attuale, draft.squadra_attuale_torneo)}]}] : []), ...PLAYER_CURRENT_CATEGORY_GROUPS.map(({gruppo, opzioni}) => ({
						label: gruppo,
						options: opzioni.map(categoria => ({
							value: categoryKey(gruppo, categoria),
							label: categoryLabel(categoryKey(gruppo, categoria))
						}))
					}))]}
					placeholder={draft.disponibilita === "svincolato" ? "Non applicabile per giocatore svincolato" : "Non specificare"}
					disabled={draft.disponibilita === "svincolato"}
				/>}
				</FieldGroup>
				<FieldGroup className="grid gap-4 sm:grid-cols-3">
					<ProfileMeasurementField kind="height" error={errors.height} id={`${prefix}-altezza`} label="Altezza (in cm)" value={draft.altezza}
					                  onChange={(value) => onChange("giocatore", "altezza", value)}/>
					<ProfileMeasurementField kind="weight" error={errors.weight} id={`${prefix}-peso`} label="Peso (in kg)" value={draft.peso}
					                  onChange={(value) => onChange("giocatore", "peso", value)}/>
					<ProfileSelectField id={`${prefix}-piede`} label="Piede principale" value={draft.piede_principale}
					                    onChange={(value) => onChange("giocatore", "piede_principale", value)}
					                    options={MAIN_FOOT_OPTIONS}/>
				</FieldGroup>
				<ProfileTextareaField id={`${prefix}-presentazione`} label="Presentazione" value={draft.presentazione}
				                      onChange={(value) => onChange("giocatore", "presentazione", value)}
				                      placeholder="Esperienze, caratteristiche tecniche, disponibilità e obiettivi..."/>
				<FieldGroup className="grid gap-1.5">
					<LinkAnnuncioField
						idPrefix={`${prefix}-video-highlights`}
						label="Link video highlights"
						placeholder={draft.highlights_privati ? "" : "https://youtu.be/dQEemdsoLDM"}
						description="Inserisci il link pubblico a un video con le tue azioni migliori"
						value={draft.video_highlights}
						onValueChange={(value) => onChange("giocatore", "video_highlights", value)}
						disabled={draft.highlights_privati}
						labelAddon={(
							<Tooltip>
								<TooltipTrigger render={<button type="button"
								                                className="inline-flex size-5 items-center justify-center rounded-full text-brand-indigo outline-none focus-visible:ring-2 focus-visible:ring-brand-indigo/40"
								                                aria-label="Informazioni sul link video highlights"/>}>
									<CircleHelpIcon className="size-4"/>
								</TooltipTrigger>
								<TooltipContent className={"block"}>
									Carica il video su una piattaforma come YouTube e inserisci qui il link pubblico.
								</TooltipContent>
							</Tooltip>
						)}
					/>

					<Field orientation="horizontal">
						<Checkbox
							id={`${prefix}-highlights-privati`}
							checked={draft.highlights_privati}
							onCheckedChange={(checked) => {
								const privateHighlights = checked;
								onChange("giocatore", "highlights_privati", privateHighlights);
								if (privateHighlights) {
									onChange("giocatore", "richiede_caricamento_highlights", false);
									onChange("giocatore", "video_highlights", "");
								}
							}}
						/>
						<FieldContent>
							<FieldLabel htmlFor={`${prefix}-highlights-privati`} className="font-normal">
								Possiedo dei video, ma voglio renderli disponibili solo a chi mostra interesse
							</FieldLabel>
						</FieldContent>
					</Field>
				</FieldGroup>
				<CareerHistoryFields
					current={<CurrentPlayerCareerFields prefix={prefix} draft={draft} onFromChange={value => onChange("giocatore", "squadra_attuale_dal", value)} />}
					idPrefix={`${prefix}-storico-carriera`}
					esperienze={toExperiences(draft.storico_carriera)}
					setEsperienze={experienceSetter(draft.storico_carriera, (value) => onChange("giocatore", "storico_carriera", value))}
				/>
			</>)}
		</>
	);
}

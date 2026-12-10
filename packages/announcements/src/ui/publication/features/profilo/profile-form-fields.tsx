"use client";

import {normalizePlayerMeasurement, playerMeasurementError} from "@bacheca/announcements/features/profilo/player-measurements";
import type {ComponentProps} from "react";
import type {AnonymousNameProfileType} from "@bacheca/announcements/features/profilo/profile-public-name";
import {Checkbox} from "../../components/ui/checkbox";
import {Field, FieldContent, FieldDescription, FieldError, FieldGroup, FieldLabel, FieldLegend, FieldSet} from "../../components/ui/field";
import {Input} from "../../components/ui/input";
import {REGIONI_ITALIANE} from "@bacheca/announcements/const/defaultConstants";
import {Select, SelectContent, SelectGroup, SelectItem, SelectLabel, SelectTrigger, SelectValue} from "../../components/ui/select";
import {Textarea} from "../../components/ui/textarea";
import ProfileLocationsField from "./ProfileLocationsField";
import {allowsForeignProfileRegion} from "@bacheca/announcements/features/profilo/profile-location-regions";
import type {ProfileDraftUpdater, ProfileLocationDraft, ProfileLocations, ProfileType} from "@bacheca/announcements/features/profilo/profile-model";
import {PROFILE_SOCIAL_LINK_OPTIONS} from "@bacheca/announcements/features/profilo/profile-social-links";
import type {ProfileSocialLinks, ProfileSocialPlatform} from "@bacheca/announcements/features/profilo/profile-social-links";
import {PROFILE_SOCIAL_ICONS} from "./profile-social-icons";
import DataNascitaFields from "../pubblica-annuncio/components/InputFields/DataNascitaFields";
import LinkAnnuncioField from "../pubblica-annuncio/components/InputFields/LinkAnnuncioField";
import OptionalLabel from "../pubblica-annuncio/components/InputFields/OptionalLabel";
import {stateSetter} from "./profile-form-values";

export function RequiredMark() {
	return <span aria-hidden="true" className="text-destructive">*</span>;
}

interface ProfileTextFieldProps {
	id: string;
	label: string;
	value: string | null;
	onChange: (value: string) => void;
	placeholder?: string;
	type?: ComponentProps<typeof Input>["type"];
	min?: ComponentProps<typeof Input>["min"];
	step?: ComponentProps<typeof Input>["step"];
	maxLength?: number;
	required?: boolean;
	error?: string;
}

export function ProfileTextField({
	                          id,
	                          label,
	                          value,
	                          onChange,
	                          placeholder,
	                          type = "text",
	                          min,
	                          step,
	                          maxLength = 160,
	                          required = false,
	                          error,
                          }: ProfileTextFieldProps) {
	return (
		<Field data-invalid={Boolean(error)}>
			<FieldLabel htmlFor={id}>{label} {required ? <RequiredMark/> : <OptionalLabel/>}</FieldLabel>
			<Input
				id={id}
				type={type}
				value={value ?? ""}
				onChange={(event) => onChange(event.target.value)}
				placeholder={placeholder}
				min={min}
				step={step}
				maxLength={maxLength}
				required={required}
				aria-required={required}
				aria-invalid={Boolean(error)}
			/>
			{error && <FieldError>{error}</FieldError>}
		</Field>
	);
}

export function ProfileMeasurementField({id, label, value, onChange, kind, error}: {
	id: string; label: string; value: string | null; onChange: (value: string) => void; kind: "height" | "weight"; error?: string;
}) {
	const validationError = playerMeasurementError(value, kind) ?? error;
	return <Field data-invalid={Boolean(validationError)}>
		<FieldLabel htmlFor={id}>{label} <OptionalLabel /></FieldLabel>
		<Input id={id} inputMode={kind === "height" ? "numeric" : "decimal"} value={value ?? ""} maxLength={160}
			placeholder={kind === "height" ? "Es. 180" : "Es. 75,5"}
			onChange={event => {
				const next = event.target.value;
				if ((kind === "height" ? /^\d*$/ : /^\d*(?:[.,]\d?)?$/).test(next)) onChange(next);
			}}
			onBlur={() => {const next = normalizePlayerMeasurement(value, kind); if (next !== undefined) onChange(next ?? "");}}
			aria-invalid={Boolean(validationError)} aria-describedby={validationError ? `${id}-error` : undefined} />
		{validationError && <FieldError id={`${id}-error`}>{validationError}</FieldError>}
	</Field>;
}

interface ProfileTextareaFieldProps {
	id: string;
	label: string;
	value: string | null;
	onChange: (value: string) => void;
	placeholder?: string;
	maxLength?: number;
}

export function ProfileTextareaField({
	                              id,
	                              label,
	                              value,
	                              onChange,
	                              placeholder,
	                              maxLength = 5000,
                              }: ProfileTextareaFieldProps) {
	const resolvedValue = value ?? "";

	return (
		<Field>
			<div className="flex items-center justify-between gap-3">
				<FieldLabel htmlFor={id}>{label} <OptionalLabel/></FieldLabel>
				<span className="text-xs text-muted-foreground">{resolvedValue.length}/{maxLength}</span>
			</div>
			<Textarea
				id={id}
				value={resolvedValue}
				onChange={(event) => onChange(event.target.value.slice(0, maxLength))}
				placeholder={placeholder}
				maxLength={maxLength}
				className="min-h-28 resize-y"
			/>
		</Field>
	);
}

type SelectOption = { value: string; label: string };

type SelectOptionGroup = { label: string; options: readonly SelectOption[] };

interface ProfileSelectFieldProps {
	id: string;
	label: string;
	value: string | null;
	onChange: (value: string) => void;
	options?: readonly SelectOption[];
	groups?: readonly SelectOptionGroup[];
	placeholder?: string;
	required?: boolean;
	error?: string;
	disabled?: boolean;
}

export function ProfileSelectField({
	                            id,
	                            label,
	                            value,
	                            onChange,
	                            options,
	                            groups,
	                            placeholder = "Non specificare",
	                            required = false,
	                            error,
	                            disabled = false,
                            }: ProfileSelectFieldProps) {
	const availableOptions = groups?.flatMap(group => group.options) ?? options ?? [];
	const items = required ? availableOptions : [{value: null, label: placeholder}, ...availableOptions];

	return (
		<Field data-invalid={Boolean(error)} data-disabled={disabled}>
			<FieldLabel htmlFor={id}>{label} {required ? <RequiredMark/> : <OptionalLabel/>}</FieldLabel>
			<Select items={items} value={value || null} onValueChange={(nextValue) => onChange(nextValue ?? "")}>
				<SelectTrigger id={id} className="w-full" disabled={disabled} aria-required={required}
				               aria-invalid={Boolean(error)}>
					{required ? <SelectValue placeholder={placeholder}/> : <SelectValue/>}
				</SelectTrigger>
				<SelectContent>
					{!required && <SelectGroup><SelectItem value={null}>{placeholder}</SelectItem></SelectGroup>}
					{groups ? groups.map(group => <SelectGroup key={group.label}>
						<SelectLabel>{group.label}</SelectLabel>
						{group.options.map(item => <SelectItem key={item.value}
						                                       value={item.value}>{item.label}</SelectItem>)}
					</SelectGroup>) : <SelectGroup>{availableOptions.map(item => <SelectItem key={item.value}
					                                                                         value={item.value}>{item.label}</SelectItem>)}</SelectGroup>}
				</SelectContent>
			</Select>
			{error && <FieldError>{error}</FieldError>}
		</Field>
	);
}

interface PersonalDataFieldsProps {
	prefix: string;
	nome: string | null;
	giornoNascita: string | null;
	meseNascita: string | null;
	annoNascita: string | null;
	onNomeChange: (value: string) => void;
	onGiornoNascitaChange: (value: string) => void;
	onMeseNascitaChange: (value: string) => void;
	onAnnoNascitaChange: (value: string) => void;
	nameRequired?: boolean;
	nameError?: string;
	yearRequired?: boolean;
	yearError?: string;
}

export function PersonalDataFields({
	                            prefix,
	                            nome,
	                            giornoNascita,
	                            meseNascita,
	                            annoNascita,
	                            onNomeChange,
	                            onGiornoNascitaChange,
	                            onMeseNascitaChange,
	                            onAnnoNascitaChange,
	                            nameRequired = false,
	                            nameError,
	                            yearRequired = false,
	                            yearError,
                            }: PersonalDataFieldsProps) {
	return (
		<>
			<ProfileTextField
				id={`${prefix}-nome`}
				label="Nome"
				value={nome}
				onChange={onNomeChange}
				placeholder="Mario"
				required={nameRequired}
				error={nameError}
			/>
			<DataNascitaFields
				idPrefix={prefix}
				giornoNascita={giornoNascita ?? ""}
				setGiornoNascita={stateSetter(giornoNascita ?? "", onGiornoNascitaChange)}
				meseNascita={meseNascita ?? ""}
				setMeseNascita={stateSetter(meseNascita ?? "", onMeseNascitaChange)}
				annoNascita={annoNascita ?? ""}
				setAnnoNascita={stateSetter(annoNascita ?? "", onAnnoNascitaChange)}
				yearRequired={yearRequired}
				yearError={yearError}
			/>
		</>
	);
}

interface LocationsFieldProps {
	allowedRegions?: readonly string[];
	type: ProfileType;
	prefix: string;
	locations: ProfileLocations;
	onLocationsChange: (type: ProfileType, value: ProfileLocationDraft[]) => void;
	required?: boolean;
	error?: string | null;
}

export function LocationsField({
	                        type,
	                        prefix,
	                        locations,
	                        onLocationsChange,
	                        required = false,
	                        error,
	                        allowedRegions
                        }: LocationsFieldProps) {
	const single = type !== "torneo-evento" && type !== "campi-impianti-sportivi" && type !== "creators" && type !== "servizi-consulenze";
	const label = type === "torneo-evento"
		? "Zona di svolgimento manifestazione"
		: type === "squadra" ? "Dove ha sede la squadra?" : type === "creators" ? "Di che zona/e ti occupi" : type === "servizi-consulenze" ? "Aree di interesse per la tua attività" : single ? "In che zona vivi?" : "Regioni interessate";
	return (
		<ProfileLocationsField
			allowForeignRegion={allowsForeignProfileRegion(type)}
			allowedRegions={allowedRegions}
			idPrefix={`${prefix}-regions`}
			mode={single ? "single" : "multiple"}
			label={label}
			value={locations[type]}
			onValueChange={(value) => onLocationsChange(type, value)}
			required={required}
			error={error}
		/>
	);
}

export function FacilityLocationField({
	                               prefix,
	                               locations,
	                               onLocationsChange,
	                               address,
	                               onAddressChange,
	                               error,
                               }: {
	prefix: string;
	locations: ProfileLocationDraft[];
	onLocationsChange: (value: ProfileLocationDraft[]) => void;
	address: string | null;
	onAddressChange: (value: string) => void;
	error?: string;
}) {
	const selected = locations[0];
	const region = selected?.regione ?? "";
	return (
		<FieldSet data-invalid={Boolean(error)}>
			<FieldLegend variant="label" className="field-legend-title">Sede dell’impianto/struttura</FieldLegend>
			<FieldGroup className="grid gap-4 sm:grid-cols-2">
				<Field data-invalid={Boolean(error && !region)}>
					<FieldLabel htmlFor={`${prefix}-facility-region`}>Regione <RequiredMark/></FieldLabel>
					<Select value={region || null}
					        onValueChange={(value) => onLocationsChange(value ? [{regione: value, citta: null}] : [])}>
						<SelectTrigger id={`${prefix}-facility-region`} className="w-full" aria-required="true"
						               aria-invalid={Boolean(error && !region)}><SelectValue
							placeholder="Seleziona una regione"/></SelectTrigger>
						<SelectContent><SelectItem value={null}>Seleziona una
							regione</SelectItem>{REGIONI_ITALIANE.map(({nome}) => <SelectItem key={nome}
						                                                                      value={nome}>{nome}</SelectItem>)}
						</SelectContent>
					</Select>
				</Field>
				<Field data-invalid={Boolean(error && region && !selected?.citta)}>
					<FieldLabel htmlFor={`${prefix}-facility-city`}>Città/comune <RequiredMark/></FieldLabel>
					<Input id={`${prefix}-facility-city`} value={selected?.citta ?? ""}
					       onChange={(event) => onLocationsChange([{
						       regione: region,
						       citta: event.target.value || null
					       }])} disabled={!region} maxLength={120} required aria-required="true"
					       aria-invalid={Boolean(error && region && !selected?.citta)} placeholder="Es. Roma"/>
				</Field>
				<Field className="sm:col-span-2">
					<FieldLabel htmlFor={`${prefix}-facility-address`}>Indirizzo <OptionalLabel/></FieldLabel>
					<Input id={`${prefix}-facility-address`} value={address ?? ""}
					       onChange={(event) => onAddressChange(event.target.value)} maxLength={160}
					       placeholder="Via Roma 1"/>
				</Field>
			</FieldGroup>
			{error && <FieldError>{error}</FieldError>}
			{locations.length > 1 &&
                <FieldDescription>Seleziona nuovamente la sede per sostituire le località storiche con una sola Regione
                    e Città/comune.</FieldDescription>}
		</FieldSet>
	);
}

export function AnonymousNameField({type, prefix, checked, onChange}: {
	type: AnonymousNameProfileType;
	prefix: string;
	checked: boolean;
	onChange: ProfileDraftUpdater;
}) {
	return <Field orientation="horizontal">
		<Checkbox id={`${prefix}-nominativo-anonimo`} checked={checked}
		          onCheckedChange={(value) => onChange(type, "nominativo_anonimo", value)}/>
		<FieldContent className={"gap-px"}>
			<FieldLabel htmlFor={`${prefix}-nominativo-anonimo`}>Mantieni anonimo il mio nominativo</FieldLabel>
			<FieldDescription>Il nominativo non sarà mostrato pubblicamente negli annunci e nella pagina del
				profilo.</FieldDescription>
		</FieldContent>
	</Field>;
}

export function ProfileSocialLinksFields({
	                                  socialLinks,
	                                  onSocialLinksChange,
                                  }: {
	socialLinks: ProfileSocialLinks;
	onSocialLinksChange: (platform: ProfileSocialPlatform, value: string) => void;
}) {
	return (
		<FieldSet>
			<FieldLegend variant="label" className="field-legend-title mb-1">Social</FieldLegend>
			<FieldDescription>
				Mostra i profili che vuoi rendere pubblici sul tuo profilo
			</FieldDescription>
			<FieldGroup className="grid gap-4 sm:grid-cols-2">
				{PROFILE_SOCIAL_LINK_OPTIONS.map(({platform, label, placeholder}) => {
					const Icon = PROFILE_SOCIAL_ICONS[platform];
					return (
						<div key={platform} className={platform === "website" ? "sm:col-span-2" : undefined}>
							<LinkAnnuncioField
								idPrefix={`profile-social-${platform}`}
								label={<>
									<Icon className="size-4 shrink-0" aria-hidden="true"
									      data-social-brand={platform}/>{label}
								</>}
								placeholder={placeholder}
								description={`Inserisci il link completo del tuo profilo ${label}.`}
								value={socialLinks[platform]}
								onValueChange={(value) => onSocialLinksChange(platform, value)}
							/>
						</div>
					);
				})}
			</FieldGroup>
		</FieldSet>
	);
}

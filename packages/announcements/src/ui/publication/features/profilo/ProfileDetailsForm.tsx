"use client";

import {useDisabledFieldset} from "../../components/ui/disabled-fieldset";
import type {ReactNode} from "react";
import {FieldGroup, FieldLegend, FieldSet} from "../../components/ui/field";
import type {ProfileDrafts, ProfileDraftUpdater, ProfileLocationDraft, ProfileLocations, ProfileType} from "@bacheca/announcements/features/profilo/profile-model";
import type {ProfileSocialLinks, ProfileSocialPlatform} from "@bacheca/announcements/features/profilo/profile-social-links";
import type {ProfileValidationErrors} from "@bacheca/announcements/features/profilo/profile-required-fields";
import {LocationsField, ProfileSocialLinksFields} from "./profile-form-fields";
import {GiocatoreFields} from "./sections/GiocatoreFields";
import {SquadraFields} from "./sections/SquadraFields";
import {StaffSportivoFields} from "./sections/StaffSportivoFields";
import {ServiziConsulenzeFields} from "./sections/ServiziConsulenzeFields";
import {ArbitroFields} from "./sections/ArbitroFields";
import {CreatorFields} from "./sections/CreatorFields";
import {TorneoEventoFields} from "./sections/TorneoEventoFields";
import {CampiImpiantiFields} from "./sections/CampiImpiantiFields";

type ProfileDetailsFormProps = {
	disabled?: boolean;
	professionalRegions?: readonly string[];
	type: ProfileType;
	drafts: ProfileDrafts;
	locations: ProfileLocations;
	onChange: ProfileDraftUpdater;
	onLocationsChange: (type: ProfileType, value: ProfileLocationDraft[]) => void;
	errors?: ProfileValidationErrors;
} & (
	| {mode?: "full"; socialLinks: ProfileSocialLinks; onSocialLinksChange: (platform: ProfileSocialPlatform, value: string) => void}
	| {mode: "registration"}
);

function ProfileFields({
	type, drafts, locations, onLocationsChange, ...section
}: {
	type: ProfileType;
	drafts: ProfileDrafts;
	prefix: string;
	onChange: ProfileDraftUpdater;
	locations: ProfileLocations;
	onLocationsChange: (type: ProfileType, value: ProfileLocationDraft[]) => void;
	profileLocation: ReactNode;
	requiredFields: boolean;
	requiredOnly: boolean;
	errors: ProfileValidationErrors;
}) {
	switch (type) {
		case "giocatore": return <GiocatoreFields draft={drafts[type]} {...section} />;
		case "squadra": return <SquadraFields draft={drafts[type]} {...section} />;
		case "staff-sportivo": return <StaffSportivoFields draft={drafts[type]} {...section} />;
		case "servizi-consulenze": return <ServiziConsulenzeFields draft={drafts[type]} {...section} />;
		case "arbitro": return <ArbitroFields draft={drafts[type]} {...section} />;
		case "creators": return <CreatorFields draft={drafts[type]} {...section} />;
		case "torneo-evento": return <TorneoEventoFields draft={drafts[type]} {...section} />;
		case "campi-impianti-sportivi": return <CampiImpiantiFields
			draft={drafts[type]}
			prefix={section.prefix}
			onChange={section.onChange}
			requiredFields={section.requiredFields}
			errors={section.errors}
			locations={locations[type]}
			onLocationsChange={value => onLocationsChange(type, value)}
		/>;
	}
}

export default function ProfileDetailsForm(props: ProfileDetailsFormProps) {
	const {disabled = false, type, drafts, locations, onChange, onLocationsChange, errors = {}, professionalRegions} = props;
	const requiredOnly = props.mode === "registration";
	const prefix = `registration-profile-${type}`;
	const locked = useDisabledFieldset(disabled);
	const changeProfile: ProfileDraftUpdater = (...args) => {
		if (!locked) onChange(...args);
	};
	const changeLocations: ProfileDetailsFormProps["onLocationsChange"] = (...args) => {
		if (!locked) onLocationsChange(...args);
	};
	const profileLocation = type === "campi-impianti-sportivi" ? null : (
		<LocationsField
			type={type}
			allowedRegions={type === "servizi-consulenze" ? professionalRegions ?? [] : undefined}
			prefix={prefix}
			locations={locations}
			onLocationsChange={changeLocations}
			required
			error={errors.locations ?? null}
		/>
	);
	return (
		<FieldSet disabled={locked} className="[&_input::placeholder]:text-sm [&_textarea::placeholder]:text-sm">
			<FieldLegend variant="label" className="field-legend-title mb-2">Inserisci i dati del tuo
				profilo:</FieldLegend>
			<FieldGroup spacing="mixed" className="mt-2">
				<ProfileFields type={type} drafts={drafts} prefix={prefix} onChange={changeProfile}
				               locations={locations} onLocationsChange={changeLocations} requiredFields={true} requiredOnly={requiredOnly}
				               profileLocation={profileLocation} errors={errors}/>
				{props.mode !== "registration" && (
					<ProfileSocialLinksFields socialLinks={props.socialLinks} onSocialLinksChange={(...args) => {
						if (!locked) props.onSocialLinksChange(...args);
					}} />
				)}
			</FieldGroup>
		</FieldSet>
	);
}

export {OpeningHoursField} from "./OpeningHoursField";

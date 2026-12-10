"use client";

import {type Dispatch, type SetStateAction} from "react";
import {Field, FieldDescription, FieldError, FieldGroup, FieldLabel, FieldLegend, FieldSet} from "../../../components/ui/field";
import {Input} from "../../../components/ui/input";
import ProfileLocationsField from "../../profilo/ProfileLocationsField";
import type {ProfileLocationDraft} from "@bacheca/announcements/features/profilo/profile-model";
import ImmagineAnnuncioField from "./InputFields/ImmagineAnnuncioField";
import LinkAnnuncioField from "./InputFields/LinkAnnuncioField";
import OptionalLabel from "./InputFields/OptionalLabel";
import type {AnnouncementDetailsDrafts, AnnouncementExtras, AnnouncementValidationErrors, PublishableProfileType, TeamAnnouncementSubtype} from "@bacheca/announcements/features/pubblica-annuncio/publish-model";
import {PrivateContactFields, type PrivateContactFieldsProps} from "./PrivateContactFields";
import {AnnouncementTypeFields} from "./AnnouncementTypeFields";

export {PrivateContactFields} from "./PrivateContactFields";

interface AnnouncementDetailsFormProps extends PrivateContactFieldsProps {
	showPrivateContacts?: boolean;
	section?: "all" | "details" | "contacts";
	profileType: PublishableProfileType;
	registered: boolean;
	teamSubtype: TeamAnnouncementSubtype | null;
	announcementTitle: string;
	onAnnouncementTitleChange: (value: string) => void;
	drafts: AnnouncementDetailsDrafts;
	onDraftsChange: Dispatch<SetStateAction<AnnouncementDetailsDrafts>>;
	locations: ProfileLocationDraft[];
	onLocationsChange: (value: ProfileLocationDraft[]) => void;
	extras: AnnouncementExtras;
	onExtrasChange: Dispatch<SetStateAction<AnnouncementExtras>>;
	image: File | null;
	onImageChange: (value: File | null) => void;
	errors?: AnnouncementValidationErrors;
	allowedRegions?: readonly string[];
}

export default function AnnouncementDetailsForm({
	section = "all",
	profileType,
	showPrivateContacts = true,
	showMinorContactNotice,
	teamSubtype,
	announcementTitle,
	onAnnouncementTitleChange,
	drafts,
	onDraftsChange,
	locations,
	onLocationsChange,
	contacts,
	onContactsChange,
	extras,
	onExtrasChange,
	image,
	onImageChange,
	errors = {},
	allowedRegions,
}: AnnouncementDetailsFormProps) {
	const updateDraft = <
		Key extends keyof AnnouncementDetailsDrafts,
		FieldName extends keyof AnnouncementDetailsDrafts[Key],
	>(key: Key, field: FieldName, value: AnnouncementDetailsDrafts[Key][FieldName]) => {
		onDraftsChange((previous) => ({
			...previous,
			[key]: {...previous[key], [field]: value},
		}));
	};

	const announcementLocations = (
		<ProfileLocationsField
			idPrefix="announcement-locations"
			value={locations}
			onValueChange={onLocationsChange}
			allowedRegions={allowedRegions}
			label={profileType === "creators" ? "Di che zona/e ti occupi" : profileType === "torneo-evento" ? "Zona/e di svolgimento per questo torneo" : "Zone di ricerca"}
			required
			error={errors.locations ?? null}
		/>
	);

	return (
		<FieldGroup spacing="sections">
			{section !== "contacts" && <FieldSet>
				<FieldLegend variant="label" className="field-legend-title mb-4">Inserisci i dati dell&apos;annuncio:</FieldLegend>
				{errors.type && (
					<Field data-invalid>
						<FieldError>{errors.type}</FieldError>
					</Field>
				)}
				<AnnouncementTypeFields profileType={profileType} teamSubtype={teamSubtype}
					drafts={drafts} onDraftsChange={onDraftsChange} updateDraft={updateDraft} errors={errors}
					announcementLocations={announcementLocations} locations={locations}
					onLocationsChange={onLocationsChange} allowedRegions={allowedRegions} />

				<FieldGroup>
					<Field data-invalid={Boolean(errors.title)}>
						<div className="flex items-center justify-between gap-3">
							<FieldLabel htmlFor="announcement-title">Titolo annuncio <OptionalLabel /></FieldLabel>
							<span className="text-xs text-muted-foreground">{announcementTitle.length}/50</span>
						</div>
						<Input
							id="announcement-title"
							value={announcementTitle}
							onChange={(event) => onAnnouncementTitleChange(event.target.value.slice(0, 50))}
							maxLength={50}
							placeholder="Lascia vuoto per usare il titolo predefinito"
							aria-invalid={Boolean(errors.title)}
						/>
						{errors.title && <FieldError>{errors.title}</FieldError>}
					</Field>
				</FieldGroup>
			</FieldSet>}

			{section !== "details" && (
				<>
					{showPrivateContacts && <PrivateContactFields contacts={contacts} onContactsChange={onContactsChange} showMinorContactNotice={showMinorContactNotice} errors={errors} />}
					<FieldSet>
						<FieldLegend variant="label" className="field-legend-title mb-1.5">Contenuti aggiuntivi</FieldLegend>
						<FieldDescription>Tutti questi campi sono facoltativi e vengono pubblicati insieme all’annuncio.</FieldDescription>
						<FieldGroup>
							<LinkAnnuncioField
								idPrefix="announcement"
								value={extras.genericLink}
								onValueChange={(genericLink) => onExtrasChange((previous) => ({...previous, genericLink}))}
								error={errors.genericLink}
							/>
							<ImmagineAnnuncioField idPrefix="announcement" value={image} onValueChangeAction={onImageChange} />
						</FieldGroup>
					</FieldSet>
				</>
			)}
		</FieldGroup>
	);
}

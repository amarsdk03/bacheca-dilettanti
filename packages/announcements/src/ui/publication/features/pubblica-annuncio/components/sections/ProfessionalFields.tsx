import {Field, FieldError, FieldGroup, FieldLabel} from "../../../../components/ui/field";
import {Select, SelectContent, SelectItem, SelectTrigger, SelectValue} from "../../../../components/ui/select";
import CategorieCalcioMultiselectField from "../InputFields/CategorieCalcioMultiselectField";
import FiguraProfessionaleMultiselectField from "../InputFields/FiguraProfessionaleMultiselectField";
import OptionalLabel from "../InputFields/OptionalLabel";
import TipologiaCalcioMultiselectField from "../InputFields/TipologiaCalcioMultiselectField";
import {STAFF_CATEGORY_GROUPS, staffCategoryKey, staffCategoryLabel} from "@bacheca/announcements/features/pubblica-annuncio/types/staff-category-catalog";
import {DescriptionField, TextField} from "../announcement-fields";
import type {AnnouncementTypeFieldsProps} from "../announcement-type-fields-props";

export function StaffFields({drafts, errors, updateDraft, announcementLocations}: AnnouncementTypeFieldsProps) {
	return (
		<FieldGroup>
			<TipologiaCalcioMultiselectField value={drafts.staffSportivo.tipologie_sport} onValueChange={(value) => updateDraft("staffSportivo", "tipologie_sport", value)} required error={errors.sports} />
			{announcementLocations}
			<CategorieCalcioMultiselectField label="Categoria/Settore cercato" items={STAFF_CATEGORY_GROUPS} optionValueAction={staffCategoryKey} formatValueAction={staffCategoryLabel} value={drafts.staffSportivo.categorie_ricercate} onValueChangeAction={(value) => updateDraft("staffSportivo", "categorie_ricercate", value)} anyExclusive error={errors.staffCategories} />
			<Field data-invalid={Boolean(errors.staffTravel)}>
				<FieldLabel htmlFor="staff-travel">Disponibilità agli spostamenti <OptionalLabel /></FieldLabel>
				<Select value={drafts.staffSportivo.disponibilita_spostamento || null} onValueChange={(value) => updateDraft("staffSportivo", "disponibilita_spostamento", value ?? "")}>
					<SelectTrigger id="staff-travel" className="w-full" aria-invalid={Boolean(errors.staffTravel)}><SelectValue placeholder="Non specificata" /></SelectTrigger>
					<SelectContent><SelectItem value={null}>Non specificare</SelectItem><SelectItem value="Si">Sì</SelectItem><SelectItem value="No">No</SelectItem><SelectItem value="Da valutare">Da valutare</SelectItem></SelectContent>
				</Select>
				{errors.staffTravel && <FieldError>{errors.staffTravel}</FieldError>}
			</Field>
			<DescriptionField id="staff-description" label="Informazioni aggiuntive" value={drafts.staffSportivo.descrizione_aggiuntiva} onChange={(value) => updateDraft("staffSportivo", "descrizione_aggiuntiva", value)} error={errors.description} placeholder="Descrivi l’opportunità professionale che cerchi..." />
		</FieldGroup>
	);
}

export function RefereeFields({drafts, errors, updateDraft, announcementLocations}: AnnouncementTypeFieldsProps) {
	return (
		<FieldGroup>
			<TipologiaCalcioMultiselectField value={drafts.arbitro.tipologie_sport} onValueChange={(value) => updateDraft("arbitro", "tipologie_sport", value)} required error={errors.sports} />
			{announcementLocations}
			<div className="grid gap-4 sm:grid-cols-2">
				<Field>
					<FieldLabel htmlFor="referee-car">Automunito <OptionalLabel /></FieldLabel>
					<Select value={drafts.arbitro.automunito || null} onValueChange={(value) => updateDraft("arbitro", "automunito", value ?? "")}>
						<SelectTrigger id="referee-car" className="w-full"><SelectValue placeholder="Non specificato" /></SelectTrigger>
						<SelectContent><SelectItem value={null}>Non specificare</SelectItem><SelectItem value="Si">Sì</SelectItem><SelectItem value="No">No</SelectItem></SelectContent>
					</Select>
				</Field>
				<Field>
					<FieldLabel htmlFor="referee-travel">Disponibilità agli spostamenti <OptionalLabel /></FieldLabel>
					<Select value={drafts.arbitro.disponibilita_spostamento || null} onValueChange={(value) => updateDraft("arbitro", "disponibilita_spostamento", value ?? "")}>
						<SelectTrigger id="referee-travel" className="w-full"><SelectValue placeholder="Non specificata" /></SelectTrigger>
						<SelectContent><SelectItem value={null}>Non specificare</SelectItem><SelectItem value="Si">Sì</SelectItem><SelectItem value="No">No</SelectItem></SelectContent>
					</Select>
				</Field>
			</div>
			<DescriptionField id="referee-description" label="Informazioni aggiuntive" value={drafts.arbitro.descrizione_aggiuntiva} onChange={(value) => updateDraft("arbitro", "descrizione_aggiuntiva", value)} error={errors.description} placeholder="Descrivi disponibilità e tipo di incarichi cercati..." />
		</FieldGroup>
	);
}

export function ServiceFields({drafts, errors, updateDraft, announcementLocations}: AnnouncementTypeFieldsProps) {
	return (
		<FieldGroup>
			<FiguraProfessionaleMultiselectField label="Figure professionali" value={drafts.serviziConsulenze.figura_professionale} onValueChange={(value) => updateDraft("serviziConsulenze", "figura_professionale", value)} required error={errors.professionalRole} />
			<DescriptionField id="service-presentation" label="Contenuto" value={drafts.serviziConsulenze.presentazione_servizi} onChange={(value) => updateDraft("serviziConsulenze", "presentazione_servizi", value)} required error={errors.servicePresentation} />
			{announcementLocations}
			<TipologiaCalcioMultiselectField value={drafts.serviziConsulenze.tipologie_sport} onValueChange={(value) => updateDraft("serviziConsulenze", "tipologie_sport", value)} />
			<TextField id="service-specialization" label="Specializzazione" value={drafts.serviziConsulenze.specializzazione} onChange={(value) => updateDraft("serviziConsulenze", "specializzazione", value)} placeholder="Ambito o disciplina di specializzazione" />
			<DescriptionField id="service-description" label="Promozione/offerta per la Community" value={drafts.serviziConsulenze.descrizione_aggiuntiva} onChange={(value) => updateDraft("serviziConsulenze", "descrizione_aggiuntiva", value)} />
		</FieldGroup>
	);
}

export function CreatorFields({drafts, updateDraft, announcementLocations}: AnnouncementTypeFieldsProps) {
	return (
		<FieldGroup>
			{announcementLocations}
			<DescriptionField
				id="creator-announcement-description"
				label="Contenuto dell’annuncio"
				value={drafts.creator.descrizione_post}
				onChange={(value) => updateDraft("creator", "descrizione_post", value)}
				recommended
			/>
		</FieldGroup>
	);
}

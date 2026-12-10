import {Field, FieldError, FieldGroup, FieldLabel} from "../../../../components/ui/field";
import MoneyField from "../InputFields/MoneyField";
import {Select, SelectContent, SelectItem, SelectTrigger, SelectValue} from "../../../../components/ui/select";
import FiguraProfessionaleMultiselectField from "../InputFields/FiguraProfessionaleMultiselectField";
import {RequiredMark} from "../InputFields/FieldRequirementIndicator";
import MultiselectField from "../InputFields/MultiselectField";
import OptionalLabel from "../InputFields/OptionalLabel";
import RuoloPrincipaleMultiselectField from "../InputFields/RuoloPrincipaleMultiselectField";
import {ANNATE_OPTIONS, RUOLI_SPECIFICI_PER_RUOLO} from "@bacheca/announcements/features/pubblica-annuncio/types/pubblicaAnnuncio";
import {getPlayerSpecificRoleGroups} from "@bacheca/announcements/features/profilo/player-roles";
import {DescriptionField, TextField} from "../announcement-fields";
import type {AnnouncementTypeFieldsProps} from "../announcement-type-fields-props";

export function TeamPlayerFields({drafts, errors, updateDraft, onDraftsChange, announcementLocations}: AnnouncementTypeFieldsProps) {
	const roleGroups = getPlayerSpecificRoleGroups(drafts.squadraCercaGiocatore.ruoli_principali);
	const playerSpecificRoles = Array.from(new Set(
		drafts.squadraCercaGiocatore.ruoli_principali.flatMap((role) => RUOLI_SPECIFICI_PER_RUOLO[role] ?? []),
	));
	return (
		<FieldGroup>
			<RuoloPrincipaleMultiselectField
				label="Ruolo/i cercati"
				value={drafts.squadraCercaGiocatore.ruoli_principali}
				onValueChange={(value) => {
					const allowed = new Set(value.flatMap((role) => RUOLI_SPECIFICI_PER_RUOLO[role] ?? []));
					updateDraft("squadraCercaGiocatore", "ruoli_principali", value);
					updateDraft("squadraCercaGiocatore", "ruoli_secondari", drafts.squadraCercaGiocatore.ruoli_secondari.filter((role) => allowed.has(role)));
				}}
				required
				error={errors.mainRoles}
			/>
			{announcementLocations}
			<TextField id="team-player-group" label="Gruppo squadra" value={drafts.squadraCercaGiocatore.gruppo_squadra} onChange={(value) => updateDraft("squadraCercaGiocatore", "gruppo_squadra", value)} placeholder="Prima squadra, Allievi, Juniores, U15…" />
			<MultiselectField
				label="Ruoli specifici"
				options={playerSpecificRoles}
				groups={roleGroups}
				value={drafts.squadraCercaGiocatore.ruoli_secondari}
				onValueChange={(value) => updateDraft("squadraCercaGiocatore", "ruoli_secondari", value)}
				placeholder={playerSpecificRoles.length > 0 ? "Seleziona i ruoli specifici..." : "Seleziona prima un ruolo principale"}
			/>
			<div className="grid gap-4 sm:grid-cols-2">
				<Field data-invalid={Boolean(errors.yearFrom)}>
					<FieldLabel htmlFor="team-player-year-from">Annate dal <OptionalLabel /></FieldLabel>
					<Select value={drafts.squadraCercaGiocatore.annata_da || null} onValueChange={(value) => onDraftsChange((previous) => {
						const from = value ?? "";
						const to = previous.squadraCercaGiocatore.annata_a;
						return {...previous, squadraCercaGiocatore: {...previous.squadraCercaGiocatore, annata_da: from, annata_a: from && to && Number(to) >= Number(from) ? to : ""}};
					})}>
						<SelectTrigger id="team-player-year-from" className="w-full" aria-invalid={Boolean(errors.yearFrom)}><SelectValue placeholder="Qualsiasi" /></SelectTrigger>
						<SelectContent><SelectItem value={null}>Qualsiasi</SelectItem>{ANNATE_OPTIONS.map((year) => <SelectItem key={year} value={year}>{year}</SelectItem>)}</SelectContent>
					</Select>
					{errors.yearFrom && <FieldError>{errors.yearFrom}</FieldError>}
				</Field>
				<Field data-invalid={Boolean(errors.yearTo)} data-disabled={!drafts.squadraCercaGiocatore.annata_da}>
					<FieldLabel htmlFor="team-player-year-to">Annate al {drafts.squadraCercaGiocatore.annata_da ? <RequiredMark /> : <OptionalLabel />}</FieldLabel>
					<Select value={drafts.squadraCercaGiocatore.annata_a || null} onValueChange={(value) => updateDraft("squadraCercaGiocatore", "annata_a", value ?? "")}>
						<SelectTrigger id="team-player-year-to" className="w-full" disabled={!drafts.squadraCercaGiocatore.annata_da} aria-required={Boolean(drafts.squadraCercaGiocatore.annata_da)} aria-invalid={Boolean(errors.yearTo)}><SelectValue placeholder="Seleziona l'annata finale" /></SelectTrigger>
						<SelectContent><SelectItem value={null}>Seleziona</SelectItem>{ANNATE_OPTIONS.filter((year) => Number(year) >= Number(drafts.squadraCercaGiocatore.annata_da)).map((year) => <SelectItem key={year} value={year}>{year}</SelectItem>)}</SelectContent>
					</Select>
					{errors.yearTo && <FieldError>{errors.yearTo}</FieldError>}
				</Field>
			</div>
			<TextField id="team-player-season" label="Stagione" value={drafts.squadraCercaGiocatore.stagione} onChange={(value) => updateDraft("squadraCercaGiocatore", "stagione", value)} maxLength={80} placeholder="Es. 2026/2027" />
			<DescriptionField id="team-player-description" label="Informazioni aggiuntive" value={drafts.squadraCercaGiocatore.descrizione_aggiuntiva} onChange={(value) => updateDraft("squadraCercaGiocatore", "descrizione_aggiuntiva", value)} error={errors.description} placeholder="Indica requisiti, impegno richiesto e informazioni utili..." />
		</FieldGroup>
	);
}

export function TeamStaffFields({drafts, errors, updateDraft, announcementLocations}: AnnouncementTypeFieldsProps) {
	return (
		<FieldGroup>
			<FiguraProfessionaleMultiselectField label="Figure ricercate" value={drafts.squadraCercaStaff.figure_ricercate} onValueChange={(value) => updateDraft("squadraCercaStaff", "figure_ricercate", value)} required error={errors.professionalRole} />
			<DescriptionField id="team-staff-requirements" label="Requisiti" value={drafts.squadraCercaStaff.requisiti} onChange={(value) => updateDraft("squadraCercaStaff", "requisiti", value)} required error={errors.requirements} placeholder="Qualifiche, esperienza e disponibilità richieste..." />
			{announcementLocations}
			<div className="grid gap-4 sm:grid-cols-2">
				<TextField id="team-staff-sector" label="Gruppo squadra" value={drafts.squadraCercaStaff.settore} onChange={(value) => updateDraft("squadraCercaStaff", "settore", value)} placeholder="Prima squadra, Allievi, Juniores, U15…" />
				<MoneyField id="team-staff-compensation" label="Compenso mensile" value={drafts.squadraCercaStaff.compenso_mensile} onChange={(value) => updateDraft("squadraCercaStaff", "compenso_mensile", value)} error={errors.monthlyCompensation} />
			</div>
			<TextField id="team-staff-season" label="Stagione" value={drafts.squadraCercaStaff.stagione} onChange={(value) => updateDraft("squadraCercaStaff", "stagione", value)} maxLength={80} placeholder="Es. 2026/2027" />
			<DescriptionField id="team-staff-description" label="Informazioni aggiuntive" value={drafts.squadraCercaStaff.descrizione_aggiuntiva} onChange={(value) => updateDraft("squadraCercaStaff", "descrizione_aggiuntiva", value)} placeholder="Impegno settimanale, ambiente..." />
		</FieldGroup>
	);
}

export function TeamMatchFields({drafts, errors, updateDraft, announcementLocations}: AnnouncementTypeFieldsProps) {
	return (
		<FieldGroup>
			<TextField id="team-match-category" label="Categoria avversario cercata" value={drafts.squadraCercaPartita.categorie_avversario} onChange={(value) => updateDraft("squadraCercaPartita", "categorie_avversario", value)} required error={errors.matchCategories} placeholder="Inserisci la categoria" />
			{announcementLocations}
			<TextField id="team-match-group" label="Gruppo squadra" value={drafts.squadraCercaPartita.gruppo_squadra} onChange={(value) => updateDraft("squadraCercaPartita", "gruppo_squadra", value)} placeholder="Prima squadra, Allievi, Juniores, U15…" />
			<div className="grid gap-4 sm:grid-cols-2">
				<TextField id="team-match-from" label="Periodo dal" type="date" value={drafts.squadraCercaPartita.periodo_dal} onChange={(value) => updateDraft("squadraCercaPartita", "periodo_dal", value)} error={errors.periodFrom} />
				<TextField id="team-match-to" label="Periodo al" type="date" value={drafts.squadraCercaPartita.periodo_al} onChange={(value) => updateDraft("squadraCercaPartita", "periodo_al", value)} error={errors.periodTo} />
				<TextField id="team-match-time-from" label="Orario dalle" type="time" value={drafts.squadraCercaPartita.orario_dalle} onChange={(value) => updateDraft("squadraCercaPartita", "orario_dalle", value)} error={errors.matchTimeFrom} />
				<TextField id="team-match-time-to" label="Orario alle" type="time" value={drafts.squadraCercaPartita.orario_alle} onChange={(value) => updateDraft("squadraCercaPartita", "orario_alle", value)} error={errors.matchTimeTo ?? errors.matchTimes} />
			</div>
			<Field>
				<FieldLabel htmlFor="team-match-travel">Disponibilità alla trasferta <OptionalLabel /></FieldLabel>
				<Select value={drafts.squadraCercaPartita.disponibilita_trasferta || null} onValueChange={(value) => updateDraft("squadraCercaPartita", "disponibilita_trasferta", value ?? "")}>
					<SelectTrigger id="team-match-travel" className="w-full"><SelectValue placeholder="Non specificata" /></SelectTrigger>
					<SelectContent><SelectItem value={null}>Non specificare</SelectItem><SelectItem value="Si">Sì</SelectItem><SelectItem value="No">No</SelectItem></SelectContent>
				</Select>
			</Field>
			<DescriptionField id="team-match-description" label="Informazioni aggiuntive" value={drafts.squadraCercaPartita.descrizione_aggiuntiva} onChange={(value) => updateDraft("squadraCercaPartita", "descrizione_aggiuntiva", value)} placeholder="Es. Disponibilità del campo" />
		</FieldGroup>
	);
}

export function TeamSponsorFields({drafts, errors, updateDraft}: AnnouncementTypeFieldsProps) {
	return (
		<FieldGroup>
			<TextField id="team-sponsor-sector" label="Settore" value={drafts.squadraCercaSponsor.categoria_settore} onChange={(value) => updateDraft("squadraCercaSponsor", "categoria_settore", value)} required error={errors.sponsorSector} placeholder="Es. Tutta la società, Prima squadra, Settore Giovanile..." />
			<DescriptionField id="team-sponsor-offer" label="Visibilità offerta" value={drafts.squadraCercaSponsor.offerta_fornita} onChange={(value) => updateDraft("squadraCercaSponsor", "offerta_fornita", value)} required error={errors.sponsorOffer} placeholder="Iniziative, materiali, spazi e altre opportunità di visibilità..." />
			<DescriptionField id="team-sponsor-description" label="Informazioni aggiuntive" value={drafts.squadraCercaSponsor.descrizione_aggiuntiva} onChange={(value) => updateDraft("squadraCercaSponsor", "descrizione_aggiuntiva", value)} placeholder="Aggiungi eventuali dettagli utili..." />
		</FieldGroup>
	);
}

import {type Dispatch, type SetStateAction} from "react";
import {Field, FieldError, FieldGroup, FieldLabel} from "../../../../components/ui/field";
import {TIPOLOGIA_CALCIO_OPTIONS} from "@bacheca/announcements/features/pubblica-annuncio/types/tipologie-calcio";
import MoneyField from "../InputFields/MoneyField";
import {Select, SelectContent, SelectItem, SelectTrigger, SelectValue} from "../../../../components/ui/select";
import {RequiredMark} from "../InputFields/FieldRequirementIndicator";
import OptionalLabel from "../InputFields/OptionalLabel";
import PremiTrofeiFields from "../InputFields/PremiTrofeiFields";
import type {TournamentPrize} from "@bacheca/announcements/features/pubblica-annuncio/publish-model";
import {ANNATE_OPTIONS, MODALITA_ISCRIZIONE_OPTIONS} from "@bacheca/announcements/features/pubblica-annuncio/types/pubblicaAnnuncio";
import {DescriptionField, TextField} from "../announcement-fields";
import type {AnnouncementTypeFieldsProps} from "../announcement-type-fields-props";

export function TournamentFields({drafts, errors, updateDraft, onDraftsChange, announcementLocations}: AnnouncementTypeFieldsProps) {
	const setPrizes: Dispatch<SetStateAction<TournamentPrize[]>> = (nextValue) => {
		onDraftsChange(previous => {
			const tournament = previous.torneoEvento;
			const prizes = typeof nextValue === "function" ? nextValue(tournament.lista_premi_trofei) : nextValue;
			return {...previous, torneoEvento: {...tournament, lista_premi_trofei: prizes}};
		});
	};
	return (
		<FieldGroup>
			<TextField id="tournament-name" label="Nome torneo / evento" value={drafts.torneoEvento.nome_evento} onChange={(value) => updateDraft("torneoEvento", "nome_evento", value)} required error={errors.tournamentName} placeholder="Torneo estivo 2026" />
			<Field data-invalid={Boolean(errors.sports)}>
				<FieldLabel htmlFor="tournament-sport-type">Tipologia calcio <RequiredMark /></FieldLabel>
				<Select value={drafts.torneoEvento.tipologie_sport[0] ?? null} onValueChange={(value) => updateDraft("torneoEvento", "tipologie_sport", value ? [value] : [])}>
					<SelectTrigger id="tournament-sport-type" className="w-full" aria-required="true" aria-invalid={Boolean(errors.sports)}><SelectValue placeholder="Seleziona una tipologia" /></SelectTrigger>
					<SelectContent><SelectItem value={null}>Seleziona una tipologia</SelectItem>{TIPOLOGIA_CALCIO_OPTIONS.map((option) => <SelectItem key={option} value={option}>{option}</SelectItem>)}</SelectContent>
				</Select>
				{errors.sports && <FieldError>{errors.sports}</FieldError>}
			</Field>
			{announcementLocations}
			<Field>
				<FieldLabel htmlFor="tournament-registration">Modalità di iscrizione <OptionalLabel /></FieldLabel>
				<Select value={drafts.torneoEvento.modalita_iscrizione || null} onValueChange={(value) => updateDraft("torneoEvento", "modalita_iscrizione", value ?? "")}>
					<SelectTrigger id="tournament-registration" className="w-full"><SelectValue placeholder="Non specificata" /></SelectTrigger>
					<SelectContent><SelectItem value={null}>Non specificare</SelectItem>{MODALITA_ISCRIZIONE_OPTIONS.map((option) => <SelectItem key={option.valore} value={option.valore}>{option.etichetta}</SelectItem>)}</SelectContent>
				</Select>
			</Field>
			<div className="grid gap-4 sm:grid-cols-2">
				<Field>
					<FieldLabel htmlFor="tournament-year-from">Annate ammesse da <OptionalLabel /></FieldLabel>
					<Select value={drafts.torneoEvento.annate_ammesse_da || null} onValueChange={(value) => updateDraft("torneoEvento", "annate_ammesse_da", value ?? "")}>
						<SelectTrigger id="tournament-year-from" className="w-full"><SelectValue placeholder="Non specificata" /></SelectTrigger>
						<SelectContent><SelectItem value={null}>Non specificare</SelectItem>{ANNATE_OPTIONS.map((year) => <SelectItem key={year} value={year}>{year}</SelectItem>)}</SelectContent>
					</Select>
				</Field>
				<Field data-invalid={Boolean(errors.tournamentYears)}>
					<FieldLabel htmlFor="tournament-year-to">Annate ammesse a <OptionalLabel /></FieldLabel>
					<Select value={drafts.torneoEvento.annate_ammesse_a || null} onValueChange={(value) => updateDraft("torneoEvento", "annate_ammesse_a", value ?? "")}>
						<SelectTrigger id="tournament-year-to" className="w-full" aria-invalid={Boolean(errors.tournamentYears)}><SelectValue placeholder="Non specificata" /></SelectTrigger>
						<SelectContent><SelectItem value={null}>Non specificare</SelectItem>{ANNATE_OPTIONS.map((year) => <SelectItem key={year} value={year}>{year}</SelectItem>)}</SelectContent>
					</Select>
					{errors.tournamentYears && <FieldError>{errors.tournamentYears}</FieldError>}
				</Field>
				<TextField id="tournament-teams" label="Numero squadre" type="number" min={1} max={100_000} step={1} value={drafts.torneoEvento.numero_squadre} onChange={(value) => updateDraft("torneoEvento", "numero_squadre", value)} error={errors.tournamentTeams} />
				<FieldGroup className="grid grid-cols-[minmax(0,1fr)_auto] items-end gap-2">
						<MoneyField id="tournament-cost" label="Costo partecipazione" value={drafts.torneoEvento.costo_partecipazione} onChange={(value) => updateDraft("torneoEvento", "costo_partecipazione", value)} error={errors.tournamentCost} />
						<Field>
							<FieldLabel htmlFor="tournament-participation-unit" className="sr-only">Tipo partecipazione</FieldLabel>
							<Select value={drafts.torneoEvento.tipo_partecipazione} onValueChange={(value) => updateDraft("torneoEvento", "tipo_partecipazione", value ?? "squadra")}>
								<SelectTrigger id="tournament-participation-unit" className="w-36"><SelectValue /></SelectTrigger>
								<SelectContent><SelectItem value="giocatore">Per giocatore</SelectItem><SelectItem value="squadra">Per squadra</SelectItem></SelectContent>
							</Select>
						</Field>
				</FieldGroup>
			</div>
			<PremiTrofeiFields premiTrofei={drafts.torneoEvento.lista_premi_trofei} setPremiTrofei={setPrizes} error={errors.tournamentPrizes ?? null} />
			<DescriptionField id="tournament-description" label="Informazioni aggiuntive" value={drafts.torneoEvento.descrizione_aggiuntiva} onChange={(value) => updateDraft("torneoEvento", "descrizione_aggiuntiva", value)} error={errors.description} placeholder="Programma, regolamento, date e altre informazioni utili..." />
		</FieldGroup>
	);
}

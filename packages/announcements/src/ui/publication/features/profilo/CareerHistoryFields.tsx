"use client";

import type {Dispatch, ReactNode, SetStateAction} from "react";
import {PlusIcon, Trash2Icon} from "lucide-react";
import {Button} from "../../components/ui/button";
import {Field, FieldDescription, FieldGroup, FieldLabel, FieldLegend, FieldSet} from "../../components/ui/field";
import {Input} from "../../components/ui/input";
import {Select, SelectContent, SelectGroup, SelectItem, SelectTrigger, SelectValue} from "../../components/ui/select";
import TeamProfileComboboxField from "./TeamProfileComboboxField";
import {createEsperienzaAnnuncio} from "../pubblica-annuncio/components/InputFields/EsperienzeAnnuncioFields";
import type {EsperienzaAnnuncio} from "../pubblica-annuncio/components/InputFields/EsperienzeAnnuncioFields";
import OptionalLabel from "../pubblica-annuncio/components/InputFields/OptionalLabel";
import {ProfileTextField} from "./profile-form-fields";

const CURRENT_YEAR = new Date().getFullYear();

const CAREER_YEAR_OPTIONS = Array.from(
	{length: CURRENT_YEAR - 1900 + 1},
	(_, index) => String(CURRENT_YEAR - index),
);

interface CareerHistoryFieldsProps {
	current?: ReactNode;
	idPrefix: string;
	esperienze: EsperienzaAnnuncio[];
	setEsperienze: Dispatch<SetStateAction<EsperienzaAnnuncio[]>>;
	staff?: boolean;
	referee?: boolean;
}

export function CareerHistoryFields({idPrefix, esperienze, setEsperienze, staff = false, referee = false, current}: CareerHistoryFieldsProps) {
	const addEsperienza = () => {
		setEsperienze((previous) => [...previous, createEsperienzaAnnuncio()]);
	};

	const updateEsperienza = (
		id: string,
		values: Partial<Omit<EsperienzaAnnuncio, "id">>,
	) => {
		setEsperienze((previous) => previous.map((esperienza) => (
			esperienza.id === id ? {...esperienza, ...values} : esperienza
		)));
	};

	const removeEsperienza = (id: string) => {
		setEsperienze((previous) => previous.filter((esperienza) => esperienza.id !== id));
	};

	return (
		<FieldSet>
			<div className="flex items-center justify-between gap-3">
				<div className="flex flex-col items-start">
					<FieldLegend variant="label"
					             className="field-legend-title mb-0">{staff ? "Lista esperienze" : "Storico carriera"}
						<OptionalLabel /></FieldLegend>
					<FieldDescription>{referee ? "Inserisci le categorie arbitrate e gli enti." : staff ? "Inserisci le società e i ruoli svolti." : "Inserisci le stagioni, le squadre e le categorie più rilevanti."}</FieldDescription>
				</div>
				<Button type="button" variant="outline" size="sm" onClick={addEsperienza}>
					<PlusIcon data-icon="inline-start"/>
					Aggiungi
				</Button>
			</div>

			<FieldGroup className="gap-4">
				{current}
				{esperienze.length === 0 ? (
					<div className="rounded-lg border border-dashed bg-background p-4 text-sm text-muted-foreground">
						{staff ? "Nessuna esperienza inserita." : "Nessun storico carriera inserito."}
					</div>
				) : (esperienze.map((esperienza, index) => {
					const endYearOptions = esperienza.periodoDa
						? CAREER_YEAR_OPTIONS.filter((year) => Number(year) >= Number(esperienza.periodoDa))
						: CAREER_YEAR_OPTIONS;

					return (
						<Field key={esperienza.id} className="rounded-lg border bg-background p-4">
							<div className="flex items-center justify-between gap-3">
								<p className="text-base font-medium">Esperienza #{index + 1}</p>
								<Button
									type="button"
									variant="ghost"
									size="icon-sm"
									onClick={() => removeEsperienza(esperienza.id)}
									aria-label={`Rimuovi esperienza ${index + 1}`}
								>
									<Trash2Icon/>
								</Button>
							</div>

							<FieldGroup className="grid gap-4 sm:grid-cols-2">
								<Field>
									<FieldLabel htmlFor={`${idPrefix}-dal-${esperienza.id}`}>Stagione:
										dal <OptionalLabel/></FieldLabel>
									<Select
										value={esperienza.periodoDa || null}
										onValueChange={(value) => {
											const periodoDa = value ?? "";
											const periodoA = !periodoDa
												? (staff ? "" : esperienza.periodoA)
												: esperienza.periodoA && esperienza.periodoA !== "oggi" && Number(esperienza.periodoA) < Number(periodoDa)
													? ""
													: esperienza.periodoA;
											updateEsperienza(esperienza.id, {periodoDa, periodoA});
										}}
									>
										<SelectTrigger id={`${idPrefix}-dal-${esperienza.id}`} className="w-full">
											<SelectValue placeholder="Dal"/>
										</SelectTrigger>
										<SelectContent>
											<SelectGroup>
												<SelectItem value={null}>Non specificare</SelectItem>
												{CAREER_YEAR_OPTIONS.map((year) => (
													<SelectItem key={year} value={year}>{year}</SelectItem>
												))}
											</SelectGroup>
										</SelectContent>
									</Select>
								</Field>

								<Field data-disabled={staff && !esperienza.periodoDa}>
									<FieldLabel htmlFor={`${idPrefix}-al-${esperienza.id}`}>Stagione:
										al <OptionalLabel/></FieldLabel>
									<Select
										value={esperienza.periodoA || null}
										onValueChange={(value) => updateEsperienza(esperienza.id, {periodoA: value ?? ""})}
										disabled={staff && !esperienza.periodoDa}
									>
										<SelectTrigger id={`${idPrefix}-al-${esperienza.id}`} className="w-full"
										               disabled={staff && !esperienza.periodoDa}>
											<SelectValue placeholder="Al"/>
										</SelectTrigger>
										<SelectContent>
											<SelectGroup>
												<SelectItem value={null}>Non specificare</SelectItem>
												<SelectItem value="oggi">Ad oggi</SelectItem>
												{endYearOptions.map((year) => (
													<SelectItem key={year} value={year}>{year}</SelectItem>
												))}
											</SelectGroup>
										</SelectContent>
									</Select>
								</Field>

								<Field>
									<FieldLabel
										htmlFor={`${idPrefix}-squadra-${esperienza.id}`}>{referee ? "Categorie arbitrate" : staff ? "Società / ente" : "Squadra"}
										<OptionalLabel/></FieldLabel>
									{referee ? <Input
										id={`${idPrefix}-squadra-${esperienza.id}`}
										value={esperienza.titolo}
										maxLength={120}
										onChange={(event) => updateEsperienza(esperienza.id, {titolo: event.target.value, squadraProfiloId: null, squadraIstanzaId: null})}
										placeholder="Es. Prima Categoria, Juniores..."
									/> : (<TeamProfileComboboxField
										id={`${idPrefix}-squadra-${esperienza.id}`}
										value={esperienza.titolo}
										profileId={esperienza.squadraProfiloId}
										onValueChange={(value, profileId, item) => updateEsperienza(esperienza.id, {
											titolo: value,
											squadraProfiloId: profileId,
											squadraIstanzaId: item?.subprofileId ?? null,
										})}
									/>)}
								</Field>
								<ProfileTextField
									id={`${idPrefix}-categoria-${esperienza.id}`}
									label={referee ? "Ente" : staff ? "Ruolo/i svolti" : "Categoria"}
									value={esperienza.ente}
									onChange={(value) => updateEsperienza(esperienza.id, {ente: value})}
									placeholder={referee ? "Es. FIGC, CSI, UISP..." : staff ? "Dirigenza, medico sportivo, media manager..." : "Es: Under 19"}
									maxLength={120}
								/>
							</FieldGroup>
						</Field>
					);
				}))}
			</FieldGroup>
		</FieldSet>
	);
}

"use client";

import {Checkbox} from "../../components/ui/checkbox";
import {Field, FieldDescription, FieldError, FieldGroup, FieldLabel, FieldLegend, FieldSet} from "../../components/ui/field";
import {Input} from "../../components/ui/input";
import OptionalLabel from "../pubblica-annuncio/components/InputFields/OptionalLabel";
import type {Json} from "@bacheca/database";
import {normalizeOptionalTime} from "@bacheca/announcements/features/pubblica-annuncio/publish-field-validation";
import {WEEKDAY_OPTIONS, toOpeningHours} from "./profile-form-values";
import type {Weekday, OpeningHoursDraft} from "./profile-form-values";

interface OpeningHoursFieldProps {
	idPrefix: string;
	value: Json | null;
	onChange: (value: Json) => void;
	error?: string;
}

export function OpeningHoursField({idPrefix, value, onChange, error}: OpeningHoursFieldProps) {
	const openingHours = toOpeningHours(value);

	const updateDay = (giorno: Weekday, values: Partial<Omit<OpeningHoursDraft, "giorno">>) => {
		onChange(openingHours.map((entry) => (
			entry.giorno === giorno ? {...entry, ...values} : entry
		)) as unknown as Json);
	};
	const completeTime = (giorno: Weekday, field: "dalle" | "alle", raw: string) => {
		const normalized = normalizeOptionalTime(raw);
		if (normalized !== undefined) updateDay(giorno, {[field]: normalized ?? ""});
	};

	return (
		<FieldSet data-invalid={Boolean(error)}>
			<FieldLegend variant="label">Orari <OptionalLabel/></FieldLegend>
			<FieldDescription>Seleziona i giorni di apertura e indica l’orario di disponibilità.</FieldDescription>
			<FieldGroup className="gap-3">
				{openingHours.map((entry) => {
					const day = WEEKDAY_OPTIONS.find((option) => option.value === entry.giorno);
					if (!day) return null;

					return (
						<Field
							key={entry.giorno}
							className="cursor-pointer rounded-lg border bg-background p-3 transition-colors data-[active=true]:border-primary data-[active=true]:bg-primary/5"
							data-active={entry.attivo}
							onClick={(event) => {
								const target = event.target as HTMLElement;
								if (target.closest("input, button, [role='checkbox'], label")) return;
								updateDay(entry.giorno, {attivo: !entry.attivo});
							}}
						>
							<FieldGroup
								className="grid items-end gap-3 sm:grid-cols-[minmax(9rem,1fr)_minmax(0,1fr)_minmax(0,1fr)]">
								<Field orientation="horizontal" className="min-h-8">
									<Checkbox
										id={`${idPrefix}-${entry.giorno}-attivo`}
										checked={entry.attivo}
										onCheckedChange={(checked) => updateDay(entry.giorno, {attivo: Boolean(checked)})}
										className="size-5 border-2"
									/>
									<FieldLabel htmlFor={`${idPrefix}-${entry.giorno}-attivo`} className="font-normal">
										{day.label}
									</FieldLabel>
								</Field>
								<Field data-disabled={!entry.attivo}>
									<FieldLabel
										htmlFor={`${idPrefix}-${entry.giorno}-dalle`}>Dalle <OptionalLabel/></FieldLabel>
									<Input
										id={`${idPrefix}-${entry.giorno}-dalle`}
										type="text"
										inputMode="numeric"
										placeholder="HH:mm"
										className="bg-white"
										value={entry.dalle}
										onChange={(event) => {if (/^\d{0,2}(?::\d{0,2})?$/.test(event.target.value)) updateDay(entry.giorno, {dalle: event.target.value});}}
										aria-invalid={entry.attivo && normalizeOptionalTime(entry.dalle) === undefined}
										onBlur={(event) => completeTime(entry.giorno, "dalle", event.target.value)}
										disabled={!entry.attivo}
									/>
								{entry.attivo && normalizeOptionalTime(entry.dalle) === undefined && <FieldError>Inserisci un orario valido (HH:mm).</FieldError>}
								</Field>
								<Field data-disabled={!entry.attivo}>
									<FieldLabel
										htmlFor={`${idPrefix}-${entry.giorno}-alle`}>Alle <OptionalLabel/></FieldLabel>
									<Input
										id={`${idPrefix}-${entry.giorno}-alle`}
										type="text"
										inputMode="numeric"
										placeholder="HH:mm"
										className="bg-white"
										value={entry.alle}
										onChange={(event) => {if (/^\d{0,2}(?::\d{0,2})?$/.test(event.target.value)) updateDay(entry.giorno, {alle: event.target.value});}}
										aria-invalid={entry.attivo && normalizeOptionalTime(entry.alle) === undefined}
										onBlur={(event) => completeTime(entry.giorno, "alle", event.target.value)}
										disabled={!entry.attivo}
									/>
								{entry.attivo && normalizeOptionalTime(entry.alle) === undefined && <FieldError>Inserisci un orario valido (HH:mm).</FieldError>}
								</Field>
							</FieldGroup>
						</Field>
					);
				})}
			</FieldGroup>
			{error && <FieldError>{error}</FieldError>}
		</FieldSet>
	);
}

import type {Dispatch, SetStateAction} from "react";
import type {EsperienzaAnnuncio} from "../pubblica-annuncio/components/InputFields/EsperienzeAnnuncioFields";
import type {DisponibilitaProfilo} from "@bacheca/announcements/features/pubblica-annuncio/types/pubblicaAnnuncio";
import type {Json} from "@bacheca/database";
import {normalizePlayerRoleSelection} from "@bacheca/announcements/features/profilo/player-roles";

export const WEEKDAY_OPTIONS = [
	{value: "lunedi", label: "Lunedì"},
	{value: "martedi", label: "Martedì"},
	{value: "mercoledi", label: "Mercoledì"},
	{value: "giovedi", label: "Giovedì"},
	{value: "venerdi", label: "Venerdì"},
	{value: "sabato", label: "Sabato"},
	{value: "domenica", label: "Domenica"},
] as const;

export type Weekday = typeof WEEKDAY_OPTIONS[number]["value"];

export interface OpeningHoursDraft {
	giorno: Weekday;
	attivo: boolean;
	dalle: string;
	alle: string;
}

export function stateSetter(current: string, onChange: (value: string) => void): Dispatch<SetStateAction<string>> {
	return (nextValue) => onChange(typeof nextValue === "function" ? nextValue(current) : nextValue);
}

export function toAvailability(value: string | null): DisponibilitaProfilo {
	return ["non-specificare", "disponibile-subito", "svincolato", "sotto-contratto"].includes(value ?? "")
		? value as DisponibilitaProfilo
		: "non-specificare";
}

export function toExperiences(value: Json | null): EsperienzaAnnuncio[] {
	if (!Array.isArray(value)) return [];
	return value.flatMap((item): EsperienzaAnnuncio[] => {
		if (!item || Array.isArray(item) || typeof item !== "object") return [];
		const experience = item as Record<string, Json | undefined>;
		return [{
			...(experience as unknown as Omit<EsperienzaAnnuncio, "squadraProfiloId">),
			squadraProfiloId: typeof experience.squadraProfiloId === "string" ? experience.squadraProfiloId : null,
		}];
	});
}

export function experienceSetter(
	current: Json | null,
	onChange: (value: EsperienzaAnnuncio[]) => void,
): Dispatch<SetStateAction<EsperienzaAnnuncio[]>> {
	const experiences = toExperiences(current);
	return (nextValue) => {
		const resolvedValue = typeof nextValue === "function" ? nextValue(experiences) : nextValue;
		onChange(resolvedValue);
	};
}

export function toOpeningHours(value: Json | null): OpeningHoursDraft[] {
	return WEEKDAY_OPTIONS.map(({value: giorno}) => {
		const storedValue = Array.isArray(value)
			? value.find((item) => (
				item !== null
				&& !Array.isArray(item)
				&& typeof item === "object"
				&& item.giorno === giorno
			))
			: undefined;

		if (!storedValue || Array.isArray(storedValue) || typeof storedValue !== "object") {
			return {giorno, attivo: false, dalle: "", alle: ""};
		}

		return {
			giorno,
			attivo: storedValue.attivo === true,
			dalle: typeof storedValue.dalle === "string" ? storedValue.dalle : "",
			alle: typeof storedValue.alle === "string" ? storedValue.alle : "",
		};
	});
}

type SportsRoles = { principali: string[]; specifici: string[] };

export function toSportsRoles(value: Json | null): SportsRoles {
	if (!value || Array.isArray(value) || typeof value !== "object") {
		return {principali: [], specifici: []};
	}

	const principali = Array.isArray(value.principali)
		? value.principali.filter((role): role is string => typeof role === "string")
		: [];
	const specifici = Array.isArray(value.specifici)
		? value.specifici.filter((role): role is string => typeof role === "string")
		: [];
	const normalized = normalizePlayerRoleSelection(principali, specifici);
	return {principali: normalized.primary, specifici: normalized.specific};
}

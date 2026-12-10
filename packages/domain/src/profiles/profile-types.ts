export const PROFILE_TYPES = [
	"giocatore",
	"squadra",
	"staff-sportivo",
	"arbitro",
	"torneo-evento",
	"campi-impianti-sportivi",
	"servizi-consulenze",
	"creators",
] as const;

export type ProfileType = typeof PROFILE_TYPES[number];

export function isProfileType(value: string): value is ProfileType {
	return (PROFILE_TYPES as readonly string[]).includes(value);
}

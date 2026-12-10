const DATE_FORMATTER = new Intl.DateTimeFormat("it-IT", {
	day: "2-digit",
	month: "long",
	year: "numeric",
	timeZone: "Europe/Rome",
});

export function formatDate(value: string | null) {
	if (!value) return "Non disponibile";
	const date = new Date(value);
	return Number.isNaN(date.getTime()) ? "Non disponibile" : DATE_FORMATTER.format(date);
}

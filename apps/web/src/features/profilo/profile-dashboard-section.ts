import type {ProfileDashboardSection} from "./types";

export function isDashboardSection(value: string | null | undefined): value is ProfileDashboardSection {
	return value === "profilo" || value === "annunci" || value === "salvati"
		|| value === "relazioni" || value === "manifestazioni-interesse" || value === "impostazioni";
}

export function resolveDashboardSection(
	section: string | null | undefined,
	passwordUpdated: boolean,
): ProfileDashboardSection {
	if (passwordUpdated || section === "info") return "impostazioni";
	return isDashboardSection(section) ? section : "profilo";
}

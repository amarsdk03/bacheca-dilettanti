import {ANNOUNCEMENT_OPTIONS} from "@bacheca/announcements/features/annunci/announcement-model";

const suspendedProfiles = new Set(["campi-impianti-sportivi", "servizi-consulenze", "creators"]);

export function isSuspendedProfile(type: unknown): boolean {
	return typeof type === "string" && suspendedProfiles.has(type);
}

export const availableAnnouncementTypes = ANNOUNCEMENT_OPTIONS
	.filter(option => !isSuspendedProfile(option.profileType))
	.map(option => option.value);

export const suspensionMessage = "Categoria sospesa · sola lettura";

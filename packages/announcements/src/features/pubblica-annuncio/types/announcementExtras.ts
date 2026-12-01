export const MAX_LINK_ANNUNCIO_LENGTH = 2048;
export const MAX_ANNOUNCEMENT_IMAGE_BYTES = 5 * 1024 * 1024;
export const ANNOUNCEMENT_IMAGE_MIME_TYPES = ["image/png", "image/jpeg", "image/webp"] as const;

export function detectAnnouncementImageMime(bytes: Uint8Array): typeof ANNOUNCEMENT_IMAGE_MIME_TYPES[number] | null {
	if (bytes.length >= 8 && bytes[0] === 0x89 && bytes[1] === 0x50 && bytes[2] === 0x4e && bytes[3] === 0x47 && bytes[4] === 0x0d && bytes[5] === 0x0a && bytes[6] === 0x1a && bytes[7] === 0x0a) return "image/png";
	if (bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) return "image/jpeg";
	if (bytes.length >= 12 && String.fromCharCode(...bytes.slice(0, 4)) === "RIFF" && String.fromCharCode(...bytes.slice(8, 12)) === "WEBP") return "image/webp";
	return null;
}

export function isLinkAnnuncioValid(link: string) {
	const value = link.trim();
	if (value === "") return true;
	if (value.length > MAX_LINK_ANNUNCIO_LENGTH) return false;

	try {
		const url = new URL(value);
		return url.protocol === "http:" || url.protocol === "https:";
	} catch {
		return false;
	}
}

export function getAnnouncementImageError(file: Pick<File, "size" | "type"> | null) {
	if (!file) return null;
	if (!(ANNOUNCEMENT_IMAGE_MIME_TYPES as readonly string[]).includes(file.type)) {
		return "Seleziona un’immagine PNG, JPEG o WebP.";
	}
	if (file.size > MAX_ANNOUNCEMENT_IMAGE_BYTES) {
		return "L’immagine non può superare 5 MB.";
	}
	return null;
}

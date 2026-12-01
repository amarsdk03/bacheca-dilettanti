// Match IDs and ISO dates first so numeric segments survive in links and metadata.
const identifier = /\b[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}\b|\b\d{4}-\d{2}-\d{2}(?=\b|T)/i;
const contacts = [
	/(?:https?:\/\/)?(?:wa\.me\/|(?:api|web|www)\.whatsapp\.com\/send\b)[^\s<>]*/,
	/(?:whatsapp|sms|tel):[+\d(). -]*\d|whatsapp:\/\/send\?[^\s<>]+/,
	/(?:mailto:)?[\p{L}\p{N}_.%+-]+@[\p{L}\p{N}_.-]+\.[\p{L}]{2,}/u,
	/(?<![\w-])(?:\+\d{1,3}[ ().-]*)?(?:0|3)\d{1,3}(?:[ ().-]*\d){5,16}(?![\w-])/,
	/(?<![\w-])\d{8,20}(?![\w-])|(?<!\w)\(?\d{3}\)?[ .-]\d{3}[ .-]\d{4}(?!\w)/,
	/\+\d(?:[ ().-]*\d){5,19}(?!\w)/,
];
const contactTokens = new RegExp(["(" + identifier.source + ")", ...contacts.map(pattern => pattern.source)].join("|"), "giu");

function redactContacts(text: string): string {
	return text.replace(contactTokens, (_match, preserved: string | undefined) => preserved ?? "[recapito privato]");
}

export function publicContactUrl(url: string): string {
	try {
		let decoded = url;
		for (let level = 0; level < 3; level++) {
			if (redactContacts(decoded) !== decoded) return "";
			if (!/%[0-9a-f]{2}/i.test(decoded)) return url;
			decoded = decodeURIComponent(decoded);
		}
		return "";
	} catch {
		return "";
	}
}

export function publicContactText(text: string): string {
	const safeLinks = text.replace(/https?:\/\/[^\s<>]+/gi, url => publicContactUrl(url) || "[recapito privato]");
	return redactContacts(safeLinks);
}

// Only apply to plain public DTOs, after the private fields have been omitted.
export function publicContactProjection<T>(value: T): T {
	if (typeof value === "string") {
		if (/^(?:https?:\/\/|mailto:|tel:|sms:|whatsapp:|\/)[^\s]+$/i.test(value)) return publicContactUrl(value) as T;
		return publicContactText(value) as T;
	}
	if (Array.isArray(value)) return value.map(publicContactProjection) as T;
	if (value && typeof value === "object") {
		return Object.fromEntries(Object.entries(value).map(([key, item]) => [key, publicContactProjection(item)])) as T;
	}
	return value;
}

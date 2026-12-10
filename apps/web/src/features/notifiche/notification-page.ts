import {isProfileType} from "@bacheca/domain/profiles";
import {
	isNotificationCount, isNotificationCursor, isNotificationId, isNotificationTimestamp, isNotificationType,
	type NotificationItem, type NotificationPage, type NotificationReference, type NotificationType,
} from "./notification-model";

const DETAIL_PATH = /^\/dettagli-(profilo|annuncio)\?id=([0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12})(?:&type=([a-z-]+))?$/i;
const OWN_ANNOUNCEMENTS = "/il-tuo-profilo?sezione=annunci";

function malformed(): never {throw new Error("INVALID_NOTIFICATION_PAGE");}
function record(value: unknown): Record<string, unknown> {
	if (!value || typeof value !== "object" || Array.isArray(value)) return malformed();
	return value as Record<string, unknown>;
}
function nullableText(value: unknown): string | null {
	return value === null || typeof value === "string" ? value : malformed();
}
function reference(value: unknown, kind: NotificationItem["targetKind"], ownerTarget = false): NotificationReference | null {
	if (value === null) return null;
	const {label, href} = record(value);
	if (typeof label !== "string" || (href !== null && typeof href !== "string")) return malformed();
	if (href === null || (ownerTarget && kind === "annuncio" && href === OWN_ANNOUNCEMENTS)) return {label, href};
	const match = DETAIL_PATH.exec(href);
	if (!match || match[1] !== kind || (kind === "profilo" ? !match[3] || !isProfileType(match[3]) : match[3] !== undefined)) return malformed();
	return {label, href};
}

function parseItem(value: unknown, filter: NotificationType | null): NotificationItem {
	const {id, type, createdAt, readAt, actor, target, targetKind, state, info, email, phone} = record(value);
	if (!isNotificationId(id) || !isNotificationType(type) || (filter !== null && type !== filter)
		|| !isNotificationTimestamp(createdAt) || (readAt !== null && !isNotificationTimestamp(readAt))
		|| (targetKind !== null && targetKind !== "profilo" && targetKind !== "annuncio")) return malformed();
	return {
		id, type, createdAt, readAt, targetKind,
		actor: reference(actor, "profilo"),
		target: reference(target, targetKind, type === "stato_annuncio"),
		state: nullableText(state), info: nullableText(info),
		email: type === "interesse" ? nullableText(email) : null,
		phone: type === "interesse" ? nullableText(phone) : null,
	};
}

export function parseNotificationPage(value: unknown, limit: 0 | 3 | 20, filter: NotificationType | null): NotificationPage {
	const {items, nextCursor, unreadCount} = record(value);
	if (!Array.isArray(items) || items.length > limit || !isNotificationCount(unreadCount)) return malformed();
	const parsed = items.map(item => parseItem(item, filter));
	if (new Set(parsed.map(({id}) => id)).size !== parsed.length) return malformed();
	if (nextCursor === null) return {items: parsed, nextCursor, unreadCount};
	const last = parsed.at(-1);
	if (!last || !isNotificationCursor(nextCursor) || parsed.length !== limit || nextCursor.id !== last.id || nextCursor.date !== last.createdAt) return malformed();
	return {items: parsed, nextCursor: {date: nextCursor.date, id: nextCursor.id}, unreadCount};
}

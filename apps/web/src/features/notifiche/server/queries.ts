import "server-only";

import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import {createAdminClient} from "@/lib/supabase/admin";
import {logFailure} from "@/server/diagnostics";
import {isNotificationCursor, isNotificationType, type NotificationCursor, type NotificationPage, type NotificationType} from "../notification-model";
import {readNotificationPage} from "./service";

export async function getNotifications(limit: 0 | 3 | 20 = 20, cursor: NotificationCursor | null = null, type: NotificationType | null = null): Promise<NotificationPage> {
	const account = await getAuthenticatedViewer();
	if (!account?.utenteId || !account.registeredAt) throw new Error("NOTIFICATION_AUTH_REQUIRED");
	if (limit !== 0 && limit !== 3 && limit !== 20) throw new Error("INVALID_NOTIFICATION_LIMIT");
	if (cursor !== null && !isNotificationCursor(cursor)) throw new Error("INVALID_NOTIFICATION_CURSOR");
	if (type !== null && !isNotificationType(type)) throw new Error("INVALID_NOTIFICATION_TYPE");
	try {
		return await readNotificationPage(createAdminClient(), account.utenteId, limit, cursor, type);
	} catch {
		logFailure("notifications.read", "NOTIFICATIONS_UNAVAILABLE");
		throw new Error("NOTIFICATIONS_UNAVAILABLE");
	}
}

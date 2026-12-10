import "server-only";

import type {Database} from "@/server/supabase";
import {
	isNotificationCount,
	type NotificationCursor, type NotificationType,
} from "../notification-model";
import {parseNotificationPage} from "../notification-page";

type Args<Name extends keyof Database["public"]["Functions"]> = Database["public"]["Functions"][Name]["Args"];
type NotificationRpc<Name extends "get_notifications_v2" | "mark_notifications_read_v1"> = {
	rpc(name: Name, args: Args<Name>): PromiseLike<{data: unknown; error: unknown}>;
};

export async function readNotificationPage(client: NotificationRpc<"get_notifications_v2">, userId: string,
	limit: 0 | 3 | 20, cursor: NotificationCursor | null, type: NotificationType | null) {
	const {data, error} = await client.rpc("get_notifications_v2", {
		p_user: userId, p_limit: limit, p_cursor_date: cursor?.date ?? null, p_cursor_id: cursor?.id ?? null, p_type: type,
	});
	if (error) throw new Error("NOTIFICATIONS_UNAVAILABLE");
	return parseNotificationPage(data, limit, type);
}

export async function recordNotificationsRead(client: NotificationRpc<"mark_notifications_read_v1">, userId: string, ids: string[]) {
	const {data, error} = await client.rpc("mark_notifications_read_v1", {p_user: userId, p_ids: ids});
	if (error || !isNotificationCount(data)) throw new Error("MARK_READ_FAILED");
	return data;
}

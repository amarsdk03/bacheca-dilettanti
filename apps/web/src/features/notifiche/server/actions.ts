"use server";
import "server-only";
import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import {createAdminClient} from "@/lib/supabase/admin";
import {logFailure} from "@/server/diagnostics";
import {isNotificationId} from "../notification-model";
import {recordNotificationsRead} from "./service";

export async function markNotificationsRead(ids: string[]): Promise<{unreadCount: number} | {error: string}> {
	if (!Array.isArray(ids) || ids.length > 20 || ids.some(id => !isNotificationId(id))) {
		return {error: "Le notifiche indicate non sono valide."};
	}
	try {
		const account = await getAuthenticatedViewer();
		if (!account?.utenteId || !account.registeredAt) return {error: "Accedi per leggere le notifiche."};
		return {unreadCount: await recordNotificationsRead(createAdminClient(), account.utenteId, ids)};
	} catch {
		logFailure("notifications.mark-read", "MARK_READ_FAILED");
		return {error: "Non è stato possibile aggiornare la lettura. Riprova."};
	}
}

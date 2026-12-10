import {NextRequest, NextResponse} from "next/server";
import type {operations} from "../../../../../../contracts/http/generated/web";
import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import {isNotificationCursor, isNotificationType} from "@/features/notifiche/notification-model";
import {getNotifications} from "@/features/notifiche/server/queries";

export async function GET(request: NextRequest) {
	const headers = {"Cache-Control": "private, no-store"};
	const account = await getAuthenticatedViewer();
	if (!account?.utenteId || !account.registeredAt) return NextResponse.json({error: "Accedi per leggere le notifiche."}, {status: 401, headers});
	const limit = Number(request.nextUrl.searchParams.get("limit") ?? "20");
	const date = request.nextUrl.searchParams.get("date");
	const id = request.nextUrl.searchParams.get("id");
	const type = request.nextUrl.searchParams.get("type");
	const cursor = date === null && id === null ? null : {date, id};
	if ((limit !== 0 && limit !== 3 && limit !== 20) || (cursor !== null && !isNotificationCursor(cursor)) || (type !== null && !isNotificationType(type))) {
		return NextResponse.json({error: "Richiesta non valida."}, {status: 400, headers});
	}
	try {
		const page = await getNotifications(limit, cursor, isNotificationType(type) ? type : null);
		return NextResponse.json(page satisfies operations["webNotifications"]["responses"][200]["content"]["application/json"], {headers});
	} catch {
		return NextResponse.json({error: "Non è stato possibile caricare le notifiche. Riprova."}, {status: 503, headers});
	}
}

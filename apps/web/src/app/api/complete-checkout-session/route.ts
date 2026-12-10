import {revalidatePath} from "next/cache";
import {NextResponse} from "next/server";
import type {operations} from "../../../../../../contracts/http/generated/web";

import {
	getOwnedPriorityCheckoutContext,
	getStripeClient,
	isValidAnnouncementId,
	isValidCheckoutSessionId,
	StripeCheckoutConfigurationError,
	StripeCheckoutPersistenceError,
	syncPriorityCheckoutSession,
} from "@/features/pubblica-annuncio/server/stripe-checkout";

export const runtime = "nodejs";

type Completion = operations["webCompleteCheckout"]["responses"];

function response<Status extends keyof Completion>(body: Completion[Status]["content"]["application/json"], status: Status) {
	return NextResponse.json(body, {
		status,
		headers: {"Cache-Control": "no-store"},
	});
}

export async function POST(request: Request) {
	let announcementId: string | null = null;
	let sessionId: string | null = null;
	try {
		const body = await request.json() as {announcementId?: unknown; sessionId?: unknown};
		announcementId = isValidAnnouncementId(body.announcementId) ? body.announcementId : null;
		sessionId = isValidCheckoutSessionId(body.sessionId) ? body.sessionId : null;
	} catch {
		// The validation response below covers malformed JSON as well.
	}
	if (!announcementId || !sessionId) return response({error: "Ritorno Stripe non valido."}, 400);

	try {
		const context = await getOwnedPriorityCheckoutContext(announcementId);
		if (!context) return response({error: "Bozza prioritaria non trovata."}, 404);
		if (context.checkoutSessionId !== sessionId) {
			return response({error: "La sessione Stripe non corrisponde all’annuncio."}, 409);
		}
		if (context.paidAt && !context.refundedAt) {
			return response({completed: true, announcement_id: context.announcementId}, 200);
		}

		const session = await getStripeClient().checkout.sessions.retrieve(sessionId);
		const result = await syncPriorityCheckoutSession(session, {expected: context});
		if (result.paid && result.announcementAvailable) {
			revalidatePath("/il-tuo-profilo");
			revalidatePath(`/pubblica-annuncio/conferma?id=${context.announcementId}`);
		}
		return response({
			completed: result.paid && result.announcementAvailable,
			payment_failed: result.paymentFailed,
			announcement_id: result.announcementId,
		}, 200);
	} catch (error) {
		if (error instanceof StripeCheckoutPersistenceError) {
			return response({error: "La ricevuta Stripe non può essere aggiornata. Applica le migrazioni Supabase pendenti."}, 503);
		}
		if (error instanceof StripeCheckoutConfigurationError) {
			return response({error: "Il pagamento è temporaneamente non disponibile. Riprova più tardi o contatta l’assistenza."}, 503);
		}
		console.error("[priority-checkout] Checkout completion failed", {
			cause: error instanceof Error ? error.name : "unknown",
		});
		return response({error: "Non è stato possibile verificare il pagamento."}, 500);
	}
}

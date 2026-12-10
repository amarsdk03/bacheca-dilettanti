import "server-only";

import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import {isInteractionId, type InteractionState, type InteractionTarget} from "@/features/interazioni/interaction-model";
import {createClient} from "@/lib/supabase/server";
import {logFailure} from "@/server/diagnostics";
import {readInteractionState} from "./reads";

export {getDashboardInteractions} from "./reads";

export async function getInteractionState(target: InteractionTarget): Promise<InteractionState> {
	try {
		const account = await getAuthenticatedViewer();
		if (!account) return {status: "guest"};
		if (!account.utenteId || !account.registeredAt) return {status: "registration-required"};
		if (!target || !isInteractionId(target.id) || (target.kind !== "annuncio" && target.kind !== "profilo")) return {status: "error"};
		return await readInteractionState(await createClient(), account.utenteId, target);
	} catch {
		logFailure("interactions.state", "INTERACTION_STATE_UNAVAILABLE");
		return {status: "error"};
	}
}

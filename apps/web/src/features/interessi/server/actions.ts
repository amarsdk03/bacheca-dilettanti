"use server";

import {logFailure, withDiagnostics} from "@/server/diagnostics";
import {isSuspendedProfile, suspensionMessage} from "@/features/category-availability";
import "server-only";
import {submitInterest as submitVerifiedInterest} from "@bacheca/backend/interest-writes";
import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import {
	type InterestResult,
	interestRpcResult,
	type InterestTarget,
	isInterestTarget,
	validateInterestForm
} from "@/features/interessi/interest-model";
import {createAdminClient} from "@/lib/supabase/admin";

export async function submitInterest(target: InterestTarget, form: FormData): Promise<InterestResult> {
	return withDiagnostics(() => submitInterestFromSession(target, form));
}

async function submitInterestFromSession(target: InterestTarget, form: FormData): Promise<InterestResult> {
	try {
		const account = await getAuthenticatedViewer();
		if (!account) return {status: "guest"};
		if (!account.utenteId || !account.registeredAt) return {status: "registration-required"};
		if (!isInterestTarget(target)) return {status: "error", message: "Il contenuto indicato non è valido."};
		const values = validateInterestForm(form);
		if (isSuspendedProfile(values.profileType) || (target.kind === "profilo" && isSuspendedProfile(target.profileType))) return {status: "error", message: suspensionMessage};
		if (Object.keys(values.fieldErrors).length) return {status: "error", message: "Controlla i campi indicati.", fieldErrors: values.fieldErrors};
		const client = createAdminClient();
		const data = await submitVerifiedInterest(args => client.rpc("submit_manifestazione_interesse_v2", args),
			account.utenteId, target, values);
		return interestRpcResult(data);
	} catch {
		logFailure("interests", "SUBMISSION_UNAVAILABLE");
		return interestRpcResult(null);
	}
}

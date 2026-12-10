import "server-only";
import {AUTH_EMAIL_FLOW, createAuthEmailFlowMetadata} from "@/features/auth/email-flow";
import {createAdminClient} from "@/lib/supabase/admin";
import {createClient} from "@/lib/supabase/server";
import type {Json} from "@/server/supabase";
import type {NormalizedRegistrationPayload} from "./registration";

export function createRegistrationIntents() {
	const admin = createAdminClient();
	return {
		prepare: (email: string, payload: NormalizedRegistrationPayload) => admin.rpc("prepare_registration_v2", {
			p_email: email,
			p_payload: payload as unknown as Json,
		}),
		cancel: (token: string) => admin.rpc("cancel_registration", {p_token: token}),
	};
}

export async function createRegistrationSession() {
	const session = await createClient();
	return {
		setPassword: (password: string) => session.auth.updateUser({
			password, data: createAuthEmailFlowMetadata(AUTH_EMAIL_FLOW.ACCOUNT_SIGNUP),
		}),
		complete: (token: string) => session.rpc("complete_registration_v1", {p_token: token}),
	};
}

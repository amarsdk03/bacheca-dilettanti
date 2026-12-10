import {logFailure} from "@/server/diagnostics";
import "server-only";

import {AUTH_EMAIL_FLOW_METADATA_KEY, type AuthEmailFlow,} from "@/features/auth/email-flow";
import {createAdminClient} from "@/lib/supabase/admin";

export type RegistrationEmailIdentity =
	| {status: "new_email"}
	| {status: "recovery_required"; authUserId: string}
	| {status: "signup_pending"; authUserId: string}
	| {status: "registered"; authUserId: string};

export async function getRegistrationEmailIdentity(
	normalizedEmail: string,
): Promise<RegistrationEmailIdentity> {
	const admin = createAdminClient();
	const {data, error} = await admin.rpc("get_registration_email_identity_v1", {
		p_email: normalizedEmail,
	});

	if (error) {
		logFailure("registration-recovery", "EMAIL_IDENTITY_LOOKUP_FAILED");
		throw new Error("REGISTRATION_EMAIL_LOOKUP_FAILED");
	}

	if (!Array.isArray(data) || data.length !== 1) {
		logFailure("registration-recovery", "EMAIL_IDENTITY_LOOKUP_RETURNED_AN_INVALID_ROW_COUNT");
		throw new Error("REGISTRATION_EMAIL_LOOKUP_INVALID_RESPONSE");
	}

	const [identity] = data;
	if (identity.identity_status === "new_email" && !identity.auth_user_uuid) {
		return {status: "new_email"};
	}

	if (
		(identity.identity_status === "recovery_required"
			|| identity.identity_status === "signup_pending"
			|| identity.identity_status === "registered")
		&& identity.auth_user_uuid
	) {
		return {status: identity.identity_status, authUserId: identity.auth_user_uuid};
	}

	logFailure("registration-recovery", "EMAIL_IDENTITY_LOOKUP_RETURNED_AN_INVALID_PAYLOAD");
	throw new Error("REGISTRATION_EMAIL_LOOKUP_INVALID_RESPONSE");
}

export async function setAuthEmailFlow(authUserId: string, flow: AuthEmailFlow) {
	const admin = createAdminClient();
	const {data, error: readError} = await admin.auth.admin.getUserById(authUserId);

	if (readError || !data.user) {
		logFailure("auth-email", "COULD_NOT_READ_AUTH_USER_METADATA");
		throw new Error("AUTH_EMAIL_METADATA_READ_FAILED");
	}

	if (data.user.user_metadata?.[AUTH_EMAIL_FLOW_METADATA_KEY] === flow) return;

	const {error: updateError} = await admin.auth.admin.updateUserById(authUserId, {
		user_metadata: {
			...data.user.user_metadata,
			[AUTH_EMAIL_FLOW_METADATA_KEY]: flow,
		},
	});

	if (updateError) {
		logFailure("auth-email", "COULD_NOT_UPDATE_AUTH_USER_METADATA");
		throw new Error("AUTH_EMAIL_METADATA_UPDATE_FAILED");
	}
}

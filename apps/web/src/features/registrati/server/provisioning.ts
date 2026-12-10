import "server-only";
import {getAuthErrorMessage} from "@/features/auth/errors";
import type {AuthActionState} from "@/features/auth/types";
import {logFailure} from "@/server/diagnostics";
import type {NormalizedRegistrationPayload} from "./registration";
import {createRegistrationIntents, createRegistrationSession} from "./registration-transport";

export async function provisionVerifiedRegistration(
	email: string, password: string, payload: NormalizedRegistrationPayload,
): Promise<AuthActionState | null> {
	let intents;
	try {
		intents = createRegistrationIntents();
	} catch {
		logFailure("registration", "SUPABASE_SERVER_CREDENTIALS_UNAVAILABLE");
		return {
			status: "error",
			message: "La registrazione non è momentaneamente disponibile. Riprova più tardi.",
			step: 3,
		};
	}

	let intentToken: string | null = null;
	let prepareError: {code?: string; message?: string} | null = null;
	try {
		const result = await intents.prepare(email, payload);
		intentToken = result.data;
		prepareError = result.error;
	} catch {
		logFailure("registration", "REGISTRATION_PREPARATION_REQUEST_FAILED");
	}

	if (prepareError || typeof intentToken !== "string") {
		if (prepareError?.message === "INVALID_INVITATION_CODE") {
			return {
				status: "error",
				message: "Il codice invito non è valido. Correggilo o rimuovilo.",
				fieldErrors: {inviteCode: "Codice invito inesistente o non utilizzabile."},
				step: 1,
			};
		}
		logFailure("registration", "COULD_NOT_PREPARE_REGISTRATION");
		return {
			status: "error",
			message: "Non è stato possibile salvare i profili. Riprova.",
			step: 3,
		};
	}

	try {
		const session = await createRegistrationSession();
		const {error: passwordError} = await session.setPassword(password);
		if (passwordError && passwordError.code !== "same_password") {
			return {
				status: "error",
				message: getAuthErrorMessage(passwordError),
				fieldErrors: {password: getAuthErrorMessage(passwordError)},
				step: 1,
			};
		}

		const {error: completionError} = await session.complete(intentToken);
		if (completionError) {
			logFailure("registration", "EXISTING_ACCOUNT_COMPLETION_FAILED");
			return {
				status: "error",
				message: "Non è stato possibile completare il profilo. Riprova.",
				step: 3,
			};
		}
	} catch {
		logFailure("registration", "EXISTING_ACCOUNT_COMPLETION_REQUEST_FAILED");
		return {
			status: "error",
			message: "La registrazione non è momentaneamente disponibile. Riprova.",
			step: 3,
		};
	} finally {
		try {
			const {error: cleanupError} = await intents.cancel(intentToken);
			if (cleanupError) {
				logFailure("registration", "COULD_NOT_CLEAN_UP_REGISTRATION_INTENT");
			}
		} catch {
			logFailure("registration", "REGISTRATION_CLEANUP_REQUEST_FAILED");
		}
	}

	return null;
}

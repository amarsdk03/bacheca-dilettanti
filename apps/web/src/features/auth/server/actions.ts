"use server";

import {logFailure, withDiagnostics} from "@/server/diagnostics";
import {isSuspendedProfile, suspensionMessage} from "@/features/category-availability";
import "server-only";

import {revalidatePath} from "next/cache";
import {redirect} from "next/navigation";

import {getAuthErrorMessage} from "@/features/auth/errors";
import type {AuthActionState} from "@/features/auth/types";
import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import {getAuthCallbackUrl, sanitizeNextPath} from "@/features/auth/utils";
import {
	hasFieldErrors,
	validateEmailPassword,
	validateNewPassword,
	validateRegistration,
} from "@/features/auth/validation";
import {provisionVerifiedRegistration} from "@/features/registrati/server/provisioning";
import {PRIMARY_REGISTRATION_PAYLOAD_VERSION} from "@/features/registrati/registration-payload";
import {parseRegistrationPayload, RegistrationPayloadError,} from "@/features/registrati/server/registration";
import {createClient} from "@/lib/supabase/server";

export async function signInWithPassword(
	_previousState: AuthActionState,
	formData: FormData,
): Promise<AuthActionState> {
	const {email, password, fieldErrors} = validateEmailPassword(formData);

	if (hasFieldErrors(fieldErrors)) {
		return {status: "error", message: "Controlla i dati inseriti.", fieldErrors};
	}

	const supabase = await createClient();
	const {data, error} = await supabase.auth.signInWithPassword({email, password});

	if (error) {
		return {
			status: "error",
			message: getAuthErrorMessage(error),
			email: error.code === "email_not_confirmed" ? email : undefined,
			reason: error.code === "email_not_confirmed" ? "email_not_confirmed" : undefined,
		};
	}

	if (!data.user.email_confirmed_at) {
		await supabase.auth.signOut({scope: "local"});
		return {
			status: "error",
			message: "Conferma prima il tuo indirizzo email.",
			email,
			reason: "email_not_confirmed",
		};
	}

	revalidatePath("/", "layout");
	redirect(sanitizeNextPath(formData.get("next")));
}

export async function signUpWithPassword(
	_previousState: AuthActionState,
	formData: FormData,
): Promise<AuthActionState> {
	return withDiagnostics(() => completeVerifiedRegistration(formData));
}

async function completeVerifiedRegistration(formData: FormData): Promise<AuthActionState> {
	const {email, password, fieldErrors} = validateRegistration(formData);

	if (hasFieldErrors(fieldErrors)) {
		return {status: "error", message: "Controlla i dati inseriti.", fieldErrors, step: 1};
	}

	let payload;
	try {
		payload = parseRegistrationPayload(formData.get("registrationPayload"));
		if (payload.version !== PRIMARY_REGISTRATION_PAYLOAD_VERSION) {
			return {status: "error", step: 2, message: "Aggiorna la pagina per continuare la registrazione."};
		}
		if (payload.selectedProfileTypes.some(isSuspendedProfile)) return {status: "error", step: 2, message: suspensionMessage};
	} catch (error) {
		if (error instanceof RegistrationPayloadError) {
			return {
				status: "error",
				message: error.message,
				fieldErrors: error.step === 1 ? {inviteCode: error.message} : undefined,
				step: error.step,
				profileType: error.profileType,
			};
		}
		throw error;
	}

	const existingAccount = await getAuthenticatedViewer();
	if (existingAccount?.registeredAt) {
		return {
			status: "error",
			message: "L’account è già registrato. Accedi al tuo profilo.",
			step: 1,
		};
	}
	if (existingAccount && existingAccount.viewer.email.trim().toLowerCase() !== email) {
		return {
			status: "error",
			message: "Usa l’indirizzo email già verificato per completare la registrazione.",
			fieldErrors: {email: "L’indirizzo non corrisponde alla sessione verificata."},
			step: 1,
		};
	}
	if (!existingAccount) {
		return {status: "error", step: 1, reason: "email_verification_required", message: "Verifica il tuo indirizzo email prima di continuare."};
	}

	const failure = await provisionVerifiedRegistration(email, password, payload);
	if (failure) return failure;

	revalidatePath("/", "layout");
	revalidatePath("/il-tuo-profilo");
	redirect("/il-tuo-profilo");
}

export async function requestPasswordReset(
	_previousState: AuthActionState,
	formData: FormData,
): Promise<AuthActionState> {
	const {email, fieldErrors} = validateEmailPassword(formData);
	delete fieldErrors.password;

	if (hasFieldErrors(fieldErrors)) {
		return {status: "error", message: "Controlla l'indirizzo email.", fieldErrors};
	}

	try {
		const redirectTo = getAuthCallbackUrl();
		const supabase = await createClient();
		const {error} = await supabase.auth.resetPasswordForEmail(email, {redirectTo});

		if (error?.code === "over_email_send_rate_limit" || error?.code === "over_request_rate_limit") {
			return {status: "error", message: getAuthErrorMessage(error)};
		}
		if (error) {
			logFailure("password-reset", "RECOVERY_EMAIL_REQUEST_FAILED");
			return {status: "error", message: "Non è stato possibile inviare l'email. Riprova tra poco."};
		}
	} catch {
		logFailure("password-reset", "RECOVERY_EMAIL_UNAVAILABLE");
		return {status: "error", message: "Non è stato possibile inviare l'email. Riprova tra poco."};
	}

	return {
		status: "success",
		message: "Se esiste un account associato a questa email, riceverai un link per reimpostare la password.",
	};
}

export async function requestCurrentUserPasswordReset(
	_previousState: AuthActionState,
	_formData: FormData,
): Promise<AuthActionState> {
	void _previousState;
	void _formData;
	const supabase = await createClient();
	const {data: claimsData, error: claimsError} = await supabase.auth.getClaims();
	const subject = claimsData?.claims?.sub;

	if (claimsError || typeof subject !== "string") {
		return {status: "error", message: "La sessione non è più valida. Accedi di nuovo e riprova."};
	}

	const {data: {user}, error: userError} = await supabase.auth.getUser();

	if (userError || !user || user.id !== subject || !user.email || !user.email_confirmed_at) {
		return {status: "error", message: "Non è stato possibile verificare l'indirizzo email dell'account."};
	}

	try {
		const {error} = await supabase.auth.resetPasswordForEmail(user.email, {
			redirectTo: getAuthCallbackUrl(),
		});
		if (error) {
			return {status: "error", message: getAuthErrorMessage(error)};
		}
	} catch {
		logFailure("password-reset", "ACCOUNT_RECOVERY_EMAIL_UNAVAILABLE");
		return {status: "error", message: "Non è stato possibile inviare l'email. Riprova tra poco."};
	}

	return {
		status: "success",
		message: `Abbiamo inviato il link per reimpostare la password a ${user.email}.`,
	};
}

export async function updatePassword(
	_previousState: AuthActionState,
	formData: FormData,
): Promise<AuthActionState> {
	const {password, fieldErrors} = validateNewPassword(formData);

	if (hasFieldErrors(fieldErrors)) {
		return {status: "error", message: "Controlla le password inserite.", fieldErrors};
	}

	const supabase = await createClient();
	const {data: claimsData, error: claimsError} = await supabase.auth.getClaims();

	const subject = claimsData?.claims?.sub;
	if (claimsError || typeof subject !== "string") {
		return {status: "error", message: "Il link è scaduto. Richiedine uno nuovo."};
	}

	const {data: {user}, error: userError} = await supabase.auth.getUser();
	if (userError || !user || user.id !== subject || !user.email_confirmed_at) {
		return {status: "error", message: "La sessione non è più valida. Richiedi un nuovo link."};
	}

	const {error} = await supabase.auth.updateUser({password});

	if (error) {
		return {status: "error", message: getAuthErrorMessage(error)};
	}

	const {data: registration, error: registrationError} = await supabase
		.from("utente")
		.select("registrato_il")
		.eq("auth_user_uuid", user.id)
		.maybeSingle();
	if (registrationError) {
		logFailure("password-reset", "REGISTRATION_LOOKUP_FAILED_AFTER_PASSWORD_UPDATE");
	}

	revalidatePath("/", "layout");
	if (registrationError) redirect("/reimposta-password?esito=aggiornata");
	if (registration?.registrato_il) redirect("/il-tuo-profilo?password=aggiornata");
	redirect("/registrati?password=aggiornata");
}

export async function signOut() {
	const supabase = await createClient();
	await supabase.auth.signOut({scope: "local"});
	revalidatePath("/", "layout");
	redirect("/accedi");
}

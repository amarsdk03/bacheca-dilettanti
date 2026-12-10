import "server-only";

import type {PublishOtpActionInput, RequestPublishEmailOtpResult, VerifyPublishEmailOtpResult, VerifyPublishOtpActionInput} from "@/features/pubblica-annuncio/publish-model";
import {verifyEmailCode, sendOtpChallenge} from "@/features/auth/server/otp";
import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import {EMAIL_PATTERN} from "@/features/pubblica-annuncio/types/pubblicaAnnuncio";
import {logFailure} from "@/server/diagnostics";

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const OTP_PATTERN = /^\d{6}$/;
const REGISTERED_EMAIL_MESSAGE = "Email già registrata, accedi al profilo per pubblicare annunci";

function normalizeEmail(value: unknown) {
	if (typeof value !== "string") return null;
	const email = value.trim().toLowerCase();
	return email.length <= 254 && EMAIL_PATTERN.test(email) ? email : null;
}

function validSubmissionId(value: unknown): value is string {
	return typeof value === "string" && UUID_PATTERN.test(value);
}

export async function requestPublishEmailOtp(
	input: PublishOtpActionInput,
): Promise<RequestPublishEmailOtpResult> {
	if (!validSubmissionId(input?.submissionId)) {
		return {status: "error", message: "Aggiorna la pagina e riprova."};
	}

	const email = normalizeEmail(input.email);
	if (!email) {
		return {status: "error", message: "Inserisci un indirizzo email valido."};
	}

	try {
		const account = await getAuthenticatedViewer();
		if (account?.registeredAt) {
			return {status: "already_registered", message: REGISTERED_EMAIL_MESSAGE};
		}

		return await sendOtpChallenge(email, "publication_send", Boolean(account));
	} catch {
		logFailure("publish-otp", "OTP_REQUEST_FAILED");
		return {status: "error", message: "Non è stato possibile inviare il codice. Riprova tra poco."};
	}
}

export async function verifyPublishEmailOtp(
	input: VerifyPublishOtpActionInput,
): Promise<VerifyPublishEmailOtpResult> {
	if (!validSubmissionId(input?.submissionId)) {
		return {status: "error", message: "Aggiorna la pagina e riprova."};
	}

	const email = normalizeEmail(input.email);
	if (!email) {
		return {status: "invalid", message: "Inserisci un indirizzo email valido."};
	}

	const code = typeof input.code === "string" ? input.code.trim() : "";
	if (!OTP_PATTERN.test(code)) {
		return {status: "invalid", message: "Inserisci il codice a 6 cifre ricevuto via email."};
	}

	return verifyEmailCode(email, code);
}

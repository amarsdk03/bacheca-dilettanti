"use server";

import {logFailure} from "@/server/diagnostics";
import "server-only";

import {verifyEmailCode, sendOtpChallenge} from "@/features/auth/server/otp";
import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import type {
	RegistrationEmailRecoveryInput,
	RegistrationEmailRecoveryVerificationInput,
	RequestRegistrationEmailRecoveryResult,
	VerifyRegistrationEmailRecoveryResult,
} from "@/features/registrati/registration-recovery";

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const OTP_PATTERN = /^\d{6}$/;
const REGISTERED_EMAIL_MESSAGE = "Email già registrata, accedi al profilo per completare la registrazione";

function normalizeEmail(value: unknown) {
	if (typeof value !== "string") return null;
	const email = value.trim().toLowerCase();
	return email.length <= 254 && EMAIL_PATTERN.test(email) ? email : null;
}

export async function requestRegistrationEmailRecovery(
	input: RegistrationEmailRecoveryInput,
): Promise<RequestRegistrationEmailRecoveryResult> {
	const email = normalizeEmail(input?.email);
	if (!email) {
		return {status: "error", message: "Inserisci un indirizzo email valido."};
	}

	try {
		const account = await getAuthenticatedViewer();
		if (account?.registeredAt) {
			return {status: "already_registered", message: REGISTERED_EMAIL_MESSAGE};
		}
		if (account) {
			if (account.viewer.email.trim().toLowerCase() !== email) {
				return {
					status: "error",
					message: "Usa l’indirizzo email già verificato nella sessione attiva.",
				};
			}
			return {status: "verified", email, message: "Indirizzo email già verificato."};
		}

		return await sendOtpChallenge(email, "registration_send");
	} catch {
		logFailure("registration-recovery", "OTP_REQUEST_UNAVAILABLE");
		return {status: "error", message: "Non è stato possibile verificare l’indirizzo. Riprova tra poco."};
	}
}

export async function verifyRegistrationEmailRecovery(
	input: RegistrationEmailRecoveryVerificationInput,
): Promise<VerifyRegistrationEmailRecoveryResult> {
	const email = normalizeEmail(input?.email);
	if (!email) {
		return {status: "invalid", message: "Inserisci un indirizzo email valido."};
	}

	const code = typeof input?.code === "string" ? input.code.trim() : "";
	if (!OTP_PATTERN.test(code)) {
		return {status: "invalid", message: "Inserisci il codice a 6 cifre ricevuto via email."};
	}

	return verifyEmailCode(email, code);
}

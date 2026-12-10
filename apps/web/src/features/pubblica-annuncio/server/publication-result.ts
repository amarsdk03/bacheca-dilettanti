import "server-only";

import type {PublishAnnouncementResult} from "@/features/pubblica-annuncio/publish-model";
import {PROFESSIONAL_AREA_ERROR} from "@/features/pubblica-annuncio/publish-model";
import {profileFieldsDatabaseErrorMessage} from "@/features/profilo/profile-required-fields";
import {parseRegionalPublication} from "@/features/pubblica-annuncio/regional-publication";

interface PublishRpcResult {
	status?: unknown;
	retryAt?: unknown;
	idempotent?: unknown;
}

export function rpcErrorMessage(message: string): PublishAnnouncementResult {
	if (message.includes("REGIONAL_PUBLICATION_NOT_ENABLED")) return {status: "error", message: "La pubblicazione è temporaneamente sospesa per un aggiornamento. Riprova tra poco."};
	if (message.includes("PROFESSIONAL_ANNOUNCEMENT_AREA_NOT_ALLOWED")) {
		return {status: "error", step: 3, message: PROFESSIONAL_AREA_ERROR};
	}
	const fieldError = profileFieldsDatabaseErrorMessage(message);
	if (fieldError) return {status: "error", step: 2, message: fieldError};
	if (message.includes("PROFILE_REQUIRED_FIELDS_MISSING")) {
		return {status: "error", step: 2, message: "Completa i campi obbligatori del profilo e riprova."};
	}
	if (message.includes("SUBMISSION_ALREADY_CONSUMED")) {
		return {
			status: "error",
			message: "Questo invio era già stato completato e l’annuncio è stato eliminato. Avvia un nuovo invio.",
		};
	}
	if (message.includes("SUBMISSION_VISIBILITY_CONFLICT")) {
		return {
			status: "error",
			step: 4,
			message: "La visibilità di questo invio è già stata salvata. Ricarica la pagina o avvia un nuovo annuncio.",
		};
	}
	if (message.includes("PROFILE_ACCESS_DENIED")) {
		return {status: "error", step: 1, message: "Questo profilo richiede l’abilitazione dell’admin."};
	}
	if (message.includes("PROFILE_NOT_ENABLED") || message.includes("REGISTERED_PROFILE_NOT_FOUND")) {
		return {status: "error", step: 1, message: "Il profilo selezionato non è abilitato o è stato nascosto."};
	}
	if (message.includes("PROFILE_UPDATE_NOT_ALLOWED") || message.includes("INVALID_PROFILE_PAYLOAD")) {
		return {status: "error", step: 2, message: "Non è stato possibile salvare le modifiche del profilo. Controlla i dati e riprova."};
	}
	if (message.includes("PROFILE_TYPE_UNAVAILABLE")) {
		return {status: "error", step: 1, message: "Questa tipologia non può ancora pubblicare annunci."};
	}
	if (message.includes("INVALID_STAFF_ANNOUNCEMENT_DETAIL") || message.includes("INVALID_PUBLISH_PAYLOAD")) {
		return {status: "error", step: 3, message: "I dati dell’annuncio non sono validi. Controllali e riprova."};
	}
	if (
		message.includes("AUTH_REQUIRED")
		|| message.includes("EMAIL_VERIFICATION_REQUIRED")
		|| message.includes("EMAIL_ACCOUNT_MISMATCH")
	) {
		return {status: "error", step: 4, message: "La verifica email non è più valida. Richiedi un nuovo codice."};
	}

	return {status: "error", message: "Non è stato possibile pubblicare l’annuncio. Riprova tra poco."};
}

export function publicationResult(data: unknown): PublishAnnouncementResult {
	const result = data as PublishRpcResult | null;
	if (result?.status === "rate_limited" && typeof result.retryAt === "string") {
		return {
			status: "rate_limited",
			retryAt: result.retryAt,
			message: "Con questo indirizzo email è già stato pubblicato un annuncio nelle ultime 24 ore.",
		};
	}
	const publication = parseRegionalPublication(data);
	if (!publication) {
		return {status: "error", message: "La risposta del servizio di pubblicazione non è valida. Riprova."};
	}

	return {
		status: "success",
		...publication,
		moderationStatus: "in_revisione",
		idempotent: result?.idempotent === true,
	};
}

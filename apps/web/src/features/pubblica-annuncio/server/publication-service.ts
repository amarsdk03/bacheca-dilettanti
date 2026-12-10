import "server-only";

import {logFailure} from "@/server/diagnostics";
import type {AuthenticatedViewer} from "@/features/auth/server/queries";
import type {PublishAnnouncementPayload, PublishAnnouncementResult} from "@/features/pubblica-annuncio/publish-model";
import {parsePublishPayload, PublishPayloadError} from "@/features/pubblica-annuncio/server/validation";
import {checkPublicationProfile} from "./publication-profile";
import {publicationResult, rpcErrorMessage} from "./publication-result";
import {type UploadedAnnouncementImage, removeUploadedImage, uploadAnnouncementImage} from "./publication-image";
import {isSuspendedProfile, suspensionMessage} from "@/features/category-availability";
import {PRIVACY_VERSION, TERMS_VERSION} from "@/features/legal/legal-versions";
import {createClient} from "@/lib/supabase/server";
import type {Json} from "@/server/supabase";

export async function publishVerifiedAnnouncement(
	account: AuthenticatedViewer | null,
	serializedPayload: FormDataEntryValue | null,
	imageEntry: FormDataEntryValue | null,
): Promise<PublishAnnouncementResult> {
	if (!account) {
		return {
			status: "error",
			step: 4,
			message: "Verifica il tuo indirizzo email prima di inviare l’annuncio.",
		};
	}

	let payload;
	try {
		if (typeof serializedPayload !== "string") {
			throw new PublishPayloadError("I dati dell’annuncio sono mancanti.", 3);
		}
		const rawPayload = JSON.parse(serializedPayload) as PublishAnnouncementPayload;
		payload = parsePublishPayload(rawPayload, Boolean(account.registeredAt));
		if (isSuspendedProfile(payload.profileType)) return {status: "error", step: 1, message: suspensionMessage};
	} catch (error) {
		if (error instanceof PublishPayloadError) {
			return {status: "error", step: error.step, message: error.message};
		}
		logFailure("publish-announcement", "PAYLOAD_VALIDATION_FAILED");
		return {status: "error", step: 3, message: "I dati dell’annuncio non sono validi."};
	}

	let uploadedImage: UploadedAnnouncementImage | null = null;
	try {
		const profileError = await checkPublicationProfile(account, payload);
		if (profileError) return profileError;
		const supabase = await createClient();
		const {data: authData, error: authError} = await supabase.auth.getUser();
		if (authError || !authData.user) {
			return {status: "error", step: 4, message: "La sessione non è più valida. Accedi o verifica nuovamente l’email."};
		}
		uploadedImage = await uploadAnnouncementImage(
			imageEntry instanceof File ? imageEntry : null,
			authData.user.id,
			payload.submissionId,
		);
		const rpcPayload = {
			profile_type: payload.profileType,
			announcement_type: payload.announcementType,
			profile_draft: payload.profileDraft,
			profile_locations: payload.profileLocations,
			profile_social_links: payload.profileSocialLinks,
			profile_update: payload.profileUpdate ? {
				profile_type: payload.profileUpdate.type,
				draft: payload.profileUpdate.draft,
				locations: payload.profileUpdate.locations,
			} : null,
			announcement_title: payload.announcementTitle,
			...(account.registeredAt ? {} : {newsletter_subscribed: payload.newsletterSubscribed}),
			detail: payload.detail,
			announcement_locations: payload.announcementLocations,
			contacts: payload.contacts,
			extras: {
				generic_link: payload.extras.genericLink || null,
				video_highlights: null,
				image_path: uploadedImage?.path ?? null,
				image_mime: uploadedImage?.mimeType ?? null,
			},
		} as unknown as Json;
		const {data, error} = await supabase.rpc("publish_announcement_v4", {
			p_save_contacts: payload.saveContacts,
			p_submission_id: payload.submissionId,
			p_payload: rpcPayload,
			p_terms_version: TERMS_VERSION,
			p_privacy_version: PRIVACY_VERSION,
			p_visibility: "gratuito",
		});

		if (error) {
			logFailure("publish-announcement", "PUBLISH_RPC_FAILED");
			// A transport failure can arrive while the database is still committing.
			if (/^[0-9A-Z]{5}$/.test(error.code)) await removeUploadedImage(uploadedImage);
			return rpcErrorMessage(error.message);
		}

		const result = publicationResult(data);
		if (result.status !== "success" || result.idempotent) await removeUploadedImage(uploadedImage);
		return result;
	} catch (error) {
		if (error instanceof PublishPayloadError) {
			await removeUploadedImage(uploadedImage);
			return {status: "error", step: error.step, message: error.message};
		}
		logFailure("publish-announcement", "PUBLISH_REQUEST_FAILED");
		return {status: "error", message: "Il servizio di pubblicazione non è momentaneamente disponibile. Riprova."};
	}
}

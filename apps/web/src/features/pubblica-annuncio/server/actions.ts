"use server";

import {revalidatePath} from "next/cache";
import {logFailure, withDiagnostics} from "@/server/diagnostics";
import {getAuthenticatedViewer} from "@/features/auth/server/queries";
import type {PublishAnnouncementResult, PublishOtpActionInput, VerifyPublishOtpActionInput} from "@/features/pubblica-annuncio/publish-model";
import * as otp from "./publication-otp";
import {publishVerifiedAnnouncement} from "./publication-service";

export async function requestPublishEmailOtp(input: PublishOtpActionInput) {
	return otp.requestPublishEmailOtp(input);
}

export async function verifyPublishEmailOtp(input: VerifyPublishOtpActionInput) {
	return otp.verifyPublishEmailOtp(input);
}

export async function publishAnnouncement(formData: FormData): Promise<PublishAnnouncementResult> {
	return withDiagnostics(async () => {
		const account = await getAuthenticatedViewer();
		const result = await publishVerifiedAnnouncement(account, formData.get("payload"), formData.get("image"));
		if (result.status === "success") {
			try {
				for (const path of ["/il-tuo-profilo", "/profili", "/dettagli-profilo", "/annunci", "/dettagli-annuncio", "/centro-notifiche"]) {
					revalidatePath(path);
				}
			} catch {
				logFailure("publish-announcement", "PUBLISH_REQUEST_FAILED");
				return {status: "error", message: "Il servizio di pubblicazione non è momentaneamente disponibile. Riprova."};
			}
		}
		return result;
	});
}

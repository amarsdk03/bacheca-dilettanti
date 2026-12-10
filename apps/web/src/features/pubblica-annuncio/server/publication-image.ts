import "server-only";

import {createHash} from "node:crypto";
import {logFailure} from "@/server/diagnostics";
import {PublishPayloadError} from "@/features/pubblica-annuncio/server/validation";
import {
	ANNOUNCEMENT_IMAGE_MIME_TYPES,
	detectAnnouncementImageMime,
	MAX_ANNOUNCEMENT_IMAGE_BYTES,
} from "@/features/pubblica-annuncio/types/announcementExtras";
import {createAdminClient} from "@/lib/supabase/admin";
import {validUpload} from "@bacheca/announcements/features/pubblica-annuncio/server/media-validation";
import {removeUnreferencedAnnouncementImages} from "./image-cleanup";

const ANNOUNCEMENT_IMAGES_BUCKET = "immagini_annunci";

export interface UploadedAnnouncementImage {
	path: string;
	mimeType: typeof ANNOUNCEMENT_IMAGE_MIME_TYPES[number];
	newlyUploaded: boolean;
}

export async function uploadAnnouncementImage(
	file: File | null,
	authUserId: string,
	submissionId: string,
): Promise<UploadedAnnouncementImage | null> {
	if (!file || file.size === 0) return null;
	if (file.size > MAX_ANNOUNCEMENT_IMAGE_BYTES || !(ANNOUNCEMENT_IMAGE_MIME_TYPES as readonly string[]).includes(file.type)) {
		throw new PublishPayloadError("Seleziona un’immagine PNG, JPEG o WebP di massimo 5 MB.", 3);
	}

	const bytes = new Uint8Array(await file.arrayBuffer());
	const mimeType = detectAnnouncementImageMime(bytes);
	if (!mimeType || mimeType !== file.type || bytes.byteLength !== file.size || !await validUpload(bytes, mimeType)) {
		throw new PublishPayloadError("Il contenuto dell’immagine non corrisponde al formato dichiarato.", 3);
	}

	const extension = mimeType === "image/png" ? "png" : mimeType === "image/webp" ? "webp" : "jpg";
	const hash = createHash("sha256").update(bytes).digest("hex");
	const directory = `${authUserId}/${submissionId}`;
	const filename = `${hash}.${extension}`;
	const path = `${directory}/${filename}`;
	const admin = createAdminClient();
	const bucket = admin.storage.from(ANNOUNCEMENT_IMAGES_BUCKET);
	const {error} = await bucket.upload(path, bytes, {contentType: mimeType, upsert: false});
	if (!error) return {path, mimeType, newlyUploaded: true};

	const {data: existing, error: listError} = await bucket.list(directory, {limit: 1, search: filename});
	if (!listError && existing?.some(({name}) => name === filename)) {
		return {path, mimeType, newlyUploaded: false};
	}
	logFailure("publish-announcement", "IMAGE_UPLOAD_FAILED");
	throw new PublishPayloadError("Non è stato possibile caricare l’immagine dell’annuncio.", 3);
}

export async function removeUploadedImage(image: UploadedAnnouncementImage | null) {
	if (!image?.newlyUploaded) return;
	await removeUnreferencedAnnouncementImages([image.path]);
}

import {validAnnouncementKey, validStoredImage} from "@bacheca/announcements/features/pubblica-annuncio/server/media-validation";
import {createClient} from "@/lib/supabase/server";
import {availableAnnouncementTypes} from "@/features/category-availability";
import {isValidAnnouncementId} from "@/features/annunci/announcement-model";
import {createAdminClient} from "@/lib/supabase/admin";

const ANNOUNCEMENT_IMAGES_BUCKET = "immagini_annunci";
const CACHE_HEADERS = {"Cache-Control": "private, no-store, max-age=0"};
const ALLOWED_IMAGE_TYPES = new Set(["image/jpeg", "image/png", "image/webp"]);

export async function GET(request: Request) {
	const id = new URL(request.url).searchParams.get("id");
	if (!id || !isValidAnnouncementId(id)) return new Response(null, {status: 404, headers: CACHE_HEADERS});

	const admin = createAdminClient();
	const ownerView = new URL(request.url).searchParams.get("owner") === "1";
	const reader = ownerView ? await createClient() : admin;
	const query = reader
		.from("annuncio")
		.select("tipologia_annuncio, media_annuncio(formato_media, link_media)")
		.is("eliminato_il", null).eq("uuid", id);
	// The session client is restricted to owned announcements by RLS.
	const authorized = ownerView ? query : query.eq("profile_admin_hidden", false).in("tipologia_annuncio", availableAnnouncementTypes);
	const {data: announcement, error} = await authorized.maybeSingle();
	if (error || !announcement) return new Response(null, {status: 404, headers: CACHE_HEADERS});

	const media = (Array.isArray(announcement.media_annuncio)
		? announcement.media_annuncio
		: [announcement.media_annuncio]
	).find((item) => item && ALLOWED_IMAGE_TYPES.has(item.formato_media ?? ""));
	if (!media?.link_media || !media.formato_media) return new Response(null, {status: 404, headers: CACHE_HEADERS});

	if (!validAnnouncementKey(media.link_media, media.formato_media)) return new Response(null, {status: 404, headers: CACHE_HEADERS});
	const binding = await admin.rpc("announcement_image_bound_v1", {p_id: id, p_path: media.link_media, p_mime: media.formato_media});
	if (binding.error || binding.data !== true) return new Response(null, {status: 404, headers: CACHE_HEADERS});

	const {data: file, error: downloadError} = await admin.storage
		.from(ANNOUNCEMENT_IMAGES_BUCKET)
		.download(media.link_media, {}, {cache: "no-store"});
	if (downloadError || !file || !await validStoredImage(file, media.formato_media)) return new Response(null, {status: 404, headers: CACHE_HEADERS});

	return new Response(file, {
		headers: {
			...CACHE_HEADERS,
			"Content-Type": media.formato_media,
			"X-Content-Type-Options": "nosniff",
		},
	});
}

import {professionalAllowedRegions} from "@/features/profilo/professional-regions";
import "server-only";
import {loadContactDefaults} from "./contact-defaults";
import {isSuspendedProfile} from "@/features/category-availability";
import {stateForProfile} from "@bacheca/announcements/features/profilo/profile-state";
import {normalizeTeamCategory} from "@/features/profilo/team-category-catalog";

import {
	createProfileDrafts,
	createProfileLocations,
	isProfileType,
	PROFILE_TYPES,
	type ProfileType,
} from "@/features/profilo/profile-model";
import {createProfileSocialLinks, profileSocialLinksFromRows,} from "@/features/profilo/profile-social-links";
import type {PublishProfileContext,} from "@/features/pubblica-annuncio/publish-model";
import {createClient} from "@/lib/supabase/server";
import {createAdminClient} from "@/lib/supabase/admin";
import {ordinaTipologieCalcio} from "@/features/pubblica-annuncio/types/tipologie-calcio";
import {normalizeCategories, normalizeFigures} from "@/features/pubblica-annuncio/types/category-catalog";

function hydrateDraft<Shape extends object>(defaults: Shape, row: object | null): Shape {
	if (!row) return defaults;
	const source = row as Record<string, unknown>;
	const hydrated = Object.fromEntries(
		Object.entries(defaults).map(([key, defaultValue]) => [key, source[key] ?? defaultValue]),
	) as Record<string, unknown>;
	if (Array.isArray(hydrated.tipologie_sport)) {
		hydrated.tipologie_sport = ordinaTipologieCalcio(hydrated.tipologie_sport.filter((value): value is string => typeof value === "string"));
	}
	if (Array.isArray(hydrated.categorie_ricercate)) {
		hydrated.categorie_ricercate = normalizeCategories(hydrated.categorie_ricercate.filter((value): value is string => typeof value === "string"));
	}
	if (Array.isArray(hydrated.figure_professionali)) {
		hydrated.figure_professionali = normalizeFigures(hydrated.figure_professionali.filter((value): value is string => typeof value === "string"));
	}
	return hydrated as Shape;
}

function queryFailed(error: {code?: string} | null, source: string) {
	if (!error) return;
	console.error("[publish-announcement] Profile query failed", {source, code: error.code});
	throw new Error("PUBLISH_PROFILE_UNAVAILABLE");
}

export async function getPublishProfileContext(utenteId: string): Promise<PublishProfileContext | null> {
	const supabase = await createClient();
	const {data: baseProfile, error: baseProfileError} = await supabase
		.from("profilo")
		.select("uuid, profile_type_state(profile_type,verified_at,admin_hidden)")
		.eq("uuid_utente", utenteId)
		.eq("nascosto", false)
		.maybeSingle();
	queryFailed(baseProfileError, "profilo");
	if (!baseProfile) return null;
	const {data: restrictedAccess, error: restrictedAccessError} = await createAdminClient().from("restricted_profile_access").select("profile_type, allowed_regions").eq("profile_id", baseProfile.uuid);
	queryFailed(restrictedAccessError, "restricted_profile_access");

	const [player, playerMedia, team, staff, referee, tournament, facility, professional, creator, locationResult, socialLinksResult] = await Promise.all([
		supabase.from("profilo_giocatore").select("*").eq("uuid_profilo", baseProfile.uuid).eq("nascosto", false).maybeSingle(),
		supabase.from("media_profilo").select("link_media").eq("uuid_profilo", baseProfile.uuid).eq("formato_media", "video_highlights").order("id", {ascending: false}).limit(1).maybeSingle(),
		supabase.from("profilo_squadra").select("*").eq("uuid_profilo", baseProfile.uuid).eq("nascosto", false).maybeSingle(),
		supabase.from("profilo_staff_sportivo").select("*").eq("uuid_profilo", baseProfile.uuid).eq("nascosto", false).maybeSingle(),
		supabase.from("profilo_arbitro").select("*").eq("uuid_profilo", baseProfile.uuid).eq("nascosto", false).maybeSingle(),
		supabase.from("profilo_torneo_evento").select("id, nome_organizzazione, presentazione, sport_principale, tipologie_sport").eq("uuid_profilo", baseProfile.uuid).eq("nascosto", false).maybeSingle(),
		supabase.from("profilo_campi_impianti").select("*").eq("uuid_profilo", baseProfile.uuid).eq("nascosto", false).maybeSingle(),
		supabase.from("profilo_servizi_consulenze").select("*").eq("uuid_profilo", baseProfile.uuid).eq("nascosto", false).maybeSingle(),
		supabase.from("profilo_creator").select("*").eq("uuid_profilo", baseProfile.uuid).eq("nascosto", false).maybeSingle(),
		supabase.from("localita_profilo").select("id, id_sottoprofilo, sottoprofilo, regione, citta").eq("uuid_profilo", baseProfile.uuid).order("id"),
		supabase.from("link_social_profilo").select("id_sottoprofilo, sottoprofilo, piattaforma, sublink").eq("uuid_profilo", baseProfile.uuid).in("piattaforma", ["website", "instagram", "facebook", "youtube", "linkedin"]),
	]);

	queryFailed(player.error, "profilo_giocatore");
	queryFailed(playerMedia.error, "media_profilo");
	queryFailed(team.error, "profilo_squadra");
	queryFailed(staff.error, "profilo_staff_sportivo");
	queryFailed(referee.error, "profilo_arbitro");
	queryFailed(tournament.error, "profilo_torneo_evento");
	queryFailed(facility.error, "profilo_campi_impianti");
	queryFailed(professional.error, "profilo_servizi_consulenze");
	queryFailed(creator.error, "profilo_creator");
	queryFailed(locationResult.error, "localita_profilo");
	queryFailed(socialLinksResult.error, "link_social_profilo");

	const drafts = createProfileDrafts();
	drafts.giocatore = hydrateDraft(drafts.giocatore, player.data);
	drafts.giocatore.richiede_caricamento_highlights = false;
	drafts.giocatore.video_highlights = !player.data || drafts.giocatore.highlights_privati ? "" : playerMedia.data?.link_media ?? "";
	drafts.squadra = hydrateDraft(drafts.squadra, team.data);
	drafts.squadra.categoria_attuale = normalizeTeamCategory(drafts.squadra.categoria_attuale);
	drafts["staff-sportivo"] = hydrateDraft(drafts["staff-sportivo"], staff.data);
	drafts.arbitro = hydrateDraft(drafts.arbitro, referee.data);
	drafts["torneo-evento"] = hydrateDraft(drafts["torneo-evento"], tournament.data);
	drafts["campi-impianti-sportivi"] = hydrateDraft(drafts["campi-impianti-sportivi"], facility.data);
	drafts["servizi-consulenze"] = hydrateDraft(drafts["servizi-consulenze"], professional.data);
	drafts.creators = hydrateDraft(drafts.creators, creator.data);

	const locations = createProfileLocations();
	const socialLinks = createProfileSocialLinks();
	const activeInstanceIds: Partial<Record<ProfileType, number>> = {"giocatore": player.data?.id, "squadra": team.data?.id, "staff-sportivo": staff.data?.id, "arbitro": referee.data?.id, "torneo-evento": tournament.data?.id, "campi-impianti-sportivi": facility.data?.id, "servizi-consulenze": professional.data?.id, "creators": creator.data?.id};

	for (const location of locationResult.data ?? []) {
		if (!location.sottoprofilo || !isProfileType(location.sottoprofilo) || !activeInstanceIds[location.sottoprofilo]
			|| (location.id_sottoprofilo != null && location.id_sottoprofilo !== activeInstanceIds[location.sottoprofilo])) continue;
		locations[location.sottoprofilo].push({regione: location.regione, citta: location.citta});
	}

	for (const type of PROFILE_TYPES) {
		socialLinks[type] = profileSocialLinksFromRows(
			(socialLinksResult.data ?? []).filter((link) => link.sottoprofilo === type && activeInstanceIds[type] && (link.id_sottoprofilo == null || link.id_sottoprofilo === activeInstanceIds[type])),
		);
	}

	const activeRows: Array<[ProfileType, object | null]> = [
		["giocatore", player.data],
		["squadra", team.data],
		["staff-sportivo", staff.data],
		["arbitro", referee.data],
		["torneo-evento", tournament.data],
		["campi-impianti-sportivi", facility.data],
		["servizi-consulenze", professional.data],
		["creators", creator.data],
	];
	const enabledProfileTypes = activeRows.flatMap<ProfileType>(([type, row]) => (
		row && !isSuspendedProfile(type) && !stateForProfile(baseProfile.profile_type_state, type).hidden ? [type] : []
	));

	return {contactDefaults: await loadContactDefaults(supabase), professionalRegions: professionalAllowedRegions(restrictedAccess?.find(row => row.profile_type === "servizi-consulenze")?.allowed_regions), profileId: baseProfile.uuid, enabledProfileTypes, authorizedRestrictedProfileTypes: (restrictedAccess ?? []).flatMap(({profile_type}) => profile_type === "servizi-consulenze" || profile_type === "creators" ? [profile_type] : []), drafts, locations, socialLinks};
}

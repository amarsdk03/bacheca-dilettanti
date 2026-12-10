import {cache} from "react";
import {publicContactProjection} from "@bacheca/announcements/features/annunci/public-contact-text";
import {availableAnnouncementTypes} from "@/features/category-availability";
import {countDirectoryRegions} from "@/components/navigation/directory-region-counts";
import {
	experienceTeamReferences,
	publicTeamExperienceNames,
	type PublicTeamProfile,
	type TeamProfileReference
} from "@/features/profilo/team-profile";
import "server-only";
import {stateForProfile} from "@bacheca/announcements/features/profilo/profile-state";
import {loadAnnouncementAuthorProfile} from "./announcement-author-profile";
import {buildAnnouncementDetailSections} from "../announcement-detail-sections";
import {buildAnnouncementSummarySections} from "../announcement-summary";
import {publicProfileName} from "@/features/profilo/profile-public-name";
import {currentCategoryLabel, currentPlayerCareer} from "@/features/profilo/current-team";

import {isAnnouncementListed} from "@/features/annunci/announcement-visibility";
import {
	ACTIVE_ANNOUNCEMENT_TYPES,
	type ActiveAnnouncementType,
	announcementContent,
	type AnnouncementFilterData,
	type AnnouncementLocation,
	isActiveAnnouncementType,
} from "@/features/annunci/announcement-content";

import type {QueryData, SupabaseClient} from "@supabase/supabase-js";

import {
	type AnnouncementAuthor,
	type AnnouncementDetailField,
	type AnnouncementDetailResult,
	type AnnouncementDirectoryItem,
	type AnnouncementDirectoryQuery,
	type AnnouncementDirectoryResult,
	announcementDisplayLabel,
	announcementOption,
	type AnnouncementPlayerRoles,
	ANNOUNCEMENTS_PER_PAGE,
	type AnnouncementType,
	type AnonymousAnnouncementAuthorInfo,
	getAnnouncementFilterEntries,
	getAnnouncementStorageTypes,
	isValidAnnouncementId,
	type LatestAnnouncementsResult,
	normalizeAnnouncementSearchText,
} from "@/features/annunci/announcement-model";
import type {ProfileType} from "@/features/profilo/profile-model";
import {loadPublicTeamProfiles} from "@/features/profilo/server/public-team-profiles";
import {resolvedProfileImageUrl} from "@/features/profilo/profile-image";
import {loadProfileImageUrlMap} from "@/features/profilo/server/profile-images";
import {createAdminClient} from "@/lib/supabase/admin";
import type {Database} from "@/server/supabase";
import {buildAnnouncementCardRows} from "../announcement-card-rows";

const ANNOUNCEMENT_BATCH_SIZE = 500;
const AUTHOR_BATCH_SIZE = 100;

const PROFILE_ANNOUNCEMENT_TYPES = {
	giocatore: ["annuncio_giocatore"],
	squadra: ["annuncio_squadra_cerca_giocatore", "annuncio_squadra_cerca_staff", "annuncio_squadra_cerca_partita", "annuncio_squadra_cerca_sponsor"],
	"staff-sportivo": ["annuncio_staff_sportivo"],
	"servizi-consulenze": ["annuncio_servizi_consulenze"],
	arbitro: ["annuncio_arbitro"],
	creators: ["annuncio_creators"],
	"torneo-evento": ["annuncio_torneo_evento"],
	"campi-impianti-sportivi": ["annuncio_campo_impianto"],
} as const satisfies Record<ProfileType, readonly ActiveAnnouncementType[]>;

const PROFILE_TABLE_BY_TYPE: Partial<Record<ProfileType, string>> = {
	giocatore: "profilo_giocatore",
	squadra: "profilo_squadra",
	"staff-sportivo": "profilo_staff_sportivo",
	"servizi-consulenze": "profilo_servizi_consulenze",
	arbitro: "profilo_arbitro",
	creators: "profilo_creator",
	"torneo-evento": "profilo_torneo_evento",
	"campi-impianti-sportivi": "profilo_campi_impianti",
};

const ANONYMOUS_LABEL_BY_PROFILE: Partial<Record<ProfileType, string>> = {
	giocatore: "Giocatore anonimo",
	squadra: "Squadra anonima",
	"staff-sportivo": "Staff sportivo anonimo",
	"servizi-consulenze": "Professionista anonimo",
	arbitro: "Arbitro anonimo",
	creators: "Creator anonimo",
	"torneo-evento": "Torneo / evento anonimo",
	"campi-impianti-sportivi": "Campo / impianto anonimo",
};

function announcementContentQuery(
	supabase: SupabaseClient<Database>,
	options?: {count?: "exact"},
) {
	// Server-only projection of shareable content. Never include private account,
	// payment or moderation notes: saved announcements can be opened by URL.
	return supabase
		.from("annuncio")
		.select(`
			uuid,
			gruppo_pubblicazione,
			regione_pubblicazione,
			titolo_annuncio,
			autore_annuncio,
			tipologia_annuncio,
			creato_il,
			livello_annuncio,
			priorita_attiva,
			priorita_fine_il,
			stato_annuncio,
			nascosto,
			privato,
			annuncio_giocatore(tipologie_sport, ruoli_principali, ruoli_secondari, categorie_ricercate, descrizione_aggiuntiva),
			annuncio_squadra_cerca_giocatore(gruppo_squadra, tipologie_sport, ruoli_principali, ruoli_secondari, annata_da, annata_a, stagione, descrizione_aggiuntiva),
			annuncio_squadra_cerca_staff(figure_ricercate, settore, compenso_mensile, requisiti, stagione, descrizione_aggiuntiva),
			annuncio_squadra_cerca_partita(gruppo_squadra, categorie_avversario, disponibilita_trasferta, periodo_dal, periodo_al, orario_dalle, orario_alle, descrizione_aggiuntiva),
			annuncio_squadra_cerca_sponsor(categoria_settore, offerta_fornita, descrizione_aggiuntiva),
			annuncio_staff_sportivo(figure_professionali, tipologie_sport, categorie_ricercate, disponibilita_occupazione, disponibilita_spostamento, disponibile_remoto, descrizione_aggiuntiva, lista_esperienze, qualifiche_licenze),
			annuncio_arbitro(tipologie_sport, disponibilita_occupazione, disponibilita_spostamento, automunito, descrizione_aggiuntiva, lista_esperienze, qualifiche_licenze),
			annuncio_torneo_evento(nome_evento, modalita_iscrizione, annate_ammesse_da, annate_ammesse_a, numero_squadre, costo_partecipazione, tipo_partecipazione, lista_premi_trofei, descrizione_aggiuntiva, tipologie_sport),
			annuncio_campo_impianto(tipologie_sport, orari, costo_partenza, servizi_inclusi, descrizione_aggiuntiva, indirizzo),
			annuncio_servizi_consulenze(figura_professionale, specializzazione, presentazione_servizi, tipologie_sport, descrizione_aggiuntiva),
			annuncio_creator(descrizione_post),
			localita_annuncio(regione, citta)
		`, options).in("tipologia_annuncio", availableAnnouncementTypes).is("eliminato_il", null).eq("profile_admin_hidden", false);
}

function publicAnnouncementQuery(
	supabase: SupabaseClient<Database>,
	options?: {count?: "exact"},
) {
	// Every discovery query must retain all three visibility predicates.
	return announcementContentQuery(supabase, options)
		.or("tipologia_annuncio.neq.annuncio_servizi_consulenze,localita_annuncio.not.is.null")
		.eq("stato_annuncio", "pubblicato")
		.eq("nascosto", false)
		.eq("privato", false);
}

type AnnouncementQueryRow = QueryData<ReturnType<typeof publicAnnouncementQuery>>[number];

function officialAuthorQuery(supabase: SupabaseClient<Database>) {
	// uuid_utente is used only as a server-side filter and is intentionally not
	// selected. Anonymous publishing profiles never reach these child selects.
	return supabase
		.from("profilo")
		.select(`
			uuid,
			link_foto_profilo,
			confermato_il,
			profile_type_state(profile_type, verified_at, admin_hidden),
			profilo_giocatore(nominativo_anonimo, nascosto, nome, cognome, presentazione),
			profilo_squadra(nominativo_anonimo, nascosto, nome_societa, presentazione),
			profilo_staff_sportivo(nominativo_anonimo, nascosto, nome, cognome, presentazione),
			localita_profilo(sottoprofilo, regione),
			profilo_servizi_consulenze(nascosto, nome, presentazione),
			profilo_arbitro(nominativo_anonimo, nascosto, nome, cognome, presentazione),
			profilo_creator(nascosto, nome_creator, presentazione),
			profilo_torneo_evento(nascosto, nome_organizzazione, presentazione),
			profilo_campi_impianti(nascosto, nome_organizzazione, presentazione)
		`)
		.eq("nascosto", false)
		.not("uuid_utente", "is", null);
}

function directoryProfileFacetQuery(supabase: SupabaseClient<Database>) {
	return supabase
		.from("profilo")
		.select(`
			uuid,
			profilo_giocatore(nominativo_anonimo, nascosto, anno_nascita, genere)
		`)
		.eq("nascosto", false);
}

function anonymousAuthorProfileQuery(supabase: SupabaseClient<Database>) {
	return supabase.from("profilo").select(`
		uuid,
		profilo_giocatore(nominativo_anonimo, nascosto, nome, cognome, presentazione),
		profilo_squadra(nominativo_anonimo, nascosto, nome_societa, presentazione),
		profilo_staff_sportivo(nominativo_anonimo, nascosto, nome, cognome, presentazione),
		profilo_servizi_consulenze(nascosto, nome, presentazione),
		profilo_arbitro(nominativo_anonimo, nascosto, nome, cognome, presentazione),
		profilo_creator(nascosto, nome_creator, presentazione),
		profilo_torneo_evento(nascosto, nome_organizzazione, presentazione),
		profilo_campi_impianti(nascosto, nome_organizzazione, presentazione)
	`).eq("nascosto", false).is("uuid_utente", null);
}

type OfficialAuthorQueryRow = QueryData<ReturnType<typeof officialAuthorQuery>>[number];

interface MappedAnnouncement {
	item: AnnouncementDirectoryItem;
	fields: AnnouncementDetailField[];
	playerRoles: AnnouncementPlayerRoles | null;
	filterData: AnnouncementFilterData;
	searchText: string;
	hasCustomTitle: boolean;
	authorId: string | null;
	teamReferences: TeamProfileReference[];
	previousCategories: string[];
	cardProfile: {teamCategory: string | null; serviceType: string | null; creatorTypes: string[]; sportTypes: string[]; locations: AnnouncementLocation[]};
	locations: AnnouncementLocation[];
}

interface AuthorLoadResult {
	authors: Map<string, AnnouncementAuthor>;
	error: boolean;
}

function isRecord(value: unknown): value is Record<string, unknown> {
	return Boolean(value) && typeof value === "object" && !Array.isArray(value);
}

function relationRecords(value: unknown) {
	const values = Array.isArray(value) ? value : value ? [value] : [];
	return values.filter(isRecord);
}

function firstRelation(value: unknown) {
	return relationRecords(value)[0] ?? null;
}

function cleanText(value: unknown, maxLength = 5_000) {
	if (typeof value !== "string") return null;
	const normalized = value.replace(/\s+/g, " ").trim();
	return normalized ? normalized.slice(0, maxLength) : null;
}

function validExternalAnnouncementLink(value: unknown) {
	const link = cleanText(value, 2_048);
	if (!link) return null;

	try {
		const url = new URL(link);
		return (url.protocol === "http:" || url.protocol === "https:") && url.hostname
			? link
			: null;
	} catch {
		return null;
	}
}

function announcementLocations(row: AnnouncementQueryRow) {
	const source = (row as unknown as Record<string, unknown>).localita_annuncio;
	return relationRecords(source)
		.flatMap((location): AnnouncementLocation[] => {
			const region = cleanText(location.regione, 80);
			if (!region) return [];
			return [{region, city: cleanText(location.citta, 120)}];
		})
		.sort((left, right) => {
			const leftLabel = [left.city, left.region].filter(Boolean).join(", ");
			const rightLabel = [right.city, right.region].filter(Boolean).join(", ");
			return leftLabel.localeCompare(rightLabel, "it-IT");
		});
}

function anonymousAuthor(profileType: ProfileType): AnnouncementAuthor {
	return {
		kind: "anonymous",
		profileType,
		label: ANONYMOUS_LABEL_BY_PROFILE[profileType] ?? "Sottoprofilo anonimo",
	};
}

function unavailableAuthor(profileType: ProfileType): AnnouncementAuthor {
	return {
		kind: "unavailable",
		profileType,
		label: "Autore temporaneamente non disponibile",
	};
}

function detailForType(row: AnnouncementQueryRow, type: AnnouncementType) {
	const relation = type === "annuncio_creators" ? "annuncio_creator" : type;
	return firstRelation((row as unknown as Record<string, unknown>)[relation]) ?? {};
}

async function sanitizeAnnouncementTeamNames(supabase: SupabaseClient<Database>, rows: AnnouncementQueryRow[]) {
 const details = rows.flatMap(row => isActiveAnnouncementType(row.tipologia_annuncio)
  ? [{type: row.tipologia_annuncio, detail: detailForType(row, row.tipologia_annuncio), field: row.tipologia_annuncio === "annuncio_staff_sportivo" ? "titolo" as const : "ente" as const}]
  : []);
 const ids = details.flatMap(({type, detail, field}) => experienceTeamReferences(type === "annuncio_arbitro" ? [] : detail.lista_esperienze, field).map(({profileId}) => profileId));
 let teams = new Map<string, PublicTeamProfile>();
 try {
  teams = new Map((await loadPublicTeamProfiles(supabase, ids)).map(team => [team.profileId, team]));
 } catch (error) {
  logQueryError("announcement-team-names", error);
 }
 for (const {type, detail, field} of details) {
  if (type !== "annuncio_arbitro") detail.lista_esperienze = publicTeamExperienceNames(detail.lista_esperienze, teams, field);
  detail.qualifiche_licenze = publicTeamExperienceNames(detail.qualifiche_licenze, teams, "ente");
 }
 return rows;
}

function mapAnnouncement(row: AnnouncementQueryRow): MappedAnnouncement | null {
	if (!isActiveAnnouncementType(row.tipologia_annuncio)) return null;
	if (!availableAnnouncementTypes.includes(row.tipologia_annuncio)) return null;
	const priorityEndsAt = row.priorita_fine_il ? Date.parse(row.priorita_fine_il) : NaN;
	const isPriority = row.livello_annuncio === "prioritario"
		&& row.stato_annuncio === "pubblicato"
		&& row.priorita_attiva
		&& priorityEndsAt > Date.now();
	const type = row.tipologia_annuncio;
	const option = announcementOption(type);
	const detail = detailForType(row, type);
	const locations = announcementLocations(row);
	const content = announcementContent(type, detail, locations, false, row.titolo_annuncio);
	const teamReferences = experienceTeamReferences(type === "annuncio_arbitro" ? [] : detail.lista_esperienze, type === "annuncio_staff_sportivo" ? "titolo" : "ente");
	const searchText = normalizeAnnouncementSearchText([
		content.title,
		content.description,
		option.label,
		content.location,
		...content.searchValues,
		...teamReferences.map(({name}) => name),
		...locations.flatMap(({region, city}) => [region, city ?? ""]),
	].filter(Boolean).join(" "));

	return {
		item: {
			id: row.uuid,
			publicationId: row.gruppo_pubblicazione,
			region: row.regione_pubblicazione,
			type,
			typeLabel: announcementDisplayLabel(type),
			profileType: option.profileType,
			title: content.title,
			description: content.description,
			createdAt: row.creato_il,
			level: row.stato_annuncio === "pubblicato" && row.livello_annuncio === "prioritario" && !isPriority
				? "gratuito"
				: cleanText(row.livello_annuncio, 80),
			isPriority,
			location: content.location,
			facts: content.facts,
			author: anonymousAuthor(option.profileType),
			linkedTeams: [],
		},
		fields: content.fields,
		playerRoles: content.playerRoles,
		filterData: content.filters,
		searchText,
		hasCustomTitle: Boolean(cleanText(row.titolo_annuncio, 50)),
		authorId: isValidAnnouncementId(row.autore_annuncio) ? row.autore_annuncio : null,
		teamReferences,
		previousCategories: [],
		cardProfile: {teamCategory: null, serviceType: null, creatorTypes: [], sportTypes: [], locations: []},
		locations,
	};
}

function normalizedIncludes(values: string[], selected: string) {
	const normalized = normalizeAnnouncementSearchText(selected);
	return values.some((value) => normalizeAnnouncementSearchText(value) === normalized);
}

function matchesDirectoryQuery(
	announcement: MappedAnnouncement,
	query: AnnouncementDirectoryQuery,
	requestedTypes: readonly AnnouncementType[],
) {
	if (!requestedTypes.includes(announcement.item.type)) return false;
	const tokens = normalizeAnnouncementSearchText(query.q).split(/\s+/).filter(Boolean);
	if (tokens.some((token) => !announcement.searchText.includes(token))) return false;
	const {filters} = query;
	const data = announcement.filterData;
	if (filters.regione.length && !filters.regione.some(region => normalizedIncludes(data.regions, region))) return false;
	if (query.types.length !== 1) return true;
	if (filters.tipologia && !normalizedIncludes(data.types, filters.tipologia)) return false;
	if (filters.ruolo && !normalizedIncludes(data.roles, filters.ruolo)) return false;
	if (filters.annoDa && (!data.birthYear || Number(data.birthYear) < Number(filters.annoDa) || Number(data.birthYear) > Number(filters.annoA))) return false;
	if (filters.genere && normalizeAnnouncementSearchText(data.gender ?? "") !== normalizeAnnouncementSearchText(filters.genere)) return false;
	if (filters.categorieRicercate && !normalizedIncludes(data.categories, filters.categorieRicercate)) return false;
	if (filters.figura && !normalizedIncludes(data.figures, filters.figura)) return false;
	return true;
}

function fullName(name: unknown, surname: unknown) {
	return [cleanText(name, 160), cleanText(surname, 160)].filter(Boolean).join(" ") || null;
}

function registeredAuthor(
	row: OfficialAuthorQueryRow,
	profileType: ProfileType,
	profileImages: ReadonlyMap<string, string>,
): AnnouncementAuthor | null {
	if (stateForProfile(row.profile_type_state, profileType).hidden) return null;
	if (profileType === "servizi-consulenze" && !row.localita_profilo.some(location => location.sottoprofilo === profileType)) return null;
	const table = PROFILE_TABLE_BY_TYPE[profileType];
	if (!table) return null;
	const child = relationRecords((row as unknown as Record<string, unknown>)[table])
		.find((candidate) => candidate.nascosto === false);
	if (!child) return null;

	let title: string | null = null;
	if (profileType === "giocatore" || profileType === "staff-sportivo" || profileType === "arbitro") {
		title = fullName(child.nome, child.cognome);
	} else if (profileType === "servizi-consulenze") {
		title = cleanText(child.nome, 160);
	} else if (profileType === "squadra") {
		title = cleanText(child.nome_societa, 160);
	} else if (profileType === "creators") {
		title = cleanText(child.nome_creator, 160);
	} else {
		title = cleanText(child.nome_organizzazione, 160);
	}

	title = publicProfileName(profileType, child.nominativo_anonimo, title);
	if (!title) return null;
	return {
		kind: "registered",
		anonymousName: child.nominativo_anonimo === true,
		profileId: row.uuid,
		profileType,
		title,
		imageUrl: resolvedProfileImageUrl(profileImages, row.uuid, profileType, cleanText(row.link_foto_profilo, 2_000)),
		emailConfirmed: Boolean(row.confermato_il),
		officialVerified: stateForProfile(row.profile_type_state, profileType).verified,
		presentation: cleanText(child.presentazione),
	};
}

function authorMapKey(profileId: string, profileType: ProfileType) {
	return `${profileId}:${profileType}`;
}

function queryErrorCode(error: unknown) {
	return isRecord(error) && typeof error.code === "string" ? error.code : "UNKNOWN";
}

function logQueryError(source: string, error: unknown) {
	console.error("[annunci] Public query failed", {
		source,
		code: queryErrorCode(error),
	});
}

async function loadOfficialAuthors(
	supabase: SupabaseClient<Database>,
	announcements: MappedAnnouncement[],
): Promise<AuthorLoadResult> {
	const requestedTypesById = new Map<string, Set<ProfileType>>();
	for (const announcement of announcements) {
		if (!announcement.authorId) continue;
		const requested = requestedTypesById.get(announcement.authorId) ?? new Set<ProfileType>();
		requested.add(announcement.item.profileType);
		requestedTypesById.set(announcement.authorId, requested);
	}

	const ids = [...requestedTypesById.keys()];
	const authors = new Map<string, AnnouncementAuthor>();
	for (let offset = 0; offset < ids.length; offset += AUTHOR_BATCH_SIZE) {
		const chunk = ids.slice(offset, offset + AUTHOR_BATCH_SIZE);
		const [{data, error}, profileImages] = await Promise.all([
			officialAuthorQuery(supabase).in("uuid", chunk),
			loadProfileImageUrlMap(supabase, chunk),
		]);
		if (error) {
			logQueryError("authors", error);
			return {authors: new Map(), error: true};
		}

		for (const row of data ?? []) {
			const requestedTypes = requestedTypesById.get(row.uuid);
			if (!requestedTypes) continue;
			for (const profileType of requestedTypes) {
				const author = registeredAuthor(row, profileType, profileImages);
				if (author) authors.set(authorMapKey(row.uuid, profileType), author);
			}
		}
	}

	return {authors, error: false};
}

async function loadAnonymousAuthorInfo(supabase: SupabaseClient<Database>, profileId: string | null, profileType: ProfileType): Promise<AnonymousAnnouncementAuthorInfo | null> {
	if (!profileId) return null;
	try {
		const [{data: profile, error: profileError}, {data: locations, error: locationError}] = await Promise.all([
			anonymousAuthorProfileQuery(supabase).eq("uuid", profileId).maybeSingle(),
			supabase.from("localita_profilo").select("regione, citta")
				.eq("uuid_profilo", profileId).eq("sottoprofilo", profileType)
				.order("id", {ascending: true}).limit(1),
		]);
		if (profileError || locationError) {
			logQueryError("anonymous-author", profileError ?? locationError);
			return null;
		}
		if (!profile) return null;
		const table = PROFILE_TABLE_BY_TYPE[profileType];
		const child = table ? relationRecords((profile as unknown as Record<string, unknown> | null)?.[table]).find(row => row.nascosto === false) : null;
		if (!child) return {name: null, location: null, presentation: null};
		const name = profileType === "servizi-consulenze" ? cleanText(child.nome, 160) : ["giocatore", "staff-sportivo", "arbitro"].includes(profileType)
			? fullName(child.nome, child.cognome)
			: cleanText(child.nome_societa ?? child.nome_creator ?? child.nome_organizzazione, 160);
		const firstLocation = locations?.[0];
		return {
			name: publicProfileName(profileType, child.nominativo_anonimo, name),
			anonymousName: child.nominativo_anonimo === true,
			location: [cleanText(firstLocation?.citta, 120), cleanText(firstLocation?.regione, 80)].filter(Boolean).join(", ") || null,
			presentation: cleanText(child.presentazione),
		};
	} catch (error) {
		logQueryError("anonymous-author-unexpected", error);
		return null;
	}
}

async function loadDirectoryProfileFacets(
	supabase: SupabaseClient<Database>,
	announcements: MappedAnnouncement[],
): Promise<{error: boolean}> {
	const profileIds = [...new Set(announcements.flatMap(({authorId, item}) => (
			authorId && item.type === "annuncio_giocatore"
			? [authorId]
			: []
	)))];
	const facetsById = new Map<string, {birthYear: string | null; gender: string | null}>();

	for (let offset = 0; offset < profileIds.length; offset += AUTHOR_BATCH_SIZE) {
		const {data, error} = await directoryProfileFacetQuery(supabase).in("uuid", profileIds.slice(offset, offset + AUTHOR_BATCH_SIZE));
		if (error) {
			logQueryError("directory-profile-facets", error);
			return {error: true};
		}

		for (const row of data ?? []) {
			const player = firstRelation(row.profilo_giocatore);
			facetsById.set(row.uuid, {
				birthYear: player?.nascosto === false ? cleanText(player.anno_nascita, 4) : null,
				gender: player?.nascosto === false ? cleanText(player.genere, 20) : null,
			});
		}
	}

	for (const announcement of announcements) {
		if (!announcement.authorId) continue;
		const facets = facetsById.get(announcement.authorId);
		if (!facets) continue;
		if (announcement.item.type === "annuncio_giocatore") {
			announcement.filterData.birthYear = facets.birthYear;
			announcement.filterData.gender = facets.gender;
		}
	}

	return {error: false};
}

function withLoadedAuthor(
	announcement: MappedAnnouncement,
	authors: Map<string, AnnouncementAuthor>,
	authorsUnavailable = false,
) {
	if (!announcement.authorId) return announcement.item;
	if (authorsUnavailable) {
		return {
			...announcement.item,
			author: unavailableAuthor(announcement.item.profileType),
		};
	}
	const author = authors.get(authorMapKey(
		announcement.authorId,
		announcement.item.profileType,
	));
	if (!author) return announcement.item;
	const hasProfileTitle = announcement.item.type === "annuncio_giocatore"
		|| announcement.item.type === "annuncio_staff_sportivo"
		|| announcement.item.type === "annuncio_arbitro"
		|| announcement.item.type === "annuncio_campo_impianto";
	return {
		...announcement.item,
		...(author.kind === "registered" && hasProfileTitle && !announcement.hasCustomTitle ? {title: author.title} : {}),
		author,
	};
}

function emptyDirectoryResult(error = false): AnnouncementDirectoryResult {
	return {
		announcements: [],
		total: 0,
		currentPage: 1,
		totalPages: 1,
		error,
	};
}

/** Used by private bookmarks; public visibility and DTO allowlists still apply. */
export async function loadPublicAnnouncementsByIds(ids: readonly string[]): Promise<AnnouncementDirectoryItem[]> {
	const supabase = createAdminClient();
	const announcements: AnnouncementDirectoryItem[] = [];
	const uniqueIds = [...new Set(ids)];
	for (let offset = 0; offset < uniqueIds.length; offset += 200) {
		const {data, error} = await publicAnnouncementQuery(supabase).in("uuid", uniqueIds.slice(offset, offset + 200));
		if (error) throw new Error("SAVED_ANNOUNCEMENT_CONTENT_UNAVAILABLE");
		const mapped = (await sanitizeAnnouncementTeamNames(supabase, data ?? [])).map(mapAnnouncement).filter((item): item is MappedAnnouncement => Boolean(item));
		announcements.push(...await hydrateAnnouncementCards(supabase, mapped));
	}
	return announcements;
}

export async function loadLatestPublicAnnouncements(): Promise<LatestAnnouncementsResult> {
	try {
		const supabase = createAdminClient();
		const {data: representatives, error: representativeError} = await supabase.rpc("latest_regional_announcement_ids_v1");
		if (representativeError) throw representativeError;
		const ids = (representatives ?? []).map(item => item.id);
		if (ids.length === 0) return {announcements: [], error: false};

		const {data, error} = await publicAnnouncementQuery(supabase)
			.in("uuid", ids)
			.in("tipologia_annuncio", ACTIVE_ANNOUNCEMENT_TYPES)
			.order("creato_il", {ascending: false, nullsFirst: false})
			.order("uuid", {ascending: false})
			.limit(6);

		if (error) {
			logQueryError("latest", error);
			return {announcements: [], error: true};
		}

		const mapped = (await sanitizeAnnouncementTeamNames(supabase, data ?? []))
			.map(mapAnnouncement)
			.filter((item): item is MappedAnnouncement => Boolean(item));
		const authorResult = await loadOfficialAuthors(supabase, mapped);
		const announcements = mapped
			.map((item) => withLoadedAuthor(item, authorResult.authors, authorResult.error))
			.map((item) => ({
				id: item.id,
				profileType: item.profileType,
				typeLabel: item.typeLabel,
				title: item.title,
				location: item.location,
				createdAt: item.createdAt,
			}));

		return {announcements, error: false};
	} catch (error) {
		logQueryError("latest-unexpected", error);
		return {announcements: [], error: true};
	}
}

async function loadAnnouncementTeams(
	supabase: SupabaseClient<Database>,
	announcements: readonly MappedAnnouncement[],
) {
	const playerAuthorIds = [...new Set(announcements.flatMap((announcement) => (
		announcement.item.type === "annuncio_giocatore" && announcement.authorId
			? [announcement.authorId]
			: []
	)))];
	if (playerAuthorIds.length > 0) {
		const {data, error} = await supabase
			.from("profilo_giocatore")
			.select("uuid_profilo, disponibilita, categoria_attuale, squadra_attuale_id, squadra_attuale_profilo_id, squadra_attuale_nome, squadra_attuale_categoria, squadra_attuale_torneo, squadra_attuale_dal, storico_carriera")
			.in("uuid_profilo", playerAuthorIds);
		if (error) {
			logQueryError("player-linked-teams", error);
		} else {
			const referencesByAuthor = new Map((data ?? []).map((profile) => [
				profile.uuid_profilo,
				experienceTeamReferences(currentPlayerCareer(profile), "titolo"),
			]));
			const categoriesByAuthor = new Map((data ?? []).map(profile => [profile.uuid_profilo, currentPlayerCareer(profile).flatMap(entry => {
				if (!isRecord(entry)) return [];
				const name = cleanText(entry.ente, 120);
				return name ? [name] : [];
			})]));
			for (const announcement of announcements) {
				if (announcement.item.type !== "annuncio_giocatore" || !announcement.authorId) continue;
				announcement.teamReferences = referencesByAuthor.get(announcement.authorId) ?? [];
				announcement.previousCategories = [...new Set(categoriesByAuthor.get(announcement.authorId) ?? [])];
			}
		}
	}
	const ids = announcements.flatMap(({teamReferences}) => teamReferences.map(({profileId}) => profileId));
	try {
		const teams = await loadPublicTeamProfiles(supabase, ids);
		return new Map<string, PublicTeamProfile>(teams.map((team) => [team.profileId, team]));
	} catch (error) {
		logQueryError("linked-teams", error);
		return new Map<string, PublicTeamProfile>();
	}
}

async function loadAnnouncementCardProfiles(supabase: SupabaseClient<Database>, announcements: readonly MappedAnnouncement[]) {
	const byAuthor = new Map<string, MappedAnnouncement[]>();
	for (const announcement of announcements) {
		const {authorId, item: {profileType}} = announcement;
		if (!authorId || !["squadra", "servizi-consulenze", "creators"].includes(profileType)) continue;
		const items = byAuthor.get(authorId) ?? [];
		items.push(announcement);
		byAuthor.set(authorId, items);
	}
	const ids = [...byAuthor.keys()];
	for (let offset = 0; offset < ids.length; offset += AUTHOR_BATCH_SIZE) {
		const {data, error} = await supabase.from("profilo").select(`
			uuid,
			profilo_squadra(nascosto, categoria_attuale, torneo_attuale_nome, tipologie_sport),
			profilo_servizi_consulenze(nascosto, specializzazioni),
			profilo_creator(nascosto, tipologia_contenuti),
			localita_profilo(sottoprofilo, regione, citta)
		`).eq("nascosto", false).in("uuid", ids.slice(offset, offset + AUTHOR_BATCH_SIZE));
		if (error) { logQueryError("announcement-card-profiles", error); continue; }
		for (const raw of data ?? []) {
			const row = raw as unknown as Record<string, unknown>;
			const team = firstRelation(row.profilo_squadra);
			const service = firstRelation(row.profilo_servizi_consulenze);
			const creator = firstRelation(row.profilo_creator);
			const profileLocations = relationRecords(row.localita_profilo).flatMap(location => {
				const region = cleanText(location.regione, 100);
				return region && typeof location.sottoprofilo === "string" ? [{region, city: cleanText(location.citta, 100), sottoprofilo: location.sottoprofilo}] : [];
			});
			for (const announcement of byAuthor.get(raw.uuid) ?? []) {
				const profileType = announcement.item.profileType;
				announcement.cardProfile = {
					teamCategory: profileType === "squadra" && team?.nascosto === false ? currentCategoryLabel(cleanText(team.categoria_attuale, 160), cleanText(team.torneo_attuale_nome, 120)) : null,
					serviceType: profileType === "servizi-consulenze" && service?.nascosto === false ? cleanText(service.specializzazioni, 160) : null,
					creatorTypes: profileType === "creators" && creator?.nascosto === false ? (cleanText(creator.tipologia_contenuti, 300)?.split(/[,;|]/).map(value => value.trim()).filter(Boolean) ?? []) : [],
					sportTypes: profileType === "squadra" && team?.nascosto === false && Array.isArray(team.tipologie_sport) ? team.tipologie_sport.flatMap(value => typeof value === "string" ? [value] : []) : [],
					locations: profileLocations.filter(location => location.sottoprofilo === profileType).map(({region, city}) => ({region, city})),
				};
			}
		}
	}
}

function withLoadedRelations(
	announcement: MappedAnnouncement,
	authors: Map<string, AnnouncementAuthor>,
	teams: Map<string, PublicTeamProfile>,
	authorsUnavailable = false,
) {
	return publicContactProjection({
		...withLoadedAuthor(announcement, authors, authorsUnavailable),
		region: announcement.item.type === "annuncio_squadra_cerca_sponsor"
			? [...new Set(announcement.cardProfile.locations.map(item => item.region))].length === 1 ? announcement.cardProfile.locations[0].region : null
			: announcement.item.region ?? ([...new Set(announcement.locations.map(item => item.region))].length === 1 ? announcement.locations[0]?.region ?? null : null),
		linkedTeams: announcement.teamReferences.map((reference) => teams.get(reference.profileId) ?? {profileId: reference.profileId, name: "Squadra"}),
		cardRows: buildAnnouncementCardRows({
			type: announcement.item.type,
			fields: announcement.fields,
			locations: ["annuncio_squadra_cerca_sponsor", "annuncio_servizi_consulenze"].includes(announcement.item.type) && announcement.locations.length === 0 ? announcement.cardProfile.locations : announcement.locations,
			profile: announcement.cardProfile,
			previousCategories: announcement.previousCategories,
		}),
	});
}

const RELATED_ANNOUNCEMENT_TYPES: Record<AnnouncementType, readonly AnnouncementType[]> = {
	annuncio_giocatore: ["annuncio_squadra_cerca_giocatore"],
	annuncio_squadra_cerca_giocatore: ["annuncio_giocatore"],
	annuncio_staff_sportivo: ["annuncio_squadra_cerca_staff"],
	annuncio_squadra_cerca_staff: ["annuncio_staff_sportivo"],
	annuncio_squadra_cerca_partita: ["annuncio_squadra_cerca_partita", "annuncio_campo_impianto"],
	annuncio_squadra_cerca_sponsor: [],
	annuncio_arbitro: ["annuncio_torneo_evento", "annuncio_squadra_cerca_partita"],
	annuncio_torneo_evento: ["annuncio_arbitro", "annuncio_campo_impianto"],
	annuncio_campo_impianto: ["annuncio_torneo_evento", "annuncio_squadra_cerca_partita"],
	annuncio_servizi_consulenze: ["annuncio_squadra_cerca_staff", "annuncio_torneo_evento"],
	annuncio_creators: ["annuncio_torneo_evento"]
};

export async function loadRelatedPublicAnnouncements(
	sourceId: string,
	sourceType: AnnouncementType,
	sourceRegions: readonly string[],
	sourcePublicationId?: string | null,
): Promise<AnnouncementDirectoryItem[]> {
	const relatedTypes = RELATED_ANNOUNCEMENT_TYPES[sourceType];
	if (relatedTypes.length === 0) return [];

	try {
		const supabase = createAdminClient();
		let request = publicAnnouncementQuery(supabase).in("tipologia_annuncio", relatedTypes).neq("uuid", sourceId);
		if (sourcePublicationId) request = request.or(`gruppo_pubblicazione.is.null,gruppo_pubblicazione.neq.${sourcePublicationId}`);
		const {data, error} = await request
			.order("creato_il", {ascending: false, nullsFirst: false})
			.order("uuid", {ascending: false})
			.limit(100);
		if (error) {
			logQueryError("related", error);
			return [];
		}

		const normalizedRegions = new Set(sourceRegions.map(normalizeAnnouncementSearchText));
		const mapped = (await sanitizeAnnouncementTeamNames(supabase, data ?? []))
			.map(mapAnnouncement)
			.filter((item): item is MappedAnnouncement => Boolean(item))
			.sort((left, right) => {
				const leftLocal = left.filterData.regions.some((region) => normalizedRegions.has(normalizeAnnouncementSearchText(region)));
				const rightLocal = right.filterData.regions.some((region) => normalizedRegions.has(normalizeAnnouncementSearchText(region)));
				return Number(rightLocal) - Number(leftLocal);
			})
			.slice(0, 3);
		return await hydrateAnnouncementCards(supabase, mapped);
	} catch (error) {
		logQueryError("related-unexpected", error);
		return [];
	}
}

async function hydrateAnnouncementCards(supabase: SupabaseClient<Database>, page: MappedAnnouncement[]) {
	const [authorResult, teams] = await Promise.all([
		loadOfficialAuthors(supabase, page),
		loadAnnouncementTeams(supabase, page),
		loadAnnouncementCardProfiles(supabase, page),
	]);
	return page.map(item => withLoadedRelations(item, authorResult.authors, teams, authorResult.error));
}

function isDirectoryRow(row: unknown): row is AnnouncementQueryRow {
	return isRecord(row) && typeof row.uuid === "string" && isValidAnnouncementId(row.uuid)
		&& typeof row.tipologia_annuncio === "string" && isActiveAnnouncementType(row.tipologia_annuncio)
		&& availableAnnouncementTypes.includes(row.tipologia_annuncio)
		&& row.stato_annuncio === "pubblicato" && row.nascosto === false && row.privato === false
		&& Array.isArray(row.localita_annuncio)
		&& (row[row.tipologia_annuncio] === null || isRecord(row[row.tipologia_annuncio]));
}

async function sqlDirectoryPage(supabase: SupabaseClient<Database>, query: AnnouncementDirectoryQuery, types: ActiveAnnouncementType[]) {
	const entries = query.types.length === 1 ? getAnnouncementFilterEntries(query.filters) : [];
	const filters = Object.fromEntries(entries.filter(([key]) => key !== "regione" && key !== "ricercaSquadra")
		.map(([key, value]) => [key, normalizeAnnouncementSearchText(value)]));
	const {data, error} = await supabase.rpc("announcement_directory_v1", {
		p_types: types, p_tokens: normalizeAnnouncementSearchText(query.q).split(/\s+/).filter(Boolean),
		p_filters: filters, p_regions: query.filters.regione.map(normalizeAnnouncementSearchText),
		p_page: query.page, p_last_year: new Date().getFullYear(),
		p_labels: Object.fromEntries(types.map(type => [type, announcementOption(type).label])),
	});
	if (error) throw error;
	if (!isRecord(data) || typeof data.total !== "number" || !Number.isSafeInteger(data.total) || data.total < 0
		|| !isRecord(data.regionCounts) || !Array.isArray(data.rows)) throw new Error("Risposta directory non valida");
	const totalPages = Math.max(1, Math.ceil(data.total / ANNOUNCEMENTS_PER_PAGE));
	const currentPage = Math.min(query.page, totalPages);
	const rows: unknown[] = data.rows;
	if (data.currentPage !== currentPage || rows.length !== Math.min(ANNOUNCEMENTS_PER_PAGE, data.total - (currentPage - 1) * ANNOUNCEMENTS_PER_PAGE)
		|| !rows.every(isDirectoryRow)) throw new Error("Pagina directory non valida");
	const regionCounts: Record<string, number> = Object.create(null);
	for (const [region, count] of Object.entries(data.regionCounts)) {
		if (typeof count !== "number" || !Number.isSafeInteger(count) || count < 1) throw new Error("Conteggio regionale non valido");
		regionCounts[region] = count;
	}
	const page = rows.map(mapAnnouncement).filter((item): item is MappedAnnouncement => item !== null);
	return {announcements: await hydrateAnnouncementCards(supabase, page), total: data.total, currentPage, totalPages,
		regionCounts: {...regionCounts}, error: false};
}

export async function loadPublicAnnouncementDirectory(
	query: AnnouncementDirectoryQuery,
): Promise<AnnouncementDirectoryResult> {
	try {
		const supabase = createAdminClient();
		const requestedTypes = getAnnouncementStorageTypes(query).filter(isActiveAnnouncementType);
		if (requestedTypes.length === 0) return emptyDirectoryResult(false);
		const requiresClientFiltering = Boolean(query.q)
			|| getAnnouncementFilterEntries(query.filters)
				.some(([key]) => key !== "ricercaSquadra");

		if (!requiresClientFiltering) {
			async function fetchPage(page: number) {
				const from = (page - 1) * ANNOUNCEMENTS_PER_PAGE;
				return publicAnnouncementQuery(supabase, {count: "exact"})
					.in("tipologia_annuncio", requestedTypes)
					.order("priorita_attiva", {ascending: false})
					.order("creato_il", {ascending: false, nullsFirst: false})
					.order("uuid", {ascending: false})
					.range(from, from + ANNOUNCEMENTS_PER_PAGE - 1);
			}

			let pageResult = await fetchPage(query.page);
			if (pageResult.error) {
				logQueryError("directory-page", pageResult.error);
				return emptyDirectoryResult(true);
			}

			const total = pageResult.count ?? 0;
			const totalPages = Math.max(1, Math.ceil(total / ANNOUNCEMENTS_PER_PAGE));
			const currentPage = Math.min(query.page, totalPages);
			if (currentPage !== query.page) {
				pageResult = await fetchPage(currentPage);
				if (pageResult.error) {
					logQueryError("directory-last-page", pageResult.error);
					return emptyDirectoryResult(true);
				}
			}

			const page = (await sanitizeAnnouncementTeamNames(supabase, pageResult.data ?? []))
				.map(mapAnnouncement)
				.filter((item): item is MappedAnnouncement => Boolean(item));
			return {
				announcements: await hydrateAnnouncementCards(supabase, page),
				total,
				currentPage,
				totalPages,
				error: false,
			};
		}

		if (process.env.ANNOUNCEMENT_DIRECTORY_READER === "sql") {
			return await sqlDirectoryPage(supabase, query, requestedTypes);
		}

		const rows: AnnouncementQueryRow[] = [];

		for (let offset = 0; ; offset += ANNOUNCEMENT_BATCH_SIZE) {
			const {data, error} = await publicAnnouncementQuery(supabase)
				.in("tipologia_annuncio", requestedTypes)
				.order("priorita_attiva", {ascending: false})
				.order("creato_il", {ascending: false, nullsFirst: false})
				.order("uuid", {ascending: false})
				.range(offset, offset + ANNOUNCEMENT_BATCH_SIZE - 1);
			if (error) {
				logQueryError("directory", error);
				return emptyDirectoryResult(true);
			}

			const batch = data ?? [];
			rows.push(...batch);
			if (batch.length < ANNOUNCEMENT_BATCH_SIZE) break;
		}

		const mappedRows = (await sanitizeAnnouncementTeamNames(supabase, rows))
			.map(mapAnnouncement)
			.filter((item): item is MappedAnnouncement => Boolean(item));
		if ((query.filters.annoDa || query.filters.genere)
			&& (await loadDirectoryProfileFacets(supabase, mappedRows)).error) {
			return emptyDirectoryResult(true);
		}

		const regionQuery = {...query, filters: {...query.filters, regione: []}};
		const regionalCandidates = mappedRows.filter(item => matchesDirectoryQuery(item, regionQuery, requestedTypes));
		const regionCounts = countDirectoryRegions(regionalCandidates, item => item.filterData.regions);
		const filtered = regionalCandidates.filter(item => matchesDirectoryQuery(item, query, requestedTypes));
		const total = filtered.length;
		const totalPages = Math.max(1, Math.ceil(total / ANNOUNCEMENTS_PER_PAGE));
		const currentPage = Math.min(query.page, totalPages);
		const start = (currentPage - 1) * ANNOUNCEMENTS_PER_PAGE;
		const page = filtered.slice(start, start + ANNOUNCEMENTS_PER_PAGE);
		return {
			regionCounts,
			announcements: await hydrateAnnouncementCards(supabase, page),
			total,
			currentPage,
			totalPages,
			error: false,
		};
	} catch (error) {
		logQueryError("directory-unexpected", error);
		return emptyDirectoryResult(true);
	}
}

async function loadSimilarPublicAnnouncements(supabase: SupabaseClient<Database>, id: string, type: AnnouncementType, publicationId?: string | null) {
	try {
		let request = publicAnnouncementQuery(supabase).eq("tipologia_annuncio", type).neq("uuid", id);
		if (publicationId) request = request.or(`gruppo_pubblicazione.is.null,gruppo_pubblicazione.neq.${publicationId}`);
		const {data, error} = await request
			.order("creato_il", {ascending: false, nullsFirst: false})
			.order("uuid", {ascending: false}).limit(6);
		if (error) throw error;
		const mapped = (await sanitizeAnnouncementTeamNames(supabase, data ?? [])).map(mapAnnouncement).filter((item): item is MappedAnnouncement => Boolean(item));
		return {announcements: await hydrateAnnouncementCards(supabase, mapped), unavailable: false};
	} catch (error) {
		logQueryError("similar", error);
		return {announcements: [], unavailable: true};
	}
}

export async function loadPublicProfileAnnouncements(
	supabase: SupabaseClient<Database>,
	profileId: string,
	profileType: ProfileType,
): Promise<{announcements: AnnouncementDirectoryItem[]; announcementCount: number | null; unavailable: boolean}> {
	const allowedTypes = PROFILE_ANNOUNCEMENT_TYPES[profileType];

	try {
		const {data, error, count} = await publicAnnouncementQuery(supabase, {count: "exact"})
			.eq("autore_annuncio", profileId)
			.in("tipologia_annuncio", allowedTypes)
			.order("creato_il", {ascending: false, nullsFirst: false})
			.order("uuid", {ascending: false})
			.limit(4);
		if (error) {
			logQueryError("profile-announcements", error);
			return {announcements: [], announcementCount: null, unavailable: true};
		}

		const mapped = (await sanitizeAnnouncementTeamNames(supabase, data ?? [])).map(mapAnnouncement).filter((item): item is MappedAnnouncement => Boolean(item));
		return {
			announcements: await hydrateAnnouncementCards(supabase, mapped),
			announcementCount: count,
			unavailable: false,
		};
	} catch (error) {
		logQueryError("profile-announcements-unexpected", error);
		return {announcements: [], announcementCount: null, unavailable: true};
	}
}

async function loadAnnouncementSaveCount(supabase: SupabaseClient<Database>, id: string): Promise<number | null> {
	try {
		// Aggregate only: never return the identities of users who saved an announcement.
		const {count, error} = await supabase.from("annuncio_salvato")
			.select("uuid_annuncio", {count: "exact", head: true}).eq("uuid_annuncio", id);
		if (error) throw error;
		return count;
	} catch (error) {
		logQueryError("save-count", error);
		return null;
	}
}

const loadAnnouncementDetailBase = cache(async (id: string) => {
	if (!isValidAnnouncementId(id)) return {status: "not-found" as const};

	try {
		const supabase = createAdminClient();
		const {data, error} = await announcementContentQuery(supabase)
			.eq("uuid", id)
			.maybeSingle();
		if (error) {
			logQueryError("detail", error);
			return {status: "error" as const};
		}
		if (!data || !isActiveAnnouncementType(data.tipologia_annuncio)) {
			return {status: "not-found" as const};
		}

		await sanitizeAnnouncementTeamNames(supabase, [data]);
		const mapped = mapAnnouncement(data);
		if (!mapped) return {status: "not-found" as const};
		const content = announcementContent(mapped.item.type, detailForType(data, mapped.item.type), announcementLocations(data), true, data.titolo_annuncio);
		return {status: "success" as const, id, supabase, data, mapped, content};
	} catch (error) {
		logQueryError("detail-unexpected", error);
		return {status: "error" as const};
	}
});

type AnnouncementDetailBase = Extract<Awaited<ReturnType<typeof loadAnnouncementDetailBase>>, {status: "success"}>;

const loadAnnouncementHeading = cache(async ({id, supabase, mapped, data, content}: AnnouncementDetailBase) => {
	try {
		const [authorResult, mediaResult] = await Promise.all([
			loadOfficialAuthors(supabase, [mapped]),
			supabase.from("media_annuncio").select("id")
				.eq("uuid_annuncio", id).like("formato_media", "image/%").limit(1),
		]);
		if (mediaResult.error) logQueryError("share-image", mediaResult.error);
		const shareImageUrl = !mediaResult.error && mediaResult.data?.length
			? `/api/metadata/annuncio-immagine?${new URLSearchParams({id}).toString()}`
			: null;
		return {
			status: "success" as const,
			authorResult,
			announcement: {
				...withLoadedAuthor(mapped, authorResult.authors, authorResult.error),
				location: content.location,
				isListed: isAnnouncementListed(data.stato_annuncio, data.nascosto, data.privato),
				moderationStatus: data.stato_annuncio,
				shareImageUrl,
			},
		};
	} catch (error) {
		logQueryError("detail-heading", error);
		return {status: "error" as const};
	}
});

export async function loadPublicAnnouncementMetadata(id: string) {
	const base = await loadAnnouncementDetailBase(id);
	if (base.status !== "success") return {status: base.status};
	const heading = await loadAnnouncementHeading(base);
	if (heading.status !== "success") return {status: heading.status};
	const {title, description, typeLabel, location, author, moderationStatus, isListed, shareImageUrl} = heading.announcement;
	return {status: "success" as const, announcement: publicContactProjection({
		title, description, typeLabel, location, author, moderationStatus, isListed, shareImageUrl,
	})};
}

export async function loadPublicAnnouncementDetail(id: string): Promise<AnnouncementDetailResult> {
	try {
		const base = await loadAnnouncementDetailBase(id);
		if (base.status !== "success") return {status: base.status};
		const {supabase, data, mapped, content} = base;
		const isListed = isAnnouncementListed(data.stato_annuncio, data.nascosto, data.privato);
		// Linked-team hydration mutates the item used by the page. The shared
		// query result remains available to metadata independently of that work.
		const pageItem = {...mapped};
		const authorDetails = loadAnnouncementHeading(base).then(async heading => {
			if (heading.status !== "success") return null;
			const {author} = heading.announcement;
			const [anonymousAuthorInfo, authorProfile] = await Promise.all([
				author.kind === "anonymous" ? loadAnonymousAuthorInfo(supabase, mapped.authorId, mapped.item.profileType) : null,
				loadAnnouncementAuthorProfile(supabase, mapped.authorId, author),
			]);
			return {heading, anonymousAuthorInfo, authorProfile};
		});
		const [details, linkedTeams, linkResult, saveCount, similar] = await Promise.all([
			authorDetails,
			loadAnnouncementTeams(supabase, [pageItem]),
			supabase.from("link_social_annuncio").select("sublink").eq("uuid_annuncio", data.uuid)
				.eq("piattaforma", "link_annuncio").order("id", {ascending: true}).limit(1).maybeSingle(),
			isListed ? loadAnnouncementSaveCount(supabase, id) : null,
			loadSimilarPublicAnnouncements(supabase, id, mapped.item.type, mapped.item.publicationId),
		]);
		if (!details) return {status: "error"};
		const {heading, anonymousAuthorInfo, authorProfile} = details;
		if (linkResult.error) logQueryError("detail-link", linkResult.error);
		const announcementLink = linkResult.error ? null : validExternalAnnouncementLink(linkResult.data?.sublink);
		const announcement = withLoadedRelations(pageItem, heading.authorResult.authors, linkedTeams, heading.authorResult.error);
		const sections = buildAnnouncementDetailSections({
			type: announcement.type, fields: content.fields, facts: content.facts,
			locations: content.locations, authorProfile, raw: detailForType(data, announcement.type),
		});
		return {
			status: "success",
			announcement: publicContactProjection({
				...announcement,
				authorProfile,
				sections,
				summarySections: buildAnnouncementSummarySections({type: announcement.type, ...content, authorProfile, raw: detailForType(data, announcement.type)}),
				anonymousAuthorInfo,
				moderationStatus: data.stato_annuncio,
				isListed,
				announcementLink,
				shareImageUrl: heading.announcement.shareImageUrl,
				location: content.location,
				locations: content.locations,
				facts: content.facts,
				fields: content.fields,
				saveCount,
				similarAnnouncements: similar.announcements,
				similarAnnouncementsUnavailable: similar.unavailable,
				...(mapped.playerRoles ? {playerRoles: mapped.playerRoles} : {}),
			}),
		};
	} catch (error) {
		logQueryError("detail-unexpected", error);
		return {status: "error"};
	}
}

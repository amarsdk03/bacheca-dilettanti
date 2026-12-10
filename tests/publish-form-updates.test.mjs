import assert from "node:assert/strict";
import {existsSync, readFileSync} from "node:fs";
import {createRequire} from "node:module";
import path from "node:path";
import {test} from "node:test";
import React from "react";
import {renderToStaticMarkup} from "react-dom/server";
import ts from "typescript";

const root = path.resolve(import.meta.dirname, "..");
const require = createRequire(import.meta.url);
function sourceLoader(overrides = {}) {
	const cache = new Map();
	function load(file) {
		if (cache.has(file)) return cache.get(file).exports;
		const loaded = {exports: {}};
		cache.set(file, loaded);
		const {outputText} = ts.transpileModule(readFileSync(file, "utf8"), {fileName: file, compilerOptions: {module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022, jsx: ts.JsxEmit.ReactJSX, esModuleInterop: true}});
		new Function("require", "module", "exports", outputText)((specifier) => {
			if (Object.hasOwn(overrides, specifier)) return overrides[specifier];
			if (specifier === "server-only") return {};
			if (specifier.startsWith("@bacheca/announcements/")) {
        const name=specifier.slice("@bacheca/announcements/".length).replace("publication/","ui/publication/");
        const base=path.join(root,"packages/announcements/src",name);
        return load([base,base+".ts",base+".tsx"].find(existsSync));
      }
      if (specifier.startsWith("@bacheca/ui/")) return load(require.resolve(specifier));
      if (!specifier.startsWith("@/") && !specifier.startsWith(".")) return require(specifier);
			const base = specifier.startsWith("@/") ? path.join(root, "apps/web/src", specifier.slice(2)) : path.resolve(path.dirname(file), specifier);
			return load([base, `${base}.ts`, `${base}.tsx`].find(candidate => existsSync(candidate)));
		}, loaded, loaded.exports);
		return loaded.exports;
	}
	return relative => load(path.join(root, relative));
}

const load = sourceLoader();
const model = load("apps/web/src/features/pubblica-annuncio/publish-model.ts");
const {parsePublishPayload} = load("apps/web/src/features/pubblica-annuncio/server/validation.ts");
const {announcementContent} = load("apps/web/src/features/annunci/announcement-content.ts");

function payload(type, teamSubtype, detail) {
	return {version: model.PUBLISH_PAYLOAD_VERSION, submissionId: "11111111-1111-4111-8111-111111111111", visibility: "gratuito", profileType: type, teamSubtype, anonymousProfile: null, profileUpdate: null, announcement: {
		type: model.getDatabaseAnnouncementType(type, teamSubtype), title: "", detail, locations: [{regione: "Lazio", citta: null}], contacts: {email: "author@example.test", phone: ""}, extras: {genericLink: ""},
	}, consents: {dataConfirmed: true, termsAccepted: true, privacyAccepted: true, newsletterSubscribed: false}};
}

function profileLocationPayload(type, registered, locations) {
	const {createProfileDrafts} = load("apps/web/src/features/profilo/profile-model.ts");
	const {createProfileSocialLinks} = load("apps/web/src/features/profilo/profile-social-links.ts");
	const {TEAM_CATEGORY_OPTIONS} = load("apps/web/src/features/profilo/team-category-catalog.ts");
	const profiles = createProfileDrafts();
	for (const person of ["giocatore", "staff-sportivo", "arbitro"]) {
		Object.assign(profiles[person], {nome: "Ada", anno_nascita: "1990", mese_nascita: "Marzo", giorno_nascita: "15"});
	}
	Object.assign(profiles.giocatore, {genere: "Donna", disponibilita: "svincolato", tipologie_sport: ["Calcio 11"], ruoli_sport: {principali: ["Difensore"], specifici: []}});
	profiles["staff-sportivo"].figure_professionali = ["Allenatore"];
	Object.assign(profiles.squadra, {nome_societa: "Squadra Test", tipologie_sport: ["Calcio 11"], categoria_attuale: TEAM_CATEGORY_OPTIONS[0].value});
	profiles.creators.nome_creator = "Creator Test";
	Object.assign(profiles["servizi-consulenze"], {nome: "Studio Test", contatto_email: "studio@example.com"});
	for (const organization of ["torneo-evento", "campi-impianti-sportivi"]) {
		Object.assign(profiles[organization], {nome_organizzazione: "Organizzazione Test", tipologie_sport: ["Calcio 11"]});
	}
	const drafts = model.createAnnouncementDetailsDrafts();
	drafts.giocatore.categorie_ricercate = ["Qualsiasi"];
	drafts.staffSportivo.tipologie_sport = ["Calcio 11"];
	drafts.arbitro.tipologie_sport = ["Calcio 11"];
	Object.assign(drafts.squadraCercaStaff, {figure_ricercate: ["Allenatore"], requisiti: "Esperienza"});
	const subtype = type === "squadra" ? "cerca-staff" : null;
	const request = payload(type, subtype, model.getAnnouncementDetail(type, subtype, drafts));
	request.announcement.contacts.email = "pubblico@example.com";
	request[registered ? "profileUpdate" : "anonymousProfile"] = {type, draft: profiles[type], locations, socialLinks: createProfileSocialLinks()[type]};
	return request;
}

test("publication requires a private contact in the profile step for both author modes", () => {
	for (const registered of [true, false]) {
		const request = profileLocationPayload("giocatore", registered, [{regione: "Lazio", citta: null}]);
		request.announcement.contacts = {email: "", phone: ""};
		assert.throws(() => parsePublishPayload(request, registered), error => error.step === 2 && /contatto/.test(error.message));
	}
});

test("publication accepts foreign profile locations for guests and registered profile updates", () => {
	for (const type of ["giocatore", "staff-sportivo", "arbitro", "squadra"]) {
		for (const registered of [false, true]) {
			for (const location of [{regione: "Estero", citta: null}, {regione: " Estero ", citta: " Parigi "}, {regione: "Lazio", citta: " Roma "}]) {
				const request = profileLocationPayload(type, registered, [location]);
				const normalized = parsePublishPayload(request, registered);
				assert.deepEqual(registered ? normalized.profileUpdate.locations : normalized.profileLocations, [{regione: location.regione.trim(), citta: location.citta?.trim() ?? null}], `${type}, registered=${registered}`);
				assert.deepEqual(normalized.announcementLocations, [{regione: "Lazio", citta: null}]);
			}
		}
	}
});

test("publication still rejects invalid profile regions, duplicate locations and foreign announcement areas", () => {
	for (const registered of [false, true]) {
		for (const locations of [[{regione: "Regione inesistente", citta: null}], [{regione: "Estero", citta: "Parigi"}, {regione: "Estero", citta: " Parigi "}]]) {
			assert.throws(() => parsePublishPayload(profileLocationPayload("giocatore", registered, locations), registered), error => error.step === 2 && /regione italiana valida|duplicate/.test(error.message));
		}
		const request = profileLocationPayload("giocatore", registered, [{regione: "Estero", citta: null}]);
		request.announcement.locations = [{regione: "Estero", citta: "Parigi"}];
		assert.throws(() => parsePublishPayload(request, registered), error => error.step === 3 && /regione italiana valida/.test(error.message));
	}
});

test("publication keeps foreign profile locations unavailable to other profile types", () => {
	for (const type of ["creators", "servizi-consulenze", "torneo-evento", "campi-impianti-sportivi"]) {
		for (const registered of [false, true]) {
			if (!registered && ["creators", "servizi-consulenze"].includes(type)) continue;
			const request = profileLocationPayload(type, registered, [{regione: "Estero", citta: "Parigi"}]);
			assert.throws(() => parsePublishPayload(request, registered), error => error.step === 2 && /regione italiana valida/.test(error.message), `${type}, registered=${registered}`);
		}
	}
});

test("player categories are required while additional announcement information is optional", () => {
	const drafts = model.createAnnouncementDetailsDrafts();
	const detail = model.getAnnouncementDetail("giocatore", null, drafts);
	const request = payload("giocatore", null, detail);
	assert.throws(() => parsePublishPayload(request, true));
	assert.match(model.getAnnouncementValidationErrors("giocatore", null, drafts, request.announcement.locations, request.announcement.contacts, undefined, "", true).playerCategories, /categoria/);
	for (const category of ["Qualsiasi", "Calcio a 11 maschile::Eccellenza"]) {
		drafts.giocatore.categorie_ricercate = [category];
		request.announcement.detail = model.getAnnouncementDetail("giocatore", null, drafts);
		assert.equal(parsePublishPayload(request, true).detail.descrizione_aggiuntiva, null);
		assert.equal(model.getAnnouncementValidationErrors("giocatore", null, drafts, request.announcement.locations, request.announcement.contacts, undefined, "", true).playerCategories, undefined);
	}
});

test("team categories follow the selected sport and referee history stays free text", () => {
	const {teamCategoryGroupsForSport, isTeamCategoryForSport} = load("apps/web/src/features/profilo/team-category-catalog.ts");
	const {createProfileDrafts} = load("apps/web/src/features/profilo/profile-model.ts");
	const {createProfileSocialLinks} = load("apps/web/src/features/profilo/profile-social-links.ts");
	const {parseProfileEditorPayload} = load("apps/web/src/features/registrati/server/registration.ts");
	const drafts = createProfileDrafts();
	const parse = type => parseProfileEditorPayload({type, draft: drafts[type], locations: [{regione: "Lazio", citta: "Roma"}], socialLinks: createProfileSocialLinks()[type]});
	drafts.squadra.nome_societa = "Test";
	assert.equal(teamCategoryGroupsForSport("").length, 8);
	for (const size of [11, 8, 7, 5]) {
		const sport = `Calcio ${size}`;
		assert.equal(teamCategoryGroupsForSport(sport).length, 2);
		for (const gender of ["maschile", "femminile"]) {
			const category = `Calcio a ${size} ${gender}::Tornei`;
			assert.ok(isTeamCategoryForSport(category, sport));
			assert.equal(isTeamCategoryForSport(category, `Calcio ${size === 11 ? 5 : 11}`), false);
			drafts.squadra.tipologie_sport = [sport]; drafts.squadra.categoria_attuale = category;
			assert.equal(parse("squadra").draft.categoria_attuale, category);
		}
	}
	drafts.squadra.tipologie_sport = ["Calcio 11"];
	assert.throws(() => parse("squadra"));
	drafts.arbitro = {...drafts.arbitro, nome: "Test", anno_nascita: "1990", mese_nascita: "Gennaio", giorno_nascita: "01", lista_esperienze: [{id: "test", titolo: "Prima Categoria e Juniores", ente: "CSI", periodoDa: "2020", periodoA: "oggi", squadraProfiloId: "11111111-1111-4111-8111-111111111111", squadraIstanzaId: 1}]};
	const history = parse("arbitro").draft.lista_esperienze[0];
	assert.equal(history.titolo, "Prima Categoria e Juniores");
	assert.equal(history.ente, "CSI");
	assert.equal(history.squadraProfiloId, null);
	assert.equal(history.squadraIstanzaId, null);
	drafts.giocatore = {...drafts.giocatore, nome: "Test", anno_nascita: "1990", mese_nascita: "Gennaio", giorno_nascita: "01", genere: "Uomo", disponibilita: "svincolato", tipologie_sport: ["Calcio 11"], ruoli_sport: {principali: ["Difensore"], specifici: []}, richiede_caricamento_highlights: true};
	assert.throws(() => parse("giocatore"));
});

test("opponent free text and optional team group survive draft serialization and server normalization", () => {
	const drafts = model.createAnnouncementDetailsDrafts();
	drafts.squadraCercaPartita.gruppo_squadra = "  Allievi  ";
	drafts.squadraCercaPartita.categorie_avversario = " Categoria fuori catalogo ";
	const detail = model.getAnnouncementDetail("squadra", "cerca-partite-amichevoli", drafts);
	assert.deepEqual(detail.categorie_avversario, ["Categoria fuori catalogo"]);
	const request = payload("squadra", "cerca-partite-amichevoli", detail);
	const normalized = parsePublishPayload(request, true);
	assert.deepEqual(normalized.detail.categorie_avversario, ["Categoria fuori catalogo"]);
	assert.equal(normalized.detail.gruppo_squadra, "Allievi");
	assert.equal(detail.gruppo_squadra, "  Allievi  ", "normalization must not mutate the submitted detail");
	for (const value of [["Prima", "Seconda"], [], [" "], ["x".repeat(161)]]) {
		assert.throws(() => parsePublishPayload({...request, announcement: {...request.announcement, detail: {...detail, categorie_avversario: value}}}, true));
	}
	const errors = model.getAnnouncementValidationErrors("squadra", "cerca-partite-amichevoli", {...drafts, squadraCercaPartita: {...drafts.squadraCercaPartita, categorie_avversario: " "}}, request.announcement.locations, request.announcement.contacts, undefined, "", true);
	assert.match(errors.matchCategories, /categoria avversario/);
});

test("money fields accept zero and typed cents, rejecting negatives and excess precision", () => {
	const drafts = model.createAnnouncementDetailsDrafts();
	for (const amount of ["", "0", "12,50", "12.50", "105"]) {
		drafts.squadraCercaStaff = {...drafts.squadraCercaStaff, figure_ricercate: ["Allenatore"], requisiti: "Esperienza", compenso_mensile: amount};
		const normalized = parsePublishPayload(payload("squadra", "cerca-staff", drafts.squadraCercaStaff), true);
		assert.equal(normalized.detail.compenso_mensile, amount ? Number(amount.replace(",", ".")) : null);
	}
	for (const amount of ["-1", "12.501", "100000000"]) {
		assert.throws(() => parsePublishPayload(payload("squadra", "cerca-staff", {...drafts.squadraCercaStaff, compenso_mensile: amount}), true));
	}
});

test("public supporting fields expose team groups, content and promotion with the new labels", () => {
	for (const type of ["annuncio_squadra_cerca_giocatore", "annuncio_squadra_cerca_partita"]) {
		const content = announcementContent(type, {gruppo_squadra: "Juniores", categorie_avversario: ["Categoria libera"]}, [], true);
		assert.equal(content.fields.find(({label}) => label === "Gruppo squadra").value, "Juniores");
	}
	const services = announcementContent("annuncio_servizi_consulenze", {presentazione_servizi: "Il contenuto", descrizione_aggiuntiva: "L’offerta"}, [], true);
	assert.equal(services.description, "Il contenuto");
	assert.equal(services.fields.find(({label}) => label === "Promozione/offerta per la Community").value, "L’offerta");
	const oldMatch = announcementContent("annuncio_squadra_cerca_partita", {categorie_avversario: ["Calcio 11 (Maschile)::Eccellenza", "Categoria libera"]}, [], true);
	assert.deepEqual(oldMatch.fields[0].items, ["Calcio 11 (Maschile) · Eccellenza", "Categoria libera"]);
	assert.equal(announcementContent("annuncio_squadra_cerca_partita", {categorie_avversario: ["Serie C"]}, [], true).fields[0].value, "Serie C");
});

test("rendered fields use the requested labels, empty placeholders, monetary controls and restricted regions", () => {
	const Details = load("apps/web/src/features/pubblica-annuncio/components/AnnouncementDetailsForm.tsx").default;
	const props = {registered: true, showMinorContactNotice: false, teamSubtype: null, announcementTitle: "", onAnnouncementTitleChange() {}, drafts: model.createAnnouncementDetailsDrafts(), onDraftsChange() {}, locations: [], onLocationsChange() {}, contacts: {email: "", phone: ""}, onContactsChange() {}, extras: {genericLink: ""}, onExtrasChange() {}, image: null, onImageChange() {}};
	const render = (profileType, extra = {}) => renderToStaticMarkup(React.createElement(Details, {...props, profileType, ...extra}));
	for (const subtype of ["cerca-staff", "cerca-giocatore", "cerca-partite-amichevoli"]) {
		const html = render("squadra", {teamSubtype: subtype});
		assert.match(html, /Gruppo squadra/);
		assert.match(html, /placeholder="Prima squadra, Allievi, Juniores, U15…"/);
		if (subtype === "cerca-partite-amichevoli") assert.match(html, /placeholder="Inserisci la categoria"/);
		if (subtype === "cerca-staff") {assert.match(html, />€</); assert.match(html, /step="5"/);}
	}
	const services = render("servizi-consulenze", {allowedRegions: ["Lombardia", "Campania"]});
	assert.match(services, /Promozione\/offerta per la Community/);
	assert.doesNotMatch(services, /id="service-(?:presentation|description)"[^>]*placeholder=/);
	assert.match(services, /aria-label="Lombardia"/);
	assert.match(services, /aria-label="Campania"/);
	assert.doesNotMatch(services, /aria-label="Lazio"/);
	const creators = render("creators");
	assert.match(creators, /Contenuto dell’annuncio/);
	assert.doesNotMatch(creators, /id="creator-announcement-description"[^>]*placeholder=/);
	const tournament = render("torneo-evento");
	assert.match(tournament, /Zona\/e di svolgimento per questo torneo/);
	assert.match(tournament, /step="5"/);
	assert.match(tournament, />€</);
});

test("shared announcement forms show required fields before extra details in Web and Admin", () => {
	const Details = load("apps/web/src/features/pubblica-annuncio/components/AnnouncementDetailsForm.tsx").default;
	const base = {
		showMinorContactNotice: false, announcementTitle: "Titolo salvato", onAnnouncementTitleChange() {},
		drafts: model.createAnnouncementDetailsDrafts(), onDraftsChange() {},
		locations: [{regione: "Lazio", citta: "Roma"}], onLocationsChange() {},
		contacts: {email: "", phone: ""}, onContactsChange() {}, extras: {genericLink: ""}, onExtrasChange() {},
		image: null, onImageChange() {},
	};
	const cases = [
		["giocatore", null, "Categorie ricercate", "Zone di ricerca", "announcement-player-description"],
		["squadra", "cerca-giocatore", "Ruolo/i cercati", "Zone di ricerca", "team-player-group"],
		["squadra", "cerca-staff", 'id="team-staff-requirements"', "Zone di ricerca", "team-staff-sector"],
		["squadra", "cerca-partite-amichevoli", 'id="team-match-category"', "Zone di ricerca", "team-match-group"],
		["squadra", "cerca-sponsor", 'id="team-sponsor-sector"', 'id="team-sponsor-offer"', "team-sponsor-description"],
		["staff-sportivo", null, "Tipologia calcio", "Zone di ricerca", "staff-travel"],
		["arbitro", null, "Tipologia calcio", "Zone di ricerca", "referee-car"],
		["servizi-consulenze", null, 'id="service-presentation"', "Zone di ricerca", "service-specialization"],
		["creators", null, "Di che zona/e ti occupi", 'id="creator-announcement-description"', "announcement-title"],
		["torneo-evento", null, 'id="tournament-sport-type"', "Zona/e di svolgimento per questo torneo", "tournament-registration"],
		["campi-impianti-sportivi", null, 'id="facility-sport-type"', 'id="facility-announcement-address"', "facility-cost"],
	];
	for (const section of ["all", "details"]) {
		for (const [profileType, teamSubtype, first, second, optionalId] of cases) {
			const html = renderToStaticMarkup(React.createElement(Details, {...base, profileType, teamSubtype, section, showPrivateContacts: false}));
			const positions = [first, second, `id="${optionalId}"`].map(marker => html.indexOf(marker));
			assert.ok(positions[0] >= 0 && positions[0] < positions[1] && positions[1] < positions[2], `${section}/${profileType}/${teamSubtype}`);
			assert.match(html, /value="Titolo salvato"/);
			if (profileType === "campi-impianti-sportivi" || teamSubtype === "cerca-sponsor") {
				assert.doesNotMatch(html, /Zone di ricerca/);
			}
		}
	}
	const contactsOnly = renderToStaticMarkup(React.createElement(Details, {...base, profileType: "giocatore", teamSubtype: null, section: "contacts"}));
	assert.match(contactsOnly, /Contenuti aggiuntivi/);
	assert.match(contactsOnly, /Contatti annuncio \(privati\)/);
	assert.ok(contactsOnly.indexOf("Contatti annuncio (privati)") < contactsOnly.indexOf("Contenuti aggiuntivi"));
	assert.doesNotMatch(contactsOnly, /Categorie ricercate|Zone di ricerca|Titolo annuncio/);
});

// Invoke the actual wizard event handlers with deterministic React hook state.
// Child components are markers: assertions inspect their real controlled props.
function wizardHarness() {
	let active;
	const hooks = {
		...React,
		useState(initial) {
			const index = active.cursor++;
			const session = active;
			if (!(index in session.slots)) session.slots[index] = typeof initial === "function" ? initial() : initial;
			return [session.slots[index], value => {session.slots[index] = typeof value === "function" ? value(session.slots[index]) : value;}];
		},
		useRef(initial) {
			const index = active.cursor++;
			return active.slots[index] ??= {current: initial};
		},
		useMemo(factory) {return factory();},
		useEffect() {},
		useLayoutEffect(effect) {
			const index = active.cursor++;
			if (!(index in active.slots)) active.slots[index] = effect();
		},
	};
	const marker = () => null;
	const PrivateContactFields = () => null;
	const ProfileStep = () => null;
	const Details = () => null;
	const Selector = () => null;
	const Confirmation = () => null;
	const Tabs = () => null;
	const tabs = sourceLoader()("apps/web/src/components/ui/tabs.tsx");
	const wizardLoader = sourceLoader({react: hooks,
		"@/components/ui/tabs": {...tabs, Tabs},
		"@/features/pubblica-annuncio/components/AnnouncementDetailsForm": {default: Details, PrivateContactFields, __esModule: true},
		"@/features/pubblica-annuncio/components/PublishProfileStep": {default: ProfileStep, __esModule: true},
		"@/features/pubblica-annuncio/components/SelezionaTipologiaAnnuncio": {default: Selector, __esModule: true},
		"@/features/pubblica-annuncio/components/ConfermaInvioAnnuncio": {default: Confirmation, __esModule: true},
		"@/components/ui/tooltip": {Tooltip: marker, TooltipContent: marker, TooltipTrigger: marker},
	});
	const Wrapper = wizardLoader("apps/web/src/features/pubblica-annuncio/PubblicaAnnuncio.tsx").default;
	const session = (component, props) => {
		const state = {slots: [], cursor: 0};
		return {state, render() {active = state; active.cursor = 0; return component(props);}};
	};
	const find = (tree, type) => {
		if (!tree || typeof tree !== "object") return null;
		if (tree.type === type) return tree;
		for (const child of React.Children.toArray(tree.props?.children)) {
			const found = find(child, type);
			if (found) return found;
		}
		return null;
	};
	return {Wrapper, session, find, PrivateContactFields, ProfileStep, Details, Selector, Confirmation, Tabs};
}

test("changing profile or team subtype discards unsaved social and announcement data while step changes preserve them", () => {
	const events = new Map();
	const previousWindow = globalThis.window;
	globalThis.window = {addEventListener: (event, handler) => events.set(event, handler), removeEventListener: event => events.delete(event), scrollTo() {}};
	try {
		const harness = wizardHarness();
		const profileLoader = sourceLoader();
		const {createProfileDrafts, createProfileLocations} = profileLoader("apps/web/src/features/profilo/profile-model.ts");
		const {createProfileSocialLinks} = profileLoader("apps/web/src/features/profilo/profile-social-links.ts");
		const context = {profileId: "saved-profile", enabledProfileTypes: ["squadra", "creators", "servizi-consulenze"], authorizedRestrictedProfileTypes: ["creators", "servizi-consulenze"], drafts: createProfileDrafts(), locations: createProfileLocations(), socialLinks: createProfileSocialLinks()};
		context.contactDefaults = {squadra: {email: "team@example.test", phone: ""}};
		context.socialLinks.squadra.instagram = "saved-team";
		context.professionalRegions = ["Lombardia", "Campania"];
		context.locations["servizi-consulenze"] = [{regione: "Lombardia", citta: null}, {regione: "Campania", citta: null}];
		const wrapper = harness.session(harness.Wrapper, {registered: true, authenticated: true, initialEmail: "saved@example.com", profileContext: context});
		const element = wrapper.render();
		const form = harness.session(element.type, element.props);
		const component = type => harness.find(form.render(), type);
		component(harness.Selector).props.onTipologiaChangeAction("squadra");
		component(harness.Selector).props.onSottotipologiaChangeAction("cerca-giocatore");
		assert.equal(component(harness.PrivateContactFields).props.contacts.email, "team@example.test");
		assert.equal(component(harness.Details).props.showPrivateContacts, false);
		component(harness.PrivateContactFields).props.onContactsChange({email: "one-off@example.test", phone: ""});
		component(harness.ProfileStep).props.onSocialLinksChange("instagram", "unsaved-team");
		component(harness.Details).props.onAnnouncementTitleChange("Bozza");
		component(harness.Details).props.onExtrasChange({genericLink: "https://example.com"});
		component(harness.Selector).props.onContinueAction();
		assert.equal(component(harness.ProfileStep).props.socialLinks.instagram, "unsaved-team");
		assert.equal(component(harness.Details).props.announcementTitle, "Bozza");
		assert.equal(component(harness.PrivateContactFields).props.contacts.email, "one-off@example.test");
		const oldKey = component(harness.ProfileStep).key;
		component(harness.Selector).props.onSottotipologiaChangeAction("cerca-staff");
		assert.equal(component(harness.ProfileStep).props.socialLinks.instagram, "saved-team");
		assert.equal(component(harness.Details).props.announcementTitle, "");
		assert.equal(component(harness.Details).props.extras.genericLink, "");
		assert.notEqual(component(harness.ProfileStep).key, oldKey);
		component(harness.ProfileStep).props.onSocialLinksChange("instagram", "another-draft");
		component(harness.Selector).props.onTipologiaChangeAction("creators");
		component(harness.Selector).props.onTipologiaChangeAction("squadra");
		assert.equal(component(harness.ProfileStep).props.socialLinks.instagram, "saved-team");
		component(harness.Selector).props.onTipologiaChangeAction("servizi-consulenze");
		assert.equal(component(harness.PrivateContactFields).props.contacts.email, "");
		assert.equal(context.contactDefaults.squadra.email, "team@example.test");
		assert.deepEqual(component(harness.Details).props.allowedRegions, ["Lombardia", "Campania"]);
		component(harness.Details).props.onLocationsChange([{regione: "Lombardia", citta: null}, {regione: "Campania", citta: null}]);
		component(harness.ProfileStep).props.onLocationsChange("servizi-consulenze", [{regione: "Campania", citta: null}]);
		assert.deepEqual(component(harness.Details).props.locations, [{regione: "Lombardia", citta: null}, {regione: "Campania", citta: null}], "announcement areas stay independent of profile areas within the admin-authorized regions");
		assert.deepEqual(component(harness.Details).props.allowedRegions, ["Lombardia", "Campania"]);
		assert.deepEqual(context.locations["servizi-consulenze"].map(({regione}) => regione), ["Lombardia", "Campania"], "discarding changes never mutates saved context");
		events.get("pageshow")({persisted: true});
		assert.notEqual(wrapper.render().key, element.key, "browser cache restore remounts the whole wizard");
		const restoredKey = wrapper.render().key;
		wrapper.state.slots[1]();
		assert.notEqual(wrapper.render().key, restoredKey, "cached route cleanup resets the next visit");
	} finally {
		globalThis.window = previousWindow;
	}
});

test("opening announcement details from the wizard tab initializes the same draft as Continue", () => {
	const oldWindow = globalThis.window;
	globalThis.window = {addEventListener() {}, removeEventListener() {}, scrollTo() {}};
	try {
		const harness = wizardHarness();
		const wrapper = harness.session(harness.Wrapper, {authenticated: false, registered: false, initialEmail: "", profileContext: null});
		const element = wrapper.render();
		const form = harness.session(element.type, element.props);
		const component = type => harness.find(form.render(), type).props;
		component(harness.Selector).onTipologiaChangeAction("torneo-evento");
		component(harness.Selector).onContinueAction();
		component(harness.ProfileStep).onChange("torneo-evento", "nome_organizzazione", "Tornei fixture");
		component(harness.ProfileStep).onChange("torneo-evento", "tipologie_sport", ["Calcio a 11"]);
		const locations = [{regione: "Lazio", citta: "Roma"}];
		component(harness.ProfileStep).onLocationsChange("torneo-evento", locations);
		component(harness.PrivateContactFields).onContactsChange({email: "tornei@example.test", phone: "", contactRole: ""});
		component(harness.Tabs).onValueChange("tab-3");
		assert.equal(component(harness.Tabs).value, "tab-3");
		assert.deepEqual(component(harness.Details).locations, locations);
		assert.deepEqual(component(harness.Details).drafts.torneoEvento.tipologie_sport, ["Calcio a 11"]);

		const editedLocations = [{regione: "Toscana", citta: "Firenze"}];
		component(harness.Details).onLocationsChange(editedLocations);
		component(harness.Tabs).onValueChange("tab-2");
		component(harness.Tabs).onValueChange("tab-3");
		assert.deepEqual(component(harness.Details).locations, editedLocations);
	} finally {
		globalThis.window = oldWindow;
	}
});

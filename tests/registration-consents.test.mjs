import assert from "node:assert/strict";
import {existsSync, readFileSync} from "node:fs";
import {createRequire} from "node:module";
import path from "node:path";
import {fileURLToPath} from "node:url";
import {test} from "node:test";
import ts from "typescript";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const require = createRequire(import.meta.url);

function sourceLoader(overrides = {}) {
	const cache = new Map();
	function load(file) {
		if (cache.has(file)) return cache.get(file).exports;
		const loaded = {exports: {}};
		cache.set(file, loaded);
		const {outputText} = ts.transpileModule(readFileSync(file, "utf8"), {
			fileName: file,
			compilerOptions: {module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022, jsx: ts.JsxEmit.ReactJSX, esModuleInterop: true},
		});
		new Function("require", "module", "exports", outputText)((specifier) => {
			if (Object.hasOwn(overrides, specifier)) return overrides[specifier];
			if (specifier === "server-only") return {};
			if (specifier === "@bacheca/announcements/features/pubblica-annuncio/server/media-validation") return load(require.resolve(specifier));
			if (!specifier.startsWith("@/") && !specifier.startsWith(".")) return require(specifier);
			const base = specifier.startsWith("@/") ? path.join(root, "apps/web/src", specifier.slice(2)) : path.resolve(path.dirname(file), specifier);
			const target = [base, `${base}.ts`, `${base}.tsx`].find((candidate) => existsSync(candidate));
			if (!target) throw new Error(`Cannot resolve ${specifier}`);
			return load(target);
		}, loaded, loaded.exports);
		return loaded.exports;
	}
	return (relative) => load(path.join(root, relative));
}

function validRegistrationPayload(legalAccepted = true, newsletterSubscribed = false) {
	const load = sourceLoader();
	const {createProfileDrafts, createProfileLocations} = load("apps/web/src/features/profilo/profile-model.ts");
	const {createProfileSocialLinks} = load("apps/web/src/features/profilo/profile-social-links.ts");
	const {createRegistrationPayload} = load("apps/web/src/features/registrati/registration-payload.ts");
	const drafts = createProfileDrafts();
	const locations = createProfileLocations();
	drafts.squadra.nome_societa = "Squadra Test";
	drafts.squadra.tipologie_sport = ["Calcio 11"];
	drafts.squadra.categoria_attuale = load("apps/web/src/features/profilo/team-category-catalog.ts").TEAM_CATEGORY_OPTIONS[0].value;
	locations.squadra = [{regione: "Lazio", citta: "Roma"}];
	return createRegistrationPayload(
		["squadra"],
		"squadra",
		drafts,
		locations,
		createProfileSocialLinks(),
		legalAccepted,
		newsletterSubscribed,
	);
}

function validPlayerPayload() {
	const load = sourceLoader();
	const {createProfileDrafts, createProfileLocations} = load("apps/web/src/features/profilo/profile-model.ts");
	const {createProfileSocialLinks} = load("apps/web/src/features/profilo/profile-social-links.ts");
	const {createRegistrationPayload} = load("apps/web/src/features/registrati/registration-payload.ts");
	const drafts = createProfileDrafts();
	const locations = createProfileLocations();
	Object.assign(drafts.giocatore, {nome: "Mario", tipologie_sport: ["Calcio 11"], ruoli_sport: {principali: ["Difensore"], specifici: []}, genere: "Uomo", anno_nascita: "2000", mese_nascita: "Gennaio", giorno_nascita: "01", disponibilita: "sotto-contratto", categoria_attuale: "Calcio a 11 maschile::FIGC-LND — Eccellenza", nazionalita: "IT", piede_principale: "Ambipiede", categorie_ricercate: ["Calcio a 11 maschile::FIGC-LND — Eccellenza"]});
	locations.giocatore = [{regione: "Lazio", citta: null}];
	return createRegistrationPayload(["giocatore"], "giocatore", drafts, locations, createProfileSocialLinks(), true, false);
}

test("v2 registration validates only the required data for each possible primary profile", () => {
	const load = sourceLoader();
	const {createProfileDrafts, createProfileLocations} = load("apps/web/src/features/profilo/profile-model.ts");
	const {createPrimaryRegistrationPayload} = load("apps/web/src/features/registrati/registration-payload.ts");
	const {parseRegistrationPayload} = load("apps/web/src/features/registrati/server/registration.ts");
	const {TEAM_CATEGORY_OPTIONS} = load("apps/web/src/features/profilo/team-category-catalog.ts");
	const selected = ["giocatore", "squadra", "staff-sportivo", "arbitro", "torneo-evento"];
	const drafts = createProfileDrafts();
	Object.assign(drafts.giocatore, validPlayerPayload().profiles[0].draft);
	Object.assign(drafts.squadra, {
		nome_societa: "Squadra Test", tipologie_sport: ["Calcio 11"], categoria_attuale: TEAM_CATEGORY_OPTIONS[0].value,
	});
	for (const type of ["staff-sportivo", "arbitro"]) {
		Object.assign(drafts[type], {nome: "Ada", anno_nascita: "1990", mese_nascita: "Marzo", giorno_nascita: "15"});
	}
	drafts["staff-sportivo"].figure_professionali = ["Allenatore"];
	Object.assign(drafts["torneo-evento"], {nome_organizzazione: "Torneo Test", tipologie_sport: ["Calcio 11"]});
	const locations = createProfileLocations();
	for (const type of selected) locations[type] = [{regione: "Lazio", citta: "Roma"}];

	for (const type of selected) {
		for (const selection of [[type], selected]) {
			const payload = createPrimaryRegistrationPayload(selection, type, drafts, locations, true, false);
			assert.equal(payload.version, 2);
			assert.deepEqual(payload.selectedProfileTypes, selection);
			assert.deepEqual(payload.profiles.map(({type: profileType}) => profileType), [type]);
			assert.deepEqual(Object.keys(payload.profiles[0]).sort(), ["draft", "locations", "type"]);
			const result = parseRegistrationPayload(JSON.stringify(payload));
			assert.equal(result.primaryProfileType, type);
			assert.deepEqual(result.profiles[0].locations, locations[type]);
		}
	}
	const player = createPrimaryRegistrationPayload(selected, "giocatore", drafts, locations, true, false);
	assert.equal(Object.hasOwn(player.profiles[0].draft, "nazionalita"), false);
	assert.equal(Object.hasOwn(player.profiles[0].draft, "categoria_attuale"), false);
	assert.deepEqual(player.profiles[0].draft.ruoli_sport, {principali: ["Difensore"], specifici: []});
	player.profiles[0].draft.nazionalita = "optional input is ignored by the server";
	assert.equal(parseRegistrationPayload(JSON.stringify(player)).profiles[0].draft.nazionalita, null);
});

test("v2 registration rejects invalid selections and incomplete primary data", () => {
	const load = sourceLoader();
	const {parseRegistrationPayload, RegistrationPayloadError} = load("apps/web/src/features/registrati/server/registration.ts");
	const legacy = validPlayerPayload();
	const {type, draft, locations} = legacy.profiles[0];
	const payload = {...legacy, version: 2, selectedProfileTypes: [type, "squadra"], profiles: [{type, draft, locations}]};
	const cases = [
		[2, {...payload, selectedProfileTypes: []}],
		[2, {...payload, selectedProfileTypes: [type, type]}],
		[2, {...payload, selectedProfileTypes: [type, "campi-impianti-sportivi"]}],
		[3, {...payload, profiles: [...payload.profiles, validRegistrationPayload().profiles[0]]}],
		[3, {...payload, profiles: [{...payload.profiles[0], type: "squadra"}]}],
		[3, {...payload, profiles: [{...payload.profiles[0], locations: []}]}],
		[3, {...payload, profiles: [{...payload.profiles[0], draft: {...draft, anno_nascita: ""}}]}],
		[3, {...payload, consents: {...payload.consents, legalAccepted: false}}],
	];
	for (const [step, invalid] of cases) {
		assert.throws(() => parseRegistrationPayload(JSON.stringify(invalid)),
			(error) => error instanceof RegistrationPayloadError && error.step === step);
	}
});

test("foreign residence and team headquarters round-trip through registration and profile editing only for the four eligible profiles", () => {
	const load = sourceLoader();
	const {PROFILE_TYPES, createProfileDrafts, createProfileLocations} = load("apps/web/src/features/profilo/profile-model.ts");
	const {createProfileSocialLinks} = load("apps/web/src/features/profilo/profile-social-links.ts");
	const {createRegistrationPayload, isRegistrableProfileType} = load("apps/web/src/features/registrati/registration-payload.ts");
	const {parseRegistrationPayload, parseProfileEditorPayload, RegistrationPayloadError} = load("apps/web/src/features/registrati/server/registration.ts");
	const {TEAM_CATEGORY_OPTIONS} = load("apps/web/src/features/profilo/team-category-catalog.ts");
	const drafts = createProfileDrafts();
	Object.assign(drafts.giocatore, validPlayerPayload().profiles[0].draft);
	Object.assign(drafts.giocatore, {disponibilita: "svincolato", categoria_attuale: "", categorie_ricercate: []});
	Object.assign(drafts.squadra, {nome_societa: "Squadra Test", tipologie_sport: ["Calcio 11"], categoria_attuale: TEAM_CATEGORY_OPTIONS[0].value});
	for (const type of ["staff-sportivo", "arbitro"]) {
		Object.assign(drafts[type], {nome: "Ada", anno_nascita: "1990", mese_nascita: "Marzo", giorno_nascita: "15"});
	}
	drafts["staff-sportivo"].figure_professionali = ["Allenatore"];
	Object.assign(drafts["torneo-evento"], {nome_organizzazione: "Torneo Test", tipologie_sport: ["Calcio 11"]});
	Object.assign(drafts["campi-impianti-sportivi"], {nome_organizzazione: "Campo Test", tipologie_sport: ["Calcio 11"]});
	Object.assign(drafts["servizi-consulenze"], {nome: "Studio Test", contatto_email: "studio@example.com"});
	drafts.creators.nome_creator = "Creator Test";
	const locations = createProfileLocations();
	const socialLinks = createProfileSocialLinks();
	const eligible = new Set(["giocatore", "staff-sportivo", "arbitro", "squadra"]);
	for (const type of PROFILE_TYPES) {
		const editor = (regione, citta) => ({type, draft: drafts[type], locations: [{regione, citta}], socialLinks: socialLinks[type]});
		assert.deepEqual(parseProfileEditorPayload(editor("Lazio", "Roma")).locations, [{regione: "Lazio", citta: "Roma"}], type);
		for (const citta of [null, "Parigi"]) {
			locations[type] = [{regione: "Estero", citta}];
			const parseEditor = () => parseProfileEditorPayload(editor("Estero", citta));
			const parseRegistration = () => parseRegistrationPayload(JSON.stringify(createRegistrationPayload([type], type, drafts, locations, socialLinks, true, false)));
			if (eligible.has(type)) {
				assert.deepEqual(parseEditor().locations, locations[type], type);
				assert.deepEqual(parseRegistration().profiles[0].locations, locations[type], type);
			} else {
				const invalidRegion = (error) => error instanceof RegistrationPayloadError && /regione italiana valida/.test(error.message);
				assert.throws(parseEditor, invalidRegion, type);
				if (isRegistrableProfileType(type)) assert.throws(parseRegistration, invalidRegion, type);
			}
		}
		assert.throws(() => parseProfileEditorPayload(editor("Regione inesistente", null)), RegistrationPayloadError, type);
	}
});

test("professional availability accepts presence, online and both without changing staff availability", () => {
	const load = sourceLoader();
	const {createProfileDrafts} = load("apps/web/src/features/profilo/profile-model.ts");
	const {createProfileSocialLinks} = load("apps/web/src/features/profilo/profile-social-links.ts");
	const {parseProfileEditorPayload, RegistrationPayloadError} = load("apps/web/src/features/registrati/server/registration.ts");
	const {availabilityLabel} = load("apps/web/src/features/profilo/public-profile-display.ts");
	const {normalizeProfessionalAvailability} = load("apps/web/src/features/profilo/professional-availability.ts");
	const drafts = createProfileDrafts();
	const draft = {...drafts["servizi-consulenze"], nome: "Studio Test", contatto_email: "studio@example.com"};
	const parse = (disponibilita) => parseProfileEditorPayload({type: "servizi-consulenze", draft: {...draft, disponibilita}, locations: [{regione: "Lazio", citta: "Roma"}], socialLinks: createProfileSocialLinks()["servizi-consulenze"]});
	for (const [value, label] of [["non-specificare", null], ["in-presenza", "In presenza"], ["online", "Online"], ["entrambe", "In presenza e online"]]) {
		assert.equal(parse(value).draft.disponibilita, value === "non-specificare" ? null : value);
		assert.equal(availabilityLabel(value), label);
	}
	for (const value of ["disponibile-subito", "sotto-contratto", "invalid"]) {
		assert.equal(normalizeProfessionalAvailability(value), "non-specificare");
		assert.throws(() => parse(value), RegistrationPayloadError);
	}
	const staff = {...drafts["staff-sportivo"], nome: "Ada", anno_nascita: "1990", mese_nascita: "Marzo", giorno_nascita: "15", figure_professionali: ["Allenatore"], disponibilita: "disponibile-subito"};
	const parseStaff = () => parseProfileEditorPayload({type: "staff-sportivo", draft: staff, locations: [{regione: "Lazio", citta: "Roma"}], socialLinks: createProfileSocialLinks()["staff-sportivo"]});
	assert.equal(parseStaff().draft.disponibilita, "disponibile-subito");
	staff.disponibilita = "online";
	assert.throws(parseStaff, RegistrationPayloadError);
});

test("staff qualifications require a state and discard obsolete historical free text", () => {
	const load = sourceLoader();
	const {createProfileDrafts, createProfileLocations} = load("apps/web/src/features/profilo/profile-model.ts");
	const {createProfileSocialLinks} = load("apps/web/src/features/profilo/profile-social-links.ts");
	const {createRegistrationPayload} = load("apps/web/src/features/registrati/registration-payload.ts");
	const {parseRegistrationPayload, RegistrationPayloadError} = load("apps/web/src/features/registrati/server/registration.ts");
	const {getProfileRequiredFieldErrors} = load("apps/web/src/features/profilo/profile-required-fields.ts");
	const drafts = createProfileDrafts();
	const locations = createProfileLocations();
	drafts["staff-sportivo"].nome = "Ada";
	Object.assign(drafts["staff-sportivo"], {anno_nascita: "1990", mese_nascita: "Marzo", giorno_nascita: "15"});
	drafts["staff-sportivo"].figure_professionali = ["Allenatore"];
	drafts["staff-sportivo"].disponibile_remoto = true;
	drafts["staff-sportivo"].storico_esperienze = [{id: "legacy", titolo: "Voce storica", ente: "Società", periodoDa: "", periodoA: "", descrizione: "Testo originale", stato: "non-specificare", squadraProfiloId: null}, "testo libero precedente"];
	drafts["staff-sportivo"].qualifiche_licenze = [{id: "new", titolo: "Licenza", ente: "Ente", periodoDa: "", periodoA: "", descrizione: "", stato: "non-specificare", squadraProfiloId: null}];
	locations["staff-sportivo"] = [{regione: "Lazio", citta: "Roma"}];
	assert.ok(getProfileRequiredFieldErrors("staff-sportivo", drafts["staff-sportivo"], locations["staff-sportivo"]).qualificationState);
	const payload = () => createRegistrationPayload(["staff-sportivo"], "staff-sportivo", drafts, locations, createProfileSocialLinks(), true, false);
	assert.throws(() => parseRegistrationPayload(JSON.stringify(payload())), (error) => error instanceof RegistrationPayloadError && error.step === 3);
	drafts["staff-sportivo"].qualifiche_licenze[0].stato = "conseguito";
	const saved = parseRegistrationPayload(JSON.stringify(payload())).profiles[0].draft;
	assert.equal(saved.disponibile_remoto, true);
	assert.deepEqual(saved.storico_esperienze, []);
	assert.doesNotMatch(JSON.stringify(saved), /Testo originale|testo libero precedente/);
	assert.equal(saved.qualifiche_licenze[0].stato, "conseguito");
});

test("player profile requires a complete birth date and normalizes current fields", () => {
	const {parseRegistrationPayload, RegistrationPayloadError} = sourceLoader()("apps/web/src/features/registrati/server/registration.ts");
	const payload = validPlayerPayload();
	const profile = parseRegistrationPayload(JSON.stringify(payload)).profiles[0].draft;
	assert.equal(profile.categoria_attuale, "Calcio a 11 maschile::FIGC-LND — Eccellenza");
	assert.deepEqual(profile.categorie_ricercate, ["Calcio a 11 maschile::FIGC-LND — Eccellenza"]);
	assert.equal(profile.piede_principale, "Ambidestro");
	assert.equal(profile.nazionalita, "IT");
	assert.equal(profile.anno_nascita, "2000");
	assert.equal(profile.mese_nascita, "Gennaio");
	payload.profiles[0].draft.disponibilita = "svincolato";
	assert.equal(parseRegistrationPayload(JSON.stringify(payload)).profiles[0].draft.categoria_attuale, null);
	for (const field of ["genere", "anno_nascita", "mese_nascita", "giorno_nascita", "disponibilita"]) {
		const invalid = validPlayerPayload();
		invalid.profiles[0].draft[field] = "";
		assert.throws(() => parseRegistrationPayload(JSON.stringify(invalid)), (error) => error instanceof RegistrationPayloadError && error.step === 3, field);
	}
	const obsoleteNationality = validPlayerPayload();
	obsoleteNationality.profiles[0].draft.nazionalita = "AN";
	assert.throws(() => parseRegistrationPayload(JSON.stringify(obsoleteNationality)), (error) => error instanceof RegistrationPayloadError && error.step === 3);
});

test("registration requires current legal versions and preserves the optional newsletter choice", () => {
	const {parseRegistrationPayload, RegistrationPayloadError} = sourceLoader()("apps/web/src/features/registrati/server/registration.ts");
	const accepted = validRegistrationPayload(true, false);
	const parsed = parseRegistrationPayload(JSON.stringify(accepted));
	assert.deepEqual(parsed.consents, {
		legalAccepted: true,
		newsletterSubscribed: false,
		termsVersion: "2026-09-23",
		privacyVersion: "2026-09-23",
		cookiePolicyVersion: "2026-09-23",
	});

	for (const invalid of [
		validRegistrationPayload(false, true),
		{...accepted, consents: {...accepted.consents, privacyVersion: "obsolete"}},
		{...accepted, consents: undefined},
	]) {
		assert.throws(
			() => parseRegistrationPayload(JSON.stringify(invalid)),
			(error) => error instanceof RegistrationPayloadError && error.step === 3,
		);
	}
});

test("registration normalizes an optional invitation code and rejects malformed input on account step", () => {
	const {parseRegistrationPayload, RegistrationPayloadError} = sourceLoader()("apps/web/src/features/registrati/server/registration.ts");
	const payload = validRegistrationPayload();
	assert.equal(parseRegistrationPayload(JSON.stringify(payload)).inviteCode, null);
	assert.equal(
		parseRegistrationPayload(JSON.stringify({...payload, inviteCode: " a1b2c3d4e5f60708 "})).inviteCode,
		"A1B2C3D4E5F60708",
	);
	assert.throws(
		() => parseRegistrationPayload(JSON.stringify({...payload, inviteCode: "wrong"})),
		(error) => error instanceof RegistrationPayloadError && error.step === 1,
	);
});

test("registration UI includes all legal links, a required consent and newsletter disabled by default", () => {
	const source = readFileSync(path.join(root, "apps/web/src/features/registrati/Registrati.tsx"), "utf8");
	assert.match(source, /useState\(false\).*legalAccepted|legalAccepted[^]*useState\(false\)/);
	assert.match(source, /newsletterSubscribed[^]*useState\(false\)/);
	const fields = readFileSync(path.join(root, "apps/web/src/features/registrati/ProfileDataStep.tsx"), "utf8");
	assert.match(fields, /id="registration-legal-consent"[^]*required[^]*aria-required="true"/);
	for (const href of ["/termini-di-servizio", "/privacy-policy", "/cookie-policy"]) {
		assert.ok(fields.includes(`href="${href}"`));
	}
});

test("newsletter preference action verifies account ownership and stores the choice timestamp", async () => {
	const writes = [];
	const revalidated = [];
	const internalUser = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa";
	const authUser = "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb";
	let account = {utenteId: internalUser, authUserId: authUser, registeredAt: "2026-09-01"};
	const admin = {from(table) {
		const write = {table, payload: null, filters: []};
		const query = {
			update(payload) {write.payload = payload; return this;},
			eq(...args) {write.filters.push(args); return this;},
			select() {return this;},
			maybeSingle() {writes.push(write); return Promise.resolve({data: {utente_uuid: internalUser}, error: null});},
		};
		return query;
	}};
	const {setNewsletterSubscription} = sourceLoader({
		"next/cache": {revalidatePath: (href) => revalidated.push(href)},
		"@/features/auth/server/queries": {getAuthenticatedViewer: async () => account},
		"@/lib/supabase/admin": {createAdminClient: () => admin},
		"@/lib/supabase/server": {createClient: async () => ({})},
	})("apps/web/src/features/profilo/server/actions.ts");

	assert.equal((await setNewsletterSubscription("true")).status, "error");
	account = null;
	assert.equal((await setNewsletterSubscription(true)).status, "error");
	account = {utenteId: internalUser, authUserId: authUser, registeredAt: "2026-09-01"};
	assert.equal((await setNewsletterSubscription(false)).status, "success");
	assert.equal(writes[0].table, "utente");
	assert.equal(writes[0].payload.consenso_newsletter, false);
	assert.ok(!Number.isNaN(Date.parse(writes[0].payload.consenso_newsletter_aggiornato_il)));
	assert.deepEqual(writes[0].filters, [["utente_uuid", internalUser], ["auth_user_uuid", authUser]]);
	assert.deepEqual(revalidated, ["/il-tuo-profilo"]);
});

test("database migration defaults existing accounts to unsubscribed and records legal acceptance atomically", () => {
	const migration = readFileSync(path.join(root, "supabase/migrations/20260923105600_registration_legal_and_newsletter_consents.sql"), "utf8");
	assert.match(migration, /consenso_newsletter boolean not null default false/);
	assert.match(migration, /informative_accettate_il = now\(\)/);
	assert.match(migration, /utente_informative_accettate_complete_check/);
	assert.match(migration, /versione_termini = v_consents/);
	assert.match(migration, /versione_privacy = v_consents/);
	assert.match(migration, /versione_cookie_policy = v_consents/);
	assert.match(migration, /INVALID_REGISTRATION_CONSENTS/);
	assert.match(migration, /revoke all on function private\.provision_auth_user/);
});

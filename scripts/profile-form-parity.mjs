import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {existsSync, readFileSync} from "node:fs";
import {createRequire} from "node:module";
import {dirname, resolve} from "node:path";
import {fileURLToPath} from "node:url";
import {parseArgs} from "node:util";
import React from "react";
import {renderToStaticMarkup} from "react-dom/server";
import ts from "typescript";

const root = fileURLToPath(new URL("../", import.meta.url));
const require = createRequire(import.meta.url);
const pub = resolve(root, "packages/announcements/src/ui/publication");
const cache = new Map();
const inputs = new Map();

function load(base) {
	const file = [base, base + ".ts", base + ".tsx"].find(existsSync);
	assert(file, base);
	if (cache.has(file)) return cache.get(file).exports;
	const loaded = {exports: {}};
	cache.set(file, loaded);
	const {outputText} = ts.transpileModule(readFileSync(file, "utf8"), {
		fileName: file,
		compilerOptions: {module: ts.ModuleKind.CommonJS, jsx: ts.JsxEmit.ReactJSX, target: ts.ScriptTarget.ES2022, esModuleInterop: true},
	});
	function imports(name) {
		if (name === "server-only") return {};
		if (name.startsWith("@bacheca/")) return load(require.resolve(name));
		if (name.startsWith("@/")) return load(resolve(root, "apps/web/src", name.slice(2)));
		if (name.startsWith(".")) {
			const target = resolve(dirname(file), name);
			const exports = load(target);
			if (target !== resolve(pub, "components/ui/input")) return exports;
			return {...exports, Input: props => {
				if (props.id && props.onChange) inputs.set(props.id, props.onChange);
				return React.createElement(exports.Input, props);
			}};
		}
		return require(name);
	}
	new Function("require", "module", "exports", "fetch", outputText)(
		imports, loaded, loaded.exports, () => { throw new Error("Profile fixture permits local data only"); },
	);
	return loaded.exports;
}

function uiSignature(html) {
	// React's IDs encode tree positions and may change when a section moves.
	const ids = new Map();
	const normalized = html.replace(/_R_[w-]*?_/g, id => {
		if (!ids.has(id)) ids.set(id, "fixture-id-" + ids.size);
		return ids.get(id);
	});
	return createHash("sha256").update(normalized).digest("hex");
}

const domain = path => load(require.resolve("@bacheca/announcements/features/" + path));
const {PROFILE_TYPES, createProfileDrafts, createProfileLocations} = domain("profilo/profile-model");
const {createProfileSocialLinks} = domain("profilo/profile-social-links");
const {getProfileRequiredFieldErrors} = domain("profilo/profile-required-fields");
const {createPrimaryRegistrationPayload} = domain("registrati/registration-payload");
const {withBirthYearDefaults} = load(resolve(root, "apps/admin/src/features/annunci/create/date-defaults"));
const {creationPayload, validateCreation} = load(resolve(root, "apps/admin/src/features/annunci/create/domain"));
const {migrateCanonicalDraft} = load(resolve(root, "apps/admin/src/features/annunci/create/canonical-draft"));
const webForm = load(resolve(root, "apps/web/src/features/profilo/ProfileDetailsForm")).default;
const adminSource = readFileSync(resolve(root, "apps/admin/src/features/annunci/create/CreateAnnouncementPrototype.tsx"), "utf8");
const adminImport = adminSource.match(/import ProfileDetailsForm from "([^"]+)"/)?.[1];
assert(adminImport);
const adminForm = load(require.resolve(adminImport)).default;
const nameIds = {
	giocatore: "nome", squadra: "nome-societa", "staff-sportivo": "nome", arbitro: "nome",
	"servizi-consulenze": "nome", creators: "nome-creator",
	"torneo-evento": "nome-organizzazione", "campi-impianti-sportivi": "nome-organizzazione",
};

const report = {};
for (const type of PROFILE_TYPES) {
	for (const consumer of ["web-full", "registrazione", "admin"]) {
		for (const historical of [false, true]) {
			const input = {
				version: 2, profileType: type, teamType: "Cerca giocatori", profile: historical ? {birthYear: "1998"} : {},
				announcement: {}, authorized: true, authorMode: "unregistered", publicationDate: "2026-10-01",
				submissionId: "b1800000-0000-4000-8000-000000000001",
			};
			const canonical = consumer === "admin" ? migrateCanonicalDraft(input) : null;
			const drafts = canonical?.profiles ?? createProfileDrafts();
			const locations = canonical?.profileLocations ?? createProfileLocations();
			const socials = canonical?.socialLinks ?? createProfileSocialLinks();
			if (historical) {
				locations[type] = [{regione: "Lazio", citta: "Roma"}, {regione: "Veneto", citta: null}];
				const experience = {id: "storico", titolo: "Esperienza storica", ente: "Ente", periodoDa: "2020", periodoA: "oggi"};
				if (type === "squadra") Object.assign(drafts[type], {tipologie_sport: ["Calcio 11"], categoria_attuale: "Calcio a 11 maschile::Tornei", torneo_attuale_nome: "Torneo storico", torneo_attuale_id: "12"});
				if (type === "giocatore") Object.assign(drafts[type], {peso: "75,5", ruoli_sport: {principali: ["Difensore"], specifici: ["Libero"]}, storico_carriera: [null, experience], highlights_privati: true});
				if (type === "staff-sportivo" || type === "arbitro") Object.assign(drafts[type], {lista_esperienze: [experience], qualifiche_licenze: [{...experience, stato: "conseguito"}]});
				socials[type].website = "https://example.test/fixture";
			}
			const Form = consumer === "admin" ? adminForm : webForm;
			const mode = consumer === "registrazione" ? {mode: "registration"} : {
				socialLinks: socials[type],
				onSocialLinksChange: (platform, value) => { socials[type][platform] = value; },
			};
			const errors = () => getProfileRequiredFieldErrors(type, drafts[type], locations[type]);
			const props = {
				...mode, type, drafts, locations, professionalRegions: ["Lazio"],
				onChange: (current, key, value) => {
					drafts[current] = consumer === "admin"
						? withBirthYearDefaults(drafts[current], key, value)
						: {...drafts[current], [key]: value};
				},
				onLocationsChange: (current, value) => { locations[current] = value; },
			};
			const render = (disabled = false) => {
				inputs.clear();
				return renderToStaticMarkup(React.createElement(Form, {...props, errors: errors(), disabled}));
			};
			const nameId = `registration-profile-${type}-${nameIds[type]}`;
			const disabled = uiSignature(render(true));
			assert(inputs.has(nameId), nameId);
			inputs.get(nameId)({target: {value: "Aggiornamento bloccato"}});
			assert(!Object.values(drafts[type]).includes("Aggiornamento bloccato"), nameId);
			const before = uiSignature(render());
			assert.notEqual(disabled, before);
			const update = inputs.get(nameId);
			assert(update, nameId);
			update({target: {value: "Nome fixture"}});
			const after = uiSignature(render());
			assert.notEqual(after, before);
			report[`${consumer}/${type}/${historical ? "storico" : "vuoto"}`] = {
				before, after, disabled, errors: errors(),
				profile: {draft: drafts[type], locations: locations[type], socialLinks: socials[type]},
				registration: createPrimaryRegistrationPayload([type], type, drafts, locations, true, false),
				admin: canonical && {payload: creationPayload({...input, canonical}), issues: validateCreation({...input, canonical})},
			};
		}
	}
}

const {values: {compare}} = parseArgs({options: {compare: {type: "string"}}});
if (compare) {
	const expected = JSON.parse(readFileSync(compare, "utf8").replace(/^\uFEFF/, ""));
	assert.deepEqual(Object.keys(report), Object.keys(expected));
	for (const [scenario, result] of Object.entries(report)) assert.deepEqual(result, expected[scenario], scenario);
	console.log(`${Object.keys(report).length} scenari equivalenti`);
} else {
	console.log(JSON.stringify(report, null, 2));
}

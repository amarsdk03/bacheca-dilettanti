import assert from "node:assert/strict";
import {createRequire} from "node:module";
import {existsSync, readFileSync} from "node:fs";
import {dirname, resolve} from "node:path";
import {performance} from "node:perf_hooks";
import {fileURLToPath} from "node:url";
import ts from "typescript";

const root = fileURLToPath(new URL("../../", import.meta.url));
const require = createRequire(import.meta.url);
const clock = "2026-12-01T12:00:00Z";
const profileId = "b1600000-0000-4000-8000-000000000001";
const announcementId = "b1600000-0000-4000-8000-000000000002";
const similarId = "b1600000-0000-4000-8000-000000000003";
const type = "staff-sportivo";
const announcementType = "annuncio_staff_sportivo";

class FixtureDate extends Date {
	constructor(...args) { super(...(args.length ? args : [clock])); }
	static now() { return Date.parse(clock); }
}

function harness() {
	const modules = new Map();
	let request = new Map();
	let reads = [];
	let hidden = false;
	let verified = true;
	let unlisted = false;
	let sponsor = false;
	let paused;
	const profileState = () => ({profile_type: type, verified_at: verified ? clock : null, admin_hidden: hidden});
	const staff = {
		id: 9, nascosto: false, nome: "Nome riservato", cognome: "B16", nominativo_anonimo: true,
		presentazione: "Presentazione fixture", lista_esperienze: [{titolo: "Allenatore", ente: "Società storica"}],
		giorno_nascita: "01", mese_nascita: "Gennaio", anno_nascita: "1998", figure_professionali: ["Allenatore"],
	};
	const profile = () => ({
		uuid: profileId, tipologia_principale: type, link_foto_profilo: null, confermato_il: clock,
		profile_type_state: [profileState()], profilo_staff_sportivo: [staff], localita_profilo: [],
		...(sponsor ? {
			profile_type_state: [{...profileState(), profile_type: "squadra"}],
			profilo_squadra: [{nascosto: false, nome_societa: "Squadra B16", categoria_attuale: "Calcio a 11 maschile::FIGC-LND — Promozione"}],
			localita_profilo: [{sottoprofilo: "squadra", regione: "Lazio", citta: "Roma"}],
		} : {}),
	});
	const announcement = id => ({
		uuid: id, stato_annuncio: unlisted ? "in_revisione" : "pubblicato", nascosto: false, privato: false,
		profile_admin_hidden: hidden, eliminato_il: null, tipologia_annuncio: announcementType,
		titolo_annuncio: "Ricerca Staff B16", autore_annuncio: profileId, creato_il: clock,
		annuncio_staff_sportivo: {descrizione_aggiuntiva: "Descrizione fixture", figure_professionali: ["Allenatore"]},
		localita_annuncio: [{regione: "Lazio", citta: "Roma"}],
		...(sponsor ? {
			tipologia_annuncio: "annuncio_squadra_cerca_sponsor",
			annuncio_squadra_cerca_sponsor: {offerta_fornita: "Visibilità"},
			localita_annuncio: [],
		} : {}),
	});
	const client = {from(table) {
		const operations = [];
		const query = {};
		for (const method of ["select", "is", "eq", "neq", "not", "like", "in", "or", "order", "limit", "range", "maybeSingle"]) {
			query[method] = (...args) => { operations.push([method, ...args]); return query; };
		}
		query.then = (ok, fail) => {
			const single = operations.some(([method]) => method === "maybeSingle");
			const head = operations.some(([method, , options]) => method === "select" && options?.head);
			let rows = {
				annuncio: [announcement(announcementId), announcement(similarId)],
				profilo: [profile()], profilo_staff_sportivo: single ? [staff] : [],
				localita_profilo: [{id_sottoprofilo: 9, regione: "Lazio", citta: "Roma"}],
				media_annuncio: [{id: 1}], link_social_annuncio: [{sublink: "https://example.test/fixture"}],
			}[table] ?? [];
			if (table === "annuncio") rows = rows.filter(row => operations.every(([method, key, value]) => {
				if (method === "eq") return row[key] === value;
				if (method === "neq") return row[key] !== value;
				if (method === "in") return value.includes(row[key]);
				return true;
			}));
			const data = head ? null : single ? rows[0] ?? null : rows;
			reads.push({table, operations, bytes: head ? 0 : Buffer.byteLength(JSON.stringify(data))});
			const delay = paused?.matches(table, operations) ? paused.promise : null;
			return Promise.resolve(delay).then(() => ({data, count: head ? 3 : rows.length, error: null})).then(ok, fail);
		};
		return query;
	}};
	function cache(fn) {
		return (...args) => {
			if (!request.has(fn)) request.set(fn, []);
			const values = request.get(fn);
			const existing = values.find(entry => args.length === entry.args.length && args.every((arg, index) => arg === entry.args[index]));
			if (existing) return existing.result;
			const result = fn(...args);
			values.push({args, result});
			return result;
		};
	}
	function load(base) {
		const file = [base, base + ".ts", base + ".tsx", resolve(base,"index.ts")].find(existsSync);
		assert(file, base);
		if (modules.has(file)) return modules.get(file).exports;
		const loaded = {exports: {}};
		modules.set(file,loaded);
		const {outputText} = ts.transpileModule(readFileSync(file,"utf8"), {
			fileName: file, compilerOptions: {module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022, jsx: ts.JsxEmit.ReactJSX, esModuleInterop: true},
		});
		const imports = name => {
			if (name === "@/lib/supabase/admin") return {createAdminClient: () => client};
			if (name === "@/features/profilo/server/public-team-profiles") return {loadPublicTeamProfiles: async () => []};
			if (name === "react") return {...require("react"), cache};
			if (name === "server-only") return {};
			if (name.startsWith("@/")) return load(resolve(root,"apps/web/src",name.slice(2)));
			if (name.startsWith(".")) return load(resolve(dirname(file),name));
			if (name.startsWith("@bacheca/")) return load(require.resolve(name));
			return require(name);
		};
		new Function("require","module","exports","Date","fetch","process",outputText)(
			imports,loaded,loaded.exports,FixtureDate,() => { throw new Error("Fixture uses local data only"); },{env: {}},
		);
		return loaded.exports;
	}
	const web = name => load(resolve(root,"apps/web/src",name));
	const announcements = web("features/annunci/server/queries");
	const profiles = web("features/dettagli-profilo/server/profile-detail-query");
	const {announcementMetadataDescription, profileMetadataDescription} = web("server/structured-data");
	const announcementDetail = cache(announcements.loadPublicAnnouncementDetail);
	const profileDetail = cache(profiles.getProfileDetail);
	const announcementMeta = async () => {
		const result = await (announcements.loadPublicAnnouncementMetadata?.(announcementId) ?? announcementDetail(announcementId));
		if (result.status !== "success") return result;
		const a = result.announcement;
		return {status: result.status, title: a.title, description: announcementMetadataDescription(a),
			image: a.shareImageUrl, author: a.author, isListed: a.isListed, moderationStatus: a.moderationStatus};
	};
	const profileMeta = async () => {
		const result = await (profiles.getProfileDetailMetadata?.(profileId,type) ?? profileDetail(profileId,type));
		if (result.status !== "ok") return result;
		return {status: result.status, title: result.profile.title, description: profileMetadataDescription(result.profile), image: result.profile.imageUrl};
	};
	return {
		hasSeparateMetadata: Boolean(announcements.loadPublicAnnouncementMetadata && profiles.getProfileDetailMetadata),
		announcementDetail: () => announcementDetail(announcementId),
		profileDetail: () => profileDetail(profileId,type),
		operations: {
			"annuncio-metadati": announcementMeta,
			"annuncio-pagina": () => Promise.all([announcementMeta(), announcementDetail(announcementId)]),
			"annuncio-anteprima": () => Promise.all([announcementMeta(), announcementDetail(announcementId)]),
			"profilo-metadati": profileMeta,
			"profilo-pagina": () => Promise.all([profileMeta(), profileDetail(profileId,type)]),
			"schede-profilo": () => announcements.loadPublicProfileAnnouncements(client,profileId,type),
		},
		start(name) { request = new Map(); reads = []; unlisted = name === "annuncio-anteprima"; },
		stats: () => ({queries: reads.length, bytes: reads.reduce((total,row) => total + row.bytes,0)}),
		baseReads(table) {
			return reads.filter(row => row.table === table && row.operations.some(([op]) => op === "maybeSingle")).length;
		},
		pause(matches) {
			const {promise, resolve} = Promise.withResolvers();
			paused = {promise, matches};
			return () => { resolve(); paused = null; };
		},
		hide() { hidden = true; },
		revokeVerification() { verified = false; },
		async sponsorCard() {
			sponsor = true;
			const [card] = await announcements.loadPublicAnnouncementsByIds([announcementId]);
			return card;
		},
	};
}

const fixture = harness();
const report = {};
for (const [name, run] of Object.entries(fixture.operations)) {
	const latency = [];
	let result;
	let stats;
	for (let sample = -2; sample < 12; sample++) {
		fixture.start(name);
		const start = performance.now();
		const actual = JSON.parse(JSON.stringify(await run()));
		const elapsed = performance.now() - start;
		if (sample < 0) continue;
		latency.push(elapsed);
		if (result !== undefined) assert.deepEqual(actual,result,name);
		if (stats !== undefined) assert.deepEqual(fixture.stats(),stats,name);
		result = actual;
		stats = fixture.stats();
	}
	const sorted = latency.toSorted((a,b) => a-b);
	report[name] = {...stats, latencyMs: {p50: sorted[5], p95: sorted[11]}, result};
}
assert.equal(report["annuncio-metadati"].result.status,"success");
assert.equal(report["annuncio-anteprima"].result[0].isListed,false);
assert.equal(report["profilo-metadati"].result.status,"ok");
assert.equal(report["profilo-metadati"].result.title,"Staff sportivo");
assert.equal(report["schede-profilo"].result.announcements.length,2);
fixture.start("annuncio-anteprima");
assert.deepEqual((await fixture.operations["schede-profilo"]()).announcements,[]);
if (fixture.hasSeparateMetadata) {
	for (const [name, table, detail, isOptional] of [
		["annuncio-metadati", "annuncio", fixture.announcementDetail, (table, ops) =>
			table === "annuncio" && ops.some(([op]) => op === "neq")],
		["profilo-metadati", "profilo", fixture.profileDetail, table => table === "annuncio"],
	]) {
		fixture.start(name);
		const resume = fixture.pause(isOptional);
		const pending = detail();
		try {
			const metadata = await Promise.race([fixture.operations[name](), new Promise(resolve => setImmediate(resolve))]);
			assert.deepEqual(metadata,report[name].result,name);
			assert.equal(fixture.baseReads(table),1,name);
		} finally {
			resume();
			await pending;
		}
	}
}
assert.equal(report["annuncio-metadati"].result.author.officialVerified,true);
assert.equal(report["profilo-pagina"].result[1].profile.officialVerified,true);
fixture.revokeVerification();
fixture.start("annuncio-metadati");
assert.equal((await fixture.operations["annuncio-metadati"]()).author.officialVerified,false);
fixture.start("profilo-pagina");
assert.equal((await fixture.profileDetail()).profile.officialVerified,false);
fixture.hide();
for (const name of ["annuncio-metadati","profilo-metadati"]) {
	fixture.start(name);
	assert.deepEqual(await fixture.operations[name](),{status:"not-found"});
}
assert.deepEqual((await fixture.operations["schede-profilo"]()).announcements,[]);
const sponsorFixture = harness();
const sponsorCard = await sponsorFixture.sponsorCard();
assert.equal(sponsorCard.region,"Lazio");
const rows = new Map(sponsorCard.cardRows.map(({label,value}) => [label,value]));
assert.equal(rows.get("Sede della squadra"),"Lazio, Roma");
assert.match(rows.get("Categoria attuale prima squadra"),/Promozione/);
console.log(JSON.stringify(report,null,2));

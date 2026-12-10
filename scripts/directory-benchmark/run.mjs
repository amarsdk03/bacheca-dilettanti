import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {existsSync, readFileSync, realpathSync, writeFileSync} from "node:fs";
import {createRequire} from "node:module";
import {cpus, platform, release} from "node:os";
import {dirname, resolve, sep} from "node:path";
import {fileURLToPath} from "node:url";
import {performance} from "node:perf_hooks";
import {parseArgs} from "node:util";
import ts from "typescript";
import {PGlite} from "../../tests/helpers/pglite.mjs";
import {directorySqlTransport} from "./sql-transport.mjs";
import {checkProfileCases} from "./profile-cases.mjs";
import {
	CATEGORIE_CALCIO_GROUPS, OTHER_CATEGORY_GROUPS, categoryLabel, normalizeCategories,
} from "../../packages/announcements/src/features/pubblica-annuncio/types/category-catalog.ts";
import {
	STAFF_CATEGORY_FILTER_OPTIONS, normalizeStaffCategories, staffCategoryLabel,
} from "../../packages/announcements/src/features/pubblica-annuncio/types/staff-category-catalog.ts";

const root = fileURLToPath(new URL("../../", import.meta.url));
const require = createRequire(import.meta.url);
const clock = "2026-12-01T12:00:00.000Z";
const seed = "b1300000000000000000000000000001";
const fixtureSeed = 13001;
const baselineTarget = "20261205125951";
const cardinalities = [96, 640, 1600];
const golden = new URL("golden-v1.json", import.meta.url);
const read = path => readFileSync(resolve(root, path), "utf8").replaceAll("\r\n", "\n");

class FixtureDate extends Date {
	constructor(...args) { super(...(args.length ? args : [clock])); }
	static now() { return Date.parse(clock); }
}

function webLoader(client, reader, profileReader = "legacy", previousWorktree) {
	const sourceRoot = realpathSync(previousWorktree ?? root);
	const workspaceRequire = createRequire(resolve(sourceRoot, "package.json"));
	const cache = new Map();
	function load(base) {
		const file = [base, base + ".ts", base + ".tsx", resolve(base, "index.ts")].find(existsSync);
		assert(file, `Missing fixture module ${base}`);
		if (cache.has(file)) return cache.get(file).exports;
		const loaded = {exports: {}};
		cache.set(file, loaded);
		const {outputText} = ts.transpileModule(read(file), {
			fileName: file, compilerOptions: {module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022, jsx: ts.JsxEmit.ReactJSX, esModuleInterop: true},
		});
		function importModule(name) {
			if (name === "@/lib/supabase/admin") return {createAdminClient: () => client};
			if (name === "server-only") return {};
			if (name.startsWith("@/")) return load(resolve(sourceRoot, "apps/web/src", name.slice(2)));
			if (name.startsWith("@bacheca/")) {
				const sourceFile = realpathSync(workspaceRequire.resolve(name));
				if (previousWorktree) {
					assert(sourceFile.startsWith(resolve(sourceRoot, "packages") + sep), `Workspace outside previous checkout: ${name}`);
				}
				return load(sourceFile);
			}
			if (name.startsWith(".")) return load(resolve(dirname(file), name));
			if (["node:crypto", "sharp", "react", "react/jsx-runtime", "lucide-react"].includes(name)) return require(name);
			throw new Error(`Unsupported reader dependency: ${name}`);
		}
		const denyFetch = () => { throw new Error("Directory fixture prohibits network requests"); };
		new Function("require", "module", "exports", "Date", "fetch", "process", outputText)(
			importModule, loaded, loaded.exports, FixtureDate, denyFetch,
			{env: {ANNOUNCEMENT_DIRECTORY_READER: reader, PROFILE_DIRECTORY_READER: profileReader}},
		);
		return loaded.exports;
	}
	return name => load(resolve(sourceRoot, "apps/web/src/features", name));
}

async function seedDatabase(db, accountCount, target) {
	const base = "supabase/bootstrap/b04/";
	const manifest = JSON.parse(read(base + "manifest.json"));
	assert(Object.keys(manifest.migrations).some(name => name.startsWith(target + "_")), "Unrecognized schema checkpoint");
	for (const [file, hash] of [
		...["roles.sql", "platform.sql", "application.sql"].map(name => [base + name, manifest.artifacts[name]]),
		...Object.entries(manifest.migrations).sort(([a], [b]) => a.localeCompare(b))
			.filter(([name]) => name.slice(0, 14) <= target)
			.map(([name, hash]) => ["supabase/migrations/" + name, hash]),
	]) {
		const sql = read(file);
		assert.equal(createHash("sha256").update(sql).digest("hex"), hash, file);
		await db.exec(sql);
	}
	await db.exec(`set timezone to 'UTC';
		create temporary table directory_config(account_count int, fixture_seed bigint, fixture_clock timestamptz)`);
	await db.query("insert into directory_config values ($1,$2,$3)", [accountCount, fixtureSeed, clock]);
	try { await db.exec(read("scripts/directory-benchmark/fixture.sql")); }
	catch (error) { throw new Error(`Fixture SQL failed (${error.code}): ${error.message}`); }
	const {rows: [inventory]} = await db.query(`select (select count(*)::int from public.utente) accounts,
		(select count(*)::int from public.profilo_giocatore)+(select count(*)::int from public.profilo_staff_sportivo) subprofiles,
		(select count(*)::int from public.annuncio) announcements,
		(select count(*)::int from private.regional_publication) publications`);
	await db.exec("set role service_role");
	return inventory;
}

function scenarios(load) {
	const {loadPublicAnnouncementDirectory} = load("annunci/server/queries");
	const {getProfileDirectory} = load("profili/server/queries");
	const {parseAnnouncementDirectoryQuery} = load("annunci/announcement-model");
	const {parseProfileDirectoryQuery} = load("profili/profile-directory-model");
	const announce = params => () => loadPublicAnnouncementDirectory(parseAnnouncementDirectoryQuery(params));
	const profiles = params => () => getProfileDirectory(parseProfileDirectoryQuery({seed, ...params}));
	return {
		"annunci-pagina": announce({}),
		"annunci-ultima": announce({page: "999"}),
		"annunci-filtri": announce({type: "annuncio_giocatore", q: "calcio", regione: ["Lazio","Sicilia"], annoDa: "1996", genere: "Uomo"}),
		"annunci-vuoti": announce({q: "nessun risultato", page: "999"}),
		"profili-ranking": profiles({}),
		"profili-filtri": profiles({type: "giocatore", regione: ["Lazio","Sicilia"], ruolo: "Portiere", q: "campione"}),
		"profili-staff": profiles({type: "staff-sportivo", figura: "Allenatore"}),
		"profili-ultima": profiles({page: "999"}),
		"profili-vuoti": profiles({q: "nessun risultato", page: "999"}),
	};
}

function observable(result) {
	assert.equal(result.error, false, "Reader returned an error");
	const {announcements, profiles, total, currentPage, totalPages, regionCounts} = result;
	return {
		ids: announcements?.map(row => row.id) ?? profiles.map(row => `${row.id}:${row.type}`),
		total, currentPage, totalPages, regionCounts: regionCounts ?? null,
	};
}

async function checkAnnouncementCases(db) {
	await db.exec("reset role");
	await db.exec(read("scripts/directory-benchmark/announcement-cases.sql"));
	await db.exec("set role service_role");
	const reader = (mode, client = directorySqlTransport(db).client) => {
		const load = webLoader(client, mode);
		const {parseAnnouncementDirectoryQuery} = load("annunci/announcement-model");
		const {loadPublicAnnouncementDirectory} = load("annunci/server/queries");
		return params => loadPublicAnnouncementDirectory(parseAnnouncementDirectoryQuery(params));
	};
	const legacy = reader("legacy"), sql = reader("sql");
	for (const [q, count, filters] of [
		["citta_ difensore centrale serie D",1], ["citta_ +1",1], ["citta_ 2002 punta",1],
		["citta_ 50% / business",1], ["citta_ 01/11/2026 19:45",1], ["citta_ caffe_blu",1],
		["citta_ atletica rinnovata",1], ["citta_ conseguito allenatore",1], ["citta_ CSI Open",1],
		["citta_ corso 2014–2018",1], ["citta_ elite argento 1°: invito",1],
		["citta_ Segreto",0], ["citta_ VecchioClub",0], ["citta_ Nascosta",0], ["citta_ Riservata",0],
		["citta_ Moderata",0], ["citta_ IstanzaStorica",1],
		["finegiornata 24:00",0], ["finegiornata specificato",1],
		["citta_ privato",0], ["citta_ sponsor",1], ["citta_ %",1], ["citta_ %_",0],
		["citta_",1,{type:"annuncio_giocatore",tipologia:"Calcio 11",ruolo:"Difensore centrale",regione:"Lazio"}],
		["citta_",4,{type:"annuncio_squadra",page:"9007199254740991"}], ["citta_",8],
	]) {
		const params = {q,...filters};
		const actual = await sql(params);
		assert.deepEqual(actual, await legacy(params), JSON.stringify(params));
		assert.equal(actual.error, false);
		assert.equal(actual.total, count, q);
		if (q === "citta_") {
			const expired = actual.announcements.find(a => a.type === "annuncio_squadra_cerca_sponsor");
			if (expired) {
				assert.equal(actual.announcements[0].id, expired.id);
				assert.equal(expired.isPriority, false);
			}
		}
	}
	const denied = await reader("sql", {rpc: () => ({error:{code:"fixture"},data:null})})({q:"fixture"});
	assert.equal(denied.error,true);
	const last = {q:"calcio",page:"9007199254740991"};
	const lastResult = await sql(last);
	assert.deepEqual(lastResult,await legacy(last));
	assert(lastResult.currentPage > 1 && lastResult.currentPage === lastResult.totalPages);
	const acl = await db.query(`select role,has_function_privilege(role,
		'public.announcement_directory_v1(text[],text[],jsonb,text[],bigint,integer,jsonb)','execute') allowed
		from unnest(array['anon','authenticated','service_role']) role`);
	assert.deepEqual(acl.rows.map(x => x.allowed),[false,false,true]);
	const inputs = [...new Set([...CATEGORIE_CALCIO_GROUPS,...OTHER_CATEGORY_GROUPS]
		.flatMap(group => group.opzioni.flatMap(value => [value,group.gruppo+"::"+value]))
		.concat(STAFF_CATEGORY_FILTER_OPTIONS.map(option => option.value),["Calcio 11 (Maschile)::Settore Giovanile Under 13"]))];
	for (const [kind,normalize,label] of [["category",normalizeCategories,categoryLabel],["staff",normalizeStaffCategories,staffCategoryLabel]]) {
		const {rows} = await db.query(`select source, c.keys,c.labels from unnest($1::text[]) source
			cross join lateral private.directory_categories_v1(array[source],$2) c`,[inputs,kind]);
		for (const row of rows) {
			const keys = normalize([row.source]);
			assert.deepEqual(row.keys,keys,row.source);
			assert.deepEqual(row.labels,keys.map(label),row.source);
		}
	}
	const selected = ["Calcio a 11 maschile::Qualsiasi","Calcio a 11 maschile::FIGC — Primavera 1","Calcio a 11 maschile::Storica"];
	const {rows:[group]} = await db.query("select keys from private.directory_categories_v1($1,'category')",[selected]);
	assert.deepEqual(group.keys.sort(),normalizeCategories(selected).sort());
}

function distribution(values) {
	const sorted = values.toSorted((a, b) => a - b);
	const at = fraction => Number(sorted[Math.ceil(sorted.length * fraction) - 1].toFixed(3));
	return {min: Number(sorted[0].toFixed(3)), p50: at(0.5), p95: at(0.95), max: at(1)};
}

async function measure(operation, transport, samples) {
	const runs = [];
	let result;
	for (let iteration = samples ? -2 : 0; iteration < Math.max(1, samples); iteration++) {
		transport.samples.length = 0;
		const memory = process.memoryUsage();
		let peakRss = memory.rss, peakHeap = memory.heapUsed;
		const sampleMemory = () => {
			const now = process.memoryUsage();
			peakRss = Math.max(peakRss, now.rss);
			peakHeap = Math.max(peakHeap, now.heapUsed);
		};
		const timer = setInterval(sampleMemory, 5);
		transport.observe = sampleMemory;
		const start = performance.now();
		let response;
		try { response = await operation(); }
		finally { clearInterval(timer); transport.observe = null; }
		const latencyMs = performance.now() - start;
		sampleMemory();
		if (transport.failures.length) throw transport.failures[0];
		const observed = observable(response);
		if (result) assert.deepEqual(observed, result);
		result = observed;
		if (iteration < 0 || !samples) continue;
		runs.push({
			queries: transport.samples.length,
			rows: transport.samples.reduce((sum, query) => sum + query.rows, 0),
			bytes: transport.samples.reduce((sum, query) => sum + query.bytes, 0),
			dbMs: transport.samples.reduce((sum, query) => sum + query.dbMs, 0),
			latencyMs, rssStartMiB: memory.rss / 2**20, rssPeakMiB: peakRss / 2**20,
			heapIncreaseMiB: (peakHeap - memory.heapUsed) / 2**20,
		});
	}
	return {result, metrics: runs.length ? Object.fromEntries(
		Object.keys(runs[0]).map(key => [key, distribution(runs.map(run => run[key]))]),
	) : null};
}

function checkFixture(accounts, results) {
	const n = Array.from({length: accounts}, (_, index) => index + 1);
	const visible = n.filter(i => i%19 && i%23);
	const players = visible.filter(i => i%17 && i%31).length;
	const staff = visible.filter(i => i%2 === 0 && i%27 && i%29 && i%43).length;
	const announcements = n.filter(i => i%11 && i%13 && i%17 && i%31 && i%37)
		.reduce((count, i) => count + (i%6 ? 1 : 2), 0);
	assert.equal(results["profili-ranking"].total, players + staff);
	assert.equal(results["profili-staff"].total, staff);
	assert.equal(results["annunci-pagina"].total, announcements);
	for (const section of ["annunci", "profili"]) {
		const last = results[`${section}-ultima`];
		assert.equal(last.currentPage, last.totalPages);
		assert.deepEqual(results[`${section}-vuoti`], {ids: [], total: 0, currentPage: 1, totalPages: 1, regionCounts: {}});
		const filtered = results[`${section}-filtri`];
		assert(filtered.total > 0 && filtered.regionCounts.Sicilia > 0);
		assert(Object.hasOwn(filtered.regionCounts, "Veneto"), "Facet must omit the selected region filter");
	}
}

const {values} = parseArgs({options: {
	check: {type: "boolean"}, "write-golden": {type: "boolean"}, plans: {type: "boolean"},
	samples: {type: "string", default: "12"},
	reader: {type: "string", default: "legacy"},
	"profile-reader": {type: "string", default: "legacy"},
	"schema-target": {type: "string"},
	"previous-worktree": {type: "string"},
}});
assert(!(values.check && values["write-golden"]));
assert(["legacy","sql"].includes(values.reader));
const profileReader = values["profile-reader"];
assert(["legacy","sql"].includes(profileReader));
const target = values["schema-target"] ?? (profileReader === "sql" ? "20261206195447" : values.reader === "sql" ? "20261206123100" : baselineTarget);
assert.match(target, /^\d{14}$/u);
assert(!values["write-golden"] || target === baselineTarget);
const samples = values.check || values["write-golden"] ? 0 : Number(values.samples);
assert(Number.isInteger(samples) && samples >= 0 && samples <= 100);
const results = {};
const report = {
	fixtureVersion: 1, clock, seed, fixtureSeed, target, reader: values.reader, profileReader, warmups: samples ? 2 : 0, samples,
	fixtureSha256: createHash("sha256").update(read("scripts/directory-benchmark/fixture.sql")).digest("hex"),
	environment: {os: platform(), release: release(), cpu: cpus()[0]?.model, logicalCpus: cpus().length,
		node: process.version, pglite: JSON.parse(read("node_modules/@electric-sql/pglite/package.json")).version},
	scales: {},
};

for (const accounts of cardinalities) {
	await using db = await PGlite.create();
	const {rows: [{version}]} = await db.query("select version()");
	const inventory = await seedDatabase(db, accounts, target);
	const transport = directorySqlTransport(db);
	report.environment.database = version;
	const scale = report.scales[accounts] = {target, inventory, scenarios: {}};
	results[accounts] = {};
	const operations = scenarios(webLoader(transport.client, values.reader, profileReader));
	const legacy = scenarios(webLoader(directorySqlTransport(db).client, "legacy"));
	const previous = values["previous-worktree"] && scenarios(webLoader(
		directorySqlTransport(db).client, "legacy", "legacy", values["previous-worktree"],
	));
	for (const [name, run] of Object.entries(operations)) {
		const {result, metrics} = await measure(run, transport, samples);
		results[accounts][name] = result;
		if (previous) assert.deepEqual(observable(await previous[name]()), result, `Previous reader: ${name}`);
		scale.scenarios[name] = metrics;
		if ((name.startsWith("annunci-") ? values.reader : profileReader) === "sql") assert.deepEqual(await run(), await legacy[name](), name);
	}
	checkFixture(accounts, results[accounts]);
	if (values.plans) scale.plans = await transport.explain();
	if (profileReader === "sql" && accounts === cardinalities[0]) {
		const client = directorySqlTransport(db).client;
		try {
			await checkProfileCases(db, webLoader(client, "legacy", "sql"), webLoader(client, "legacy"), read("scripts/directory-benchmark/profile-cases.sql"));
		} finally {
			await db.exec("rollback");
		}
		const failed = webLoader({rpc: () => ({error:{code:"fixture"},data:null})},"legacy","sql");
		const result = await failed("profili/server/queries").getProfileDirectory(failed("profili/profile-directory-model").parseProfileDirectoryQuery({}));
		assert.deepEqual(result,{profiles:[],total:0,totalPages:1,currentPage:1,error:true});
	}
	if (values.reader === "sql" && accounts === cardinalities[0]) await checkAnnouncementCases(db);
}

if (values["write-golden"]) writeFileSync(golden, JSON.stringify(results, null, 2) + "\n");
else assert.deepEqual(results, JSON.parse(readFileSync(golden, "utf8")), "Directory results differ from fixture v1");
console.log(JSON.stringify(report, null, 2));

import {announcementKey, images} from "./helpers/media-fixtures.mjs";
import assert from "node:assert/strict";
import {existsSync, readFileSync} from "node:fs";
import {createRequire} from "node:module";
import path from "node:path";
import {test} from "node:test";
import {fileURLToPath} from "node:url";
import ts from "typescript";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const require = createRequire(import.meta.url);

function sourceLoader(overrides = {}) {
	const cache = new Map();
	function load(file) {
		if (cache.has(file)) return cache.get(file).exports;
		const loadedModule = {exports: {}};
		cache.set(file, loadedModule);
		const {outputText} = ts.transpileModule(readFileSync(file, "utf8"), {
			compilerOptions: {module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022, jsx: ts.JsxEmit.ReactJSX, esModuleInterop: true},
			fileName: file,
		});
		const localRequire = (specifier) => {
			if (Object.hasOwn(overrides, specifier)) return overrides[specifier];
			if (specifier === "server-only") return {};
			if (specifier.startsWith("@bacheca/announcements/")) return load(path.join(root, "packages/announcements/src", specifier.slice("@bacheca/announcements/".length) + ".ts"));
			if (!specifier.startsWith("@/") && !specifier.startsWith(".")) return require(specifier);
			const base = specifier.startsWith("@/")
				? path.join(root, "apps/web/src", specifier.slice(2))
				: path.resolve(path.dirname(file), specifier);
			const target = [base, `${base}.ts`, `${base}.tsx`].find(existsSync);
			if (!target) throw new Error(`Cannot resolve ${specifier}`);
			return load(target);
		};
		new Function("require", "module", "exports", outputText)(localRequire, loadedModule, loadedModule.exports);
		return loadedModule.exports;
	}
	return (relative) => load(path.join(root, relative));
}

test("metadata builder emits contextual canonical, social image and robots", () => {
	const previous = process.env.NEXT_PUBLIC_SITE_URL;
	process.env.NEXT_PUBLIC_SITE_URL = "https://www.bachecadilettanti.it";
	try {
		const {dynamicMetadata} = sourceLoader()("apps/web/src/server/metadata.ts");
		const metadata = dynamicMetadata({
			title: "Mario Rossi · Giocatore",
			description: "Profilo pubblico di Mario Rossi.",
			canonicalPath: "/profili",
			openGraphPath: "/profili?type=giocatore",
			image: {url: "https://cdn.example/mario.webp", alt: "Foto di Mario", width: 1024, height: 1024},
			twitterCard: "summary",
			index: false,
			follow: true,
		});

		assert.equal(metadata.title, "Mario Rossi · Giocatore - Bacheca Dilettanti");
		assert.equal(metadata.alternates.canonical, "/profili");
		assert.equal(metadata.openGraph.url, "/profili?type=giocatore");
		assert.deepEqual(metadata.openGraph.images[0], {
			url: "https://cdn.example/mario.webp", alt: "Foto di Mario", width: 1024, height: 1024,
		});
		assert.deepEqual(metadata.twitter.images, metadata.openGraph.images);
		assert.equal(metadata.twitter.card, "summary");
		assert.equal(metadata.robots.index, false);
		assert.equal(metadata.robots.googleBot.index, false);
		assert.equal(metadata.robots.googleBot["max-image-preview"], "large");
	} finally {
		if (previous === undefined) delete process.env.NEXT_PUBLIC_SITE_URL;
		else process.env.NEXT_PUBLIC_SITE_URL = previous;
	}
});

test("metadata descriptions are normalized and shortened on a word boundary", () => {
	const {metadataDescription} = sourceLoader()("apps/web/src/server/metadata.ts");
	const result = metadataDescription(`  ${"parola ".repeat(40)}  `);
	assert.ok(result.length <= 180);
	assert.ok(result.endsWith("…"));
	assert.doesNotMatch(result, /\s{2,}/);
});

function metadataImageRoute({listed = true, trashed = false, professional = false, owns = false, bound = true, adminHidden = () => false, mediaPath = announcementKey("image/webp"), regions = ["Lazio"]} = {}) {
	const admin = {
		rpc: async (name, args) => {assert.equal(name, "announcement_image_bound_v1"); assert.equal(args.p_path, mediaPath); return {data: bound};},
		from() {
			const calls = [];
			return {
				select() { return this; },
				is(column,value) { calls.push([column,value]); return this; },
				in(key, values) { calls.push([key,values]); return this; },
				eq(key, value) { calls.push([key,value]); return this; },
				async maybeSingle() {
					if (calls.some(([key, values]) => key === "tipologia_annuncio" && !values.includes(professional ? "annuncio_servizi_consulenze" : "annuncio_giocatore"))) return {data:null,error:null};
					if (trashed && calls.some(([k,v]) => k === "eliminato_il" && v === null)) return {data:null,error:null};
					if (adminHidden() && calls.some(([k,v]) => k === "profile_admin_hidden" && v === false)) return {data:null,error:null};
					return {data: {
						stato_annuncio: listed ? "pubblicato" : "in_revisione",
						nascosto: !listed,
						privato: false,
						tipologia_annuncio: professional ? "annuncio_servizi_consulenze" : "annuncio_giocatore",
						localita_annuncio: regions.map(regione => ({regione})),
						media_annuncio: [{formato_media: "image/webp", link_media: mediaPath}],
					}, error: null};
				},
			};
		},
		storage: {
			from() {
				return {async download() { if(trashed || !bound || mediaPath !== announcementKey("image/webp")) assert.fail("Unauthorized download"); return {data: new Blob([images["image/webp"]]), error: null}; }};
			},
		},
	};
	return sourceLoader({
		"@/lib/supabase/admin": {createAdminClient: () => admin},
		"@/lib/supabase/server": {createClient: async () => ({from() {
			const query = admin.from();
			if (!owns) query.maybeSingle = async () => ({data: null, error: null});
			return query;
		}})},
		"@/features/annunci/announcement-model": {isValidAnnouncementId: (value) => /^[0-9a-f-]{36}$/.test(value)},
		"@/features/annunci/announcement-visibility": {
			isAnnouncementListed: (status, hidden, privateAnnouncement) => status === "pubblicato" && hidden === false && privateAnnouncement === false,
		},
	})("apps/web/src/app/api/metadata/annuncio-immagine/route.ts");
}

test("announcement metadata image route serves listed media without persistent caching", async () => {
	const {GET} = metadataImageRoute({listed: true});
	const response = await GET(new Request("https://example.test/api/metadata/annuncio-immagine?id=11111111-1111-4111-8111-111111111111"));
	assert.equal(response.status, 200);
	assert.equal(response.headers.get("content-type"), "image/webp");
	assert.equal(response.headers.get("cache-control"), "private, no-store, max-age=0");
	assert.deepEqual(Buffer.from(await response.arrayBuffer()), images["image/webp"]);
});

test("announcement metadata image route never persistently caches an unlisted preview", async () => {
	const {GET} = metadataImageRoute({listed: false});
	const response = await GET(new Request("https://example.test/api/metadata/annuncio-immagine?id=11111111-1111-4111-8111-111111111111"));
	assert.equal(response.status, 200);
	assert.equal(response.headers.get("cache-control"), "private, no-store, max-age=0");
});

test("the same announcement image URL is checked again after profile moderation", async () => {
	let hidden = false;
	const {GET} = metadataImageRoute({adminHidden: () => hidden});
	const url = "http://localhost/api/metadata/annuncio-immagine?id=11111111-1111-4111-8111-111111111111";
	for (const expected of [200, 404, 200]) {
		const response = await GET(new Request(url));
		assert.equal(response.status, expected);
		assert.equal(response.headers.get("cache-control"), "private, no-store, max-age=0");
		hidden = !hidden;
	}
});

test("announcement metadata image is unavailable for suspended professional content", async () => {
	for (const regions of [[], ["Lombardia"]]) {
		const {GET} = metadataImageRoute({professional: true, regions});
		const response = await GET(new Request("https://example.test/api/metadata/annuncio-immagine?id=11111111-1111-4111-8111-111111111111"));
		assert.equal(response.status, 404);
	}
});

test("owner preview of a suspended image requires the session read and stays private", async () => {
	for (const owns of [false, true]) {
		const {GET} = metadataImageRoute({professional: true, owns});
		const response = await GET(new Request("https://example.test/api/metadata/annuncio-immagine?id=11111111-1111-4111-8111-111111111111&owner=1"));
		assert.equal(response.status, owns ? 200 : 404);
		assert.match(response.headers.get("cache-control"), /private, no-store/);
	}
});

test("trash image and malformed IDs return a non-cacheable 404 before touching Storage", async () => {
  const {GET}=metadataImageRoute({trashed:true});
  for(const id of ["11111111-1111-4111-8111-111111111111","invalid"]) {
    const response=await GET(new Request("https://example.test/api/metadata/annuncio-immagine?id="+id));
    assert.equal(response.status,404); assert.equal(response.headers.get("cache-control"),"private, no-store, max-age=0");
    assert.equal(await response.text(),"");
  }
});

test("media reader rejects a malformed key and a canonical key bound to a different resource before download", async () => {
  for (const options of [{mediaPath: "bad.webp"}, {bound: false}]) {
    const {GET} = metadataImageRoute(options);
    assert.equal((await GET(new Request("http://localhost/api/metadata/annuncio-immagine?id=11111111-1111-4111-8111-111111111111"))).status, 404);
  }
});

test("sitemap omits trash and its route is rendered dynamically", async () => {
  let excluded=false;
  const query={ select(){return this;},in(){return this;},is(k,v){excluded=k==="eliminato_il"&&v===null;return this;},or(){return this;},eq(){return this;},order(){return this;},range(){return this;},
    then(resolve){return Promise.resolve({data:excluded?[]:[{uuid:"trashed-id",creato_il:null}],error:null}).then(resolve);} };
  const load=sourceLoader({"@/lib/supabase/admin":{createAdminClient:()=>({from:()=>query})},"@/lib/articles":{},"@/server/metadata":{}});
  assert.deepEqual(await load("apps/web/src/server/sitemap-data.ts").loadSitemapAnnouncements(),[]);
  assert.equal(load("apps/web/src/app/sitemap.ts").dynamic,"force-dynamic");
});

test("sitemap fails as a whole if fetching the second batch fails", async () => {
  const load = sourceLoader({
    "@/lib/supabase/admin": {
      createAdminClient: () => ({from(table) {
        return {
          select() {return this;}, in() {return this;}, is() {return this;},
          not() {return this;}, eq() {return this;}, order() {return this;},
          async range(offset) {
            if (table === "profilo") return {data: [], error: null};
            if (!offset) return {data: Array.from({length: 1000}, (_, n) => ({uuid: String(n), creato_il: null})), error: null};
            return {data: null, error: {code: "FIXTURE_BATCH_FAILED"}};
          },
        };
      }}),
    },
    "@/lib/articles": {getAllArticles: () => []},
  });
  await assert.rejects(load("apps/web/src/app/sitemap.ts").default(), /SITEMAP_ANNOUNCEMENTS_UNAVAILABLE/);
});

test("sitemap preserves public detail URLs even when optional dates are unavailable", async () => {
  const load = sourceLoader({
    "@/server/sitemap-data": {
      loadSitemapProfiles: async () => [{id: "profile", type: "squadra", updatedAt: "invalid date"}],
      loadSitemapAnnouncements: async () => [{id: "announcement", createdAt: null}],
    },
    "@/lib/articles": {getAllArticles: () => []},
    "@/server/metadata": {getSiteUrl: path => "http://127.0.0.1:3100" + path},
  });
  const entries = await load("apps/web/src/app/sitemap.ts").default();
  assert(entries.some(({url,lastModified}) => url.endsWith("/dettagli-profilo?id=profile&amp;type=squadra") && lastModified === undefined));
  assert(entries.some(({url,lastModified}) => url.endsWith("/dettagli-annuncio?id=announcement") && lastModified === undefined));
});

test("announcement structured data links teams without exposing anonymous authors", () => {
  const load = sourceLoader({"@/server/metadata": {
    metadataDescription: value => value,
    SITE_NAME: "Fixture",
    getSiteUrl: path => "http://127.0.0.1:3100" + path,
  }});
  const {announcementStructuredData} = load("apps/web/src/server/structured-data.ts");
  const announcement = {title: "Annuncio", description: "Descrizione", author: {
    kind: "registered", profileType: "squadra", profileId: "team", title: "Squadra",
  }};
  const get = () => announcementStructuredData(announcement, "/dettagli-annuncio?id=one").mainEntity.author;
  assert.deepEqual(get(), {"@type": "SportsTeam", name: "Squadra", url: "http://127.0.0.1:3100/dettagli-profilo?id=team&type=squadra"});
  announcement.author.anonymousName = true;
  assert.deepEqual(get(), {"@type": "Organization", name: "Fixture"});
});

test("the Web error boundary exposes retry and suppresses exception details", () => {
  const load = sourceLoader({"@/components/ui/button": {Button: "button"}});
  const {default: WebError} = load("apps/web/src/app/error.tsx");
  let retries = 0;
  const element = WebError({error: new Error("private diagnostic"), retry: () => {retries += 1;}});
  const html = require("react-dom/server").renderToStaticMarkup(element);
  assert.match(html, /role="alert"/);
  assert.match(html, /Riprova/);
  assert.doesNotMatch(html, /private diagnostic/);
  element.props.children[1].props.onClick();
  assert.equal(retries, 1);
});

test("privileged Web reads bypass the persistent fetch cache", async () => {
  const oldUrl=process.env.NEXT_PUBLIC_SUPABASE_URL,oldKey=process.env.SUPABASE_SECRET_KEY,oldFetch=globalThis.fetch;
  process.env.NEXT_PUBLIC_SUPABASE_URL="https://synthetic.example.test";process.env.SUPABASE_SECRET_KEY="synthetic-test-key";
  let options;
  try {
    globalThis.fetch=async(_input,init)=>{assert.equal(init.cache,"no-store");return new Response("{}",{status:200});};
    const load=sourceLoader({"@supabase/supabase-js":{createClient(_url,_key,opts){options=opts;return{};}}});
    load("apps/web/src/lib/supabase/admin.ts").createAdminClient();
    await options.global.fetch("https://synthetic.example.test/rest/v1/annuncio",{cache:"force-cache"});
  } finally {
    globalThis.fetch=oldFetch;
    if(oldUrl===undefined)delete process.env.NEXT_PUBLIC_SUPABASE_URL;else process.env.NEXT_PUBLIC_SUPABASE_URL=oldUrl;
    if(oldKey===undefined)delete process.env.SUPABASE_SECRET_KEY;else process.env.SUPABASE_SECRET_KEY=oldKey;
  }
});

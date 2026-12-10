import assert from "node:assert/strict";
import {readFileSync, existsSync} from "node:fs";
import {createRequire} from "node:module";
import path from "node:path";
import {fileURLToPath} from "node:url";
import {test} from "node:test";
import ts from "typescript";
import React from "react";
import {renderToStaticMarkup} from "react-dom/server";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const require = createRequire(import.meta.url);
function loader(stubs = {}) {
	const cache = new Map();
	function load(relativePath) {
		const file = path.resolve(root, relativePath);
		if (cache.has(file)) return cache.get(file).exports;
		const loaded = {exports: {}};
		cache.set(file, loaded);
		const {outputText} = ts.transpileModule(readFileSync(file, "utf8"), {
			fileName: file, compilerOptions: {module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022, jsx: ts.JsxEmit.ReactJSX, esModuleInterop: true},
		});
		new Function("require", "module", "exports", outputText)((name) => {
			if (name in stubs) return stubs[name];
			if (name === "server-only") return {};
			if (name.startsWith("@bacheca/backend/")) return load(require.resolve(name));
			const sharedPrefix = "@bacheca/announcements/";
			if (name.startsWith(sharedPrefix)) {
				const base = path.join(root, "packages/announcements/src", name.slice(sharedPrefix.length));
				return load([base, `${base}.ts`, `${base}.tsx`].find((candidate) => existsSync(candidate)));
			}
			if (name.startsWith("@/") || name.startsWith(".")) {
				const base = name.startsWith("@/") ? path.join(root, "apps/web/src", name.slice(2)) : path.resolve(path.dirname(file), name);
				return load([base, `${base}.ts`, `${base}.tsx`].find((candidate) => existsSync(candidate)));
			}
			return require(name);
		}, loaded, loaded.exports);
		return loaded.exports;
	}
	return load;
}

const model = loader()("apps/web/src/features/interessi/interest-model.ts");
const targetId = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa";
const userId = "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb";
const target = {kind: "profilo", id: targetId, profileType: "squadra"};
const account = {authUserId: "cccccccc-cccc-4ccc-8ccc-cccccccccccc", utenteId: userId, registeredAt: "2026-09-01"};
function form(overrides = {}) {
	const value = new FormData();
	for (const [key, item] of Object.entries({profileType: "giocatore", email: " User@Example.com ", phone: "", ownershipConsent: "on", sharingConsent: "on", ...overrides})) {
		if (item !== null) value.set(key, item);
	}
	return value;
}

test("interest targets require a UUID and the actual profile type for profile details", () => {
	assert.equal(model.isInterestTarget(target), true);
	assert.equal(model.isInterestTarget({kind: "annuncio", id: targetId}), true);
	for (const value of [null, {kind: "profilo", id: targetId}, {...target, profileType: "administrator"}, {...target, id: "bad"}, {...target, kind: "utente"}]) {
		assert.equal(model.isInterestTarget(value), false);
	}
});

test("contacts require at least one valid value and two independent explicit confirmations", () => {
	const valid = model.validateInterestForm(form());
	assert.deepEqual(valid.fieldErrors, {});
	assert.equal(valid.email, "user@example.com");
	assert.equal(valid.phone, null);
	assert.deepEqual(model.validateInterestForm(form({email: "", phone: "+39 (333) 123-4567"})).fieldErrors, {});
	assert.deepEqual(model.validateInterestForm(form({phone: "+39 3331234567"})).fieldErrors, {});
	for (const [overrides, field] of [
		[{email: " ", phone: " "}, "contacts"], [{email: "invalid"}, "email"],
		[{email: "a".repeat(250) + "@example.com"}, "email"], [{phone: "123"}, "phone"],
		[{phone: "333CALLME"}, "phone"], [{profileType: "invalid"}, "profileType"],
		[{ownershipConsent: null}, "ownershipConsent"], [{sharingConsent: null}, "sharingConsent"],
		[{ownershipConsent: "true"}, "ownershipConsent"],
	]) assert.ok(model.validateInterestForm(form(overrides)).fieldErrors[field]);
});

test("quota results distinguish daily and target limits and format a safe retry timestamp", () => {
	assert.equal(model.interestRpcResult({status: "success"}).status, "success");
	const daily = model.interestRpcResult({status: "daily_limit", retryAt: "2026-10-05T22:00:00Z"});
	assert.match(daily.message, /10 manifestazioni/);
	assert.match(daily.message, /6 ottobre 2026/);
	assert.equal(daily.retryAt, "2026-10-05T22:00:00.000Z");
	assert.match(model.interestRpcResult({status: "target_limit", retryAt: "bad"}).message, /60 giorni/);
	assert.equal(model.interestRpcResult({status: "target_limit", retryAt: "bad"}).retryAt, undefined);
	assert.equal(model.interestRpcResult({status: "unexpected"}).status, "error");
});

test("messages are optional, normalize line endings and count Unicode characters", () => {
	assert.equal(model.validateInterestForm(form()).message, null);
	assert.equal(model.validateInterestForm(form({message: " \t\n "})).message, null);
	assert.equal(model.validateInterestForm(form({message: " Prima riga\r\nSeconda riga "})).message, "Prima riga\nSeconda riga");
	assert.deepEqual(model.validateInterestForm(form({message: "🙂".repeat(300)})).fieldErrors, {});
	assert.equal(model.validateInterestForm(form({message: "🙂".repeat(301)})).fieldErrors.message, model.INTEREST_MESSAGE_LIMIT_ERROR);
});

function actionFixture(viewer = account, rpcResponse = {status: "success"}) {
	const calls = [];
	let clients = 0;
	const load = loader({
		"@/features/auth/server/queries": {getAuthenticatedViewer: async () => viewer},
		"@/lib/supabase/admin": {createAdminClient: () => {
			clients++;
			return {rpc: async (name, args) => {
				calls.push({name, args}); return {data: rpcResponse, error: null};
			}};
		}},
	});
	return {calls, get clients() {return clients;}, action: load("apps/web/src/features/interessi/server/actions.ts").submitInterest};
}

test("server action rejects guests, incomplete accounts and invalid forms without any write", async () => {
	for (const [viewer, status] of [[null, "guest"], [{...account, registeredAt: null}, "registration-required"]]) {
		const fixture = actionFixture(viewer);
		assert.equal((await fixture.action(target, form())).status, status);
		assert.equal(fixture.calls.length, 0);
		assert.equal(fixture.clients, 0);
	}
	const fixture = actionFixture();
	assert.equal((await fixture.action({...target, profileType: "wrong"}, form())).status, "error");
	for (const overrides of [{ownershipConsent: null}, {sharingConsent: null}, {email: ""}, {message: "a".repeat(301)}]) {
		assert.equal((await fixture.action(target, form(overrides))).status, "error");
	}
	assert.equal(fixture.calls.length, 0);
	assert.equal(fixture.clients, 0);
});

test("server action derives app identity from the session and persists only validated data", async () => {
	const fixture = actionFixture();
	const input = form({senderUserId: "spoofed", recipientUserId: "spoofed", message: " Disponibile per un colloquio "});
	assert.equal((await fixture.action(target, input)).status, "success");
	assert.deepEqual(fixture.calls, [{name: "submit_manifestazione_interesse_v2", args: {
		p_sender_user_uuid: userId, p_sender_profile_type: "giocatore", p_target_kind: "profilo", p_target_uuid: targetId,
		p_target_profile_type: "squadra", p_email: "user@example.com", p_phone: null,
		p_ownership_consent: true, p_sharing_consent: true, p_consent_version: "2026-10-05-v1",
		p_message: "Disponibile per un colloquio",
	}}]);
	assert.equal((await actionFixture(account, {status: "own_target"}).action(target, form())).status, "error");
	const pending = actionFixture(account, {status: "success", moderationStatus: "pending"});
	assert.deepEqual(await pending.action({kind: "annuncio", id: targetId.toUpperCase()}, form()),
		{status: "success", awaitingModeration: true});
	assert.equal(pending.calls[0].args.p_target_uuid, targetId);
	assert.equal(pending.calls[0].args.p_target_profile_type, null);
	const limited = {status: "target_limit", retryAt: "2026-12-03T23:00:00Z"};
	assert.deepEqual(await actionFixture(account, limited).action(target, form()), model.interestRpcResult(limited));
});

test("private history validates the request and uses only the caller's session", async () => {
	let viewer = null;
	const calls = [];
	const cursor = {date: "2026-11-29T10:00:00.123456+00:00", id: "9007199254740993"};
	const load = loader({
		"@/features/annunci/server/queries": {loadPublicAnnouncementsByIds: async ids => {
			assert.deepEqual(ids, [targetId]);
			return [{id: targetId, title: "Titolo con owner@example.test"}];
		}},
		"@/features/profili/server/queries": {loadPublicSubprofiles: async () => assert.fail("No linked profile")},
		"@/features/auth/server/queries": {getAuthenticatedViewer: async () => viewer},
		"@/lib/supabase/server": {createClient: async () => ({rpc: async (name, args) => {
			calls.push({name, args});
			return {data: {items: [{id: "1", createdAt: cursor.date, senderType: "giocatore",
				sender: {label: "Giocatore", href: null, email: "private@example.test"}, targetKind: "annuncio",
				target: {label: "Annuncio", href: "/dettagli-annuncio?id=" + targetId},
				email: "sender@example.test", phone: null, message: "Testo <b>semplice</b>",
				recipientEmail: "private@example.test"}], nextCursor: null}, error: null};
		}})},
	});
	const {loadInterestHistory} = load("apps/web/src/features/interessi/server/history.ts");
	assert.deepEqual(await loadInterestHistory("ricevute", null), {status: "unavailable"});
	viewer = account;
	assert.deepEqual(await loadInterestHistory("tutte", null), {status: "unavailable"});
	assert.deepEqual(await loadInterestHistory("ricevute", {...cursor, id: "9223372036854775808"}), {status: "unavailable"});
	assert.equal(calls.length, 0);
	const result = await loadInterestHistory("ricevute", cursor);
	assert.equal(result.status, "success");
	assert.doesNotMatch(result.page.items[0].target.label, /owner@example.test/);
	assert.match(result.page.items[0].target.label, /Titolo con/);
	assert.equal(result.page.items[0].target.href, "/dettagli-annuncio?id=" + targetId);
	assert.equal(result.page.items[0].email, "sender@example.test");
	assert.equal(result.page.items[0].message, "Testo <b>semplice</b>");
	assert.doesNotMatch(JSON.stringify(result.page), /private@example\.test/);
	assert.equal(Object.hasOwn(result.page.items[0], "moderationStatus"), false);
	assert.deepEqual(calls, [{name: "my_interest_history", args: {p_direction: "ricevute", p_cursor_date: cursor.date, p_cursor_id: cursor.id}}]);
});

test("interest readers reject incomplete pages and only project fields allowed for the viewer", async () => {
	const {readInterestHistory, readInterestQueue} = loader()(require.resolve("@bacheca/backend/interest-reads"));
	const date = "2026-11-29T10:00:00.123456+00:00";
	const historical = {
		id: "9007199254740993", createdAt: date, senderType: "giocatore",
		sender: {label: "Profilo non disponibile", href: null},
		targetKind: "annuncio", target: {label: "Annuncio non disponibile", href: null},
		email: null, phone: "0123456789", message: null,
	};
	const reply = (items, nextCursor = null) => ({rpc: async () => ({data: {items, nextCursor}, error: null})});
	assert.deepEqual(await readInterestHistory(reply([historical]), "inviate", null), {items: [historical], nextCursor: null});
	const older = {...historical, id: "9007199254740992"};
	for (const item of [null, {...older, message: undefined}, {...older, createdAt: "2026-02-31T10:00:00Z"},
		{...older, sender: {label: "Profilo", href: "/profilo-inesistente"}}, historical]) {
		assert.equal(await readInterestHistory(reply([historical, item]), "ricevute", null), null);
	}
	assert.equal(await readInterestHistory(reply([historical], {id: historical.id, date}), "ricevute", null), null);
	const rejection = {...historical, moderationStatus: "rejected", moderationReason: "Motivo"};
	assert.deepEqual(await readInterestHistory(reply([rejection]), "ricevute", null), {
		items: [{...historical, moderationStatus: null, moderationReason: null}], nextCursor: null,
	});

	const adminItem = {
		id: historical.id, createdAt: date, senderType: historical.senderType, senderProfileId: userId,
		targetKind: "annuncio", targetId, targetTitle: null, message: null, reason: null, decidedAt: null, decidedBy: null,
	};
	assert.deepEqual(await readInterestQueue(reply([{...adminItem, email: "private@example.test", phone: "0123456789"}]), "approved", null),
		{items: [adminItem], nextCursor: null});
	assert.equal(await readInterestQueue(reply([adminItem, {...adminItem, id: older.id, decidedBy: undefined}]), "approved", null), null);
	assert.equal(await readInterestQueue(reply([adminItem], adminItem.id), "approved", null), null);
});

test("history opens the requested tab and defaults to received", () => {
	for (const [query, label] of [["", "Ricevute"], ["interessi=inviate", "Inviate"], ["interessi=ricevute", "Ricevute"]]) {
		const load = loader({
			"next/navigation": {useSearchParams: () => new URLSearchParams(query)},
			"./server/history": {loadInterestHistory: () => assert.fail("History loads after mount")},
		});
		const History = load("apps/web/src/features/interessi/InterestHistorySection.tsx").default;
		const html = renderToStaticMarkup(React.createElement(History));
		assert.match(html, /Manifestazioni d’interesse/);
		assert.match(html, new RegExp('<button(?=[^>]*role="tab")(?=[^>]*aria-selected="true")[^>]*>' + label + "</button>"));
		assert.match(html, /Caricamento/);
	}
});

const activeProfileStates = types => types.map(profile_type => ({profile_type, verified_at: null, admin_hidden: false}));

test("card actions batch public targets and withhold owners and unavailable announcements without loading defaults", async () => {
	const ids = Array.from({length: 7}, (_, index) => "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa" + index);
	let viewer = account;
	const calls = [];
	const load = loader({
		"@/features/auth/server/queries": {getAuthenticatedViewer: async () => viewer},
		"@/lib/supabase/server": {createClient: () => assert.fail("No sender defaults for card labels")},
		"@/lib/supabase/admin": {createAdminClient: () => ({from(table) {
			const call = {table, filters: []};
			calls.push(call);
			const rows = {
				annuncio: [
					{uuid: ids[0], autore_annuncio: "anonymous-name-registered", creato_da: null},
					{uuid: ids[1], autore_annuncio: "no-account", creato_da: null},
					{uuid: ids[2], autore_annuncio: "no-account", creato_da: userId},
					{uuid: ids[3], autore_annuncio: "own-profile", creato_da: null},
					{uuid: ids[4], autore_annuncio: "otp-profile", creato_da: null},
					{uuid: ids[5], autore_annuncio: "hidden-profile", creato_da: null},
				],
				profilo: [{uuid: "anonymous-name-registered", uuid_utente: targetId}, {uuid: "no-account", uuid_utente: null},
					{uuid: "own-profile", uuid_utente: userId}, {uuid: "otp-profile", uuid_utente: "otp"}],
				utente: [{utente_uuid: targetId, registrato_il: "2026-09-01"}, {utente_uuid: userId, registrato_il: "2026-09-01"},
					{utente_uuid: "otp", registrato_il: null}],
			};
			return {
				select(columns) {call.columns = columns; return this;},
				eq(key, value) {call.filters.push([key, value]); return this;},
				in(key, value) {call.filters.push([key, value]); return this;},
				is(key, value) {call.filters.push([key, value]); return this;},
				then(resolve) {return resolve({data: rows[table], error: null});},
			};
		}})},
	});
	const {loadAnnouncementCardActions} = load("apps/web/src/features/interessi/server/card-actions.ts");
	assert.deepEqual(await loadAnnouncementCardActions(ids), {
		[ids[0]]: "interest", [ids[1]]: "bacheca", [ids[2]]: "unavailable", [ids[3]]: "unavailable", [ids[4]]: "bacheca",
	});
	assert.equal(calls.length, 3);
	assert.ok(calls[0].filters.some(([key, value]) => key === "uuid" && value.length === 7));
	for (const name of ["tipologia_annuncio", "eliminato_il", "profile_admin_hidden", "stato_annuncio", "nascosto", "privato"]) {
		assert.ok(calls[0].filters.some(([key]) => key === name));
	}
	assert.ok(calls.every(call => !/email|phone|telefono/.test(call.columns)));
	viewer = null;
	assert.equal((await loadAnnouncementCardActions(ids))[ids[0]], "bacheca");
	assert.deepEqual(await loadAnnouncementCardActions(["invalid"]), {});
	assert.equal(calls.length, 6);
});

function contextFixture({viewer = account, recipientUser = "recipient", registeredAt = "2026-01-01", sender = true, active = ["giocatore", "squadra"], primary = "squadra", listed = true, creator = null, recipientHeld = false} = {}) {
	const load = loader({
		"@/features/profilo/server/profile-images": {loadProfileImageUrlMap: async () => new Map()},
		"@/features/auth/server/queries": {getAuthenticatedViewer: async () => viewer},
		"@/lib/supabase/admin": {createAdminClient: () => ({from(table) {
			if (table === "profile_type_state") return {select() {return this;}, async in() {
				return {error: null, data: [{profile_id: targetId, profile_type: "squadra", verified_at: null, admin_hidden: recipientHeld}]};
			}};
			return {select() {return this;}, in(){return this;}, is() {return this;}, eq() {return this;}, async maybeSingle() {
				return {error: null, data: table === "annuncio" ? (listed ? {autore_annuncio: targetId, creato_da: creator} : null)
					: table === "profilo" ? {uuid_utente: recipientUser}
					: table === "utente" ? {registrato_il: registeredAt} : {id: 1}};
			}};
		}})},
		"@/lib/supabase/server": {createClient: async () => ({rpc: async () => ({data: [{profile_type: "squadra", email: "team@example.test"}], error: null}), from(table) {
			return {select() {return this;}, in(){return this;}, is() {return this;}, eq() {return this;}, async maybeSingle() {
				const tables = {giocatore: "profilo_giocatore", squadra: "profilo_squadra", "staff-sportivo": "profilo_staff_sportivo"};
				return {error: null, data: table === "profilo" ? (sender ? {uuid: userId, tipologia_principale: primary, profile_type_state: activeProfileStates(active)} : null)
					: active.some((type) => tables[type] === table) ? {id: 1, nome: "Goncalo", cognome: "Ramos", nome_societa: "Squadra Test"} : null};
			}};
		}})},
	});
	return load("apps/web/src/features/interessi/server/queries.ts").getInterestContext;
}

test("context hides own/anonymous/unpublished targets and only returns active owned profile choices", async () => {
	assert.equal((await contextFixture({recipientHeld: true})(target)).status, "unavailable");
	assert.equal((await contextFixture({recipientUser: userId})(target)).status, "unavailable");
	assert.equal((await contextFixture({recipientUser: null})(target)).status, "unavailable");
	assert.equal((await contextFixture({registeredAt: null})(target)).status, "unavailable");
	assert.equal((await contextFixture({listed: false})({kind: "annuncio", id: targetId})).status, "unavailable");
	assert.equal((await contextFixture({viewer: null})(target)).status, "guest");
	assert.equal((await contextFixture({sender: false})(target)).status, "profile-required");
	assert.equal((await contextFixture({active: []})(target)).status, "profile-required");
	const annuncio = {kind: "annuncio", id: targetId};
	for (const opts of [{viewer: null}, {recipientUser: null}, {registeredAt: null}]) {
		assert.equal((await contextFixture(opts)(annuncio)).status, "bacheca");
	}
	assert.equal((await contextFixture({creator: userId, recipientUser: null})(annuncio)).status, "unavailable");
	const context = await contextFixture()(target);
	assert.equal(context.profiles.find(profile => profile.type === "squadra").contacts.email, "team@example.test");
	assert.equal(context.status, "ready");
	assert.deepEqual(context.profiles.map(({type, isPrimary}) => ({type, isPrimary})), [
		{type: "giocatore", isPrimary: false}, {type: "squadra", isPrimary: true},
	]);
});

test("submission failures never report success and do not expose shared contacts", async () => {
	for (const fail of [async () => ({data: null, error: {code: "42501"}}), async () => {throw new Error("offline");}]) {
		const load = loader({
			"@/features/auth/server/queries": {getAuthenticatedViewer: async () => account},
			"@/lib/supabase/admin": {createAdminClient: () => ({rpc: fail})},
		});
		const result = await load("apps/web/src/features/interessi/server/actions.ts").submitInterest(target, form());
		assert.equal(result.status, "error");
		assert.doesNotMatch(result.message, /user@example.com/);
	}
});

function dialogFixture() {
	const element = (tag) => function DialogShell({children, className}) {return React.createElement(tag, {className}, children);};
	// Replace just the alert-dialog portal shell so the closed dialog contents
	// can be inspected by SSR; Select, Checkbox, Input and Field remain real.
	const load = loader({
		"next/navigation": {useRouter: () => ({refresh() {}})},
		"next/link": ({children, ...props}) => React.createElement("a", props, children),
		"@/features/interessi/server/actions": {submitInterest: async () => ({status: "success"})},
		"@/components/ui/alert-dialog": {
			AlertDialog: element("section"), AlertDialogContent: element("article"),
			AlertDialogHeader: element("header"), AlertDialogFooter: element("footer"),
			AlertDialogTitle: element("h2"), AlertDialogDescription: element("p"),
			AlertDialogTrigger: element("button"), AlertDialogCancel: element("button"),
		},
	});
	const {InterestDialogProvider, InterestDialogTrigger} = load("apps/web/src/features/interessi/InterestDialog.tsx");
	return (context, selected = target) => renderToStaticMarkup(React.createElement(InterestDialogProvider, {target: selected, title: "Titolo locale", context, href: `/dettagli-profilo?id=${targetId}&type=squadra`}, React.createElement(InterestDialogTrigger)));
}

test("dialog defaults to the main subprofile, blank contacts and two unchecked mandatory consents", () => {
	const render = dialogFixture();
	const profiles = [{type: "giocatore", label: "Giocatore", title: "Goncalo Ramos", imageUrl: null, isPrimary: false}, {type: "squadra", label: "Squadra", title: "Squadra Test", imageUrl: null, isPrimary: true}];
	const html = render({status: "ready", profiles});
	assert.match(html, /name="profileType" value="squadra"/);
	assert.match(html, /name="email"[^>]*value=""/);
	assert.match(html, /name="phone"[^>]*value=""/);
	assert.match(html, /<textarea[^>]*name="message"/);
	assert.match(html, /0\/300 caratteri/);
	assert.ok(html.indexOf('name="phone"') < html.indexOf('name="message"'));
	assert.equal((html.match(/aria-checked="false"/g) ?? []).length, 2);
	assert.equal((html.match(/<input(?=[^>]*type="checkbox")(?=[^>]*required="")[^>]*>/g) ?? []).length, 2);
	assert.doesNotMatch(html, /\schecked=""/);
	assert.match(html, /<button[^>]*type="submit"[^>]*disabled=""[\s\S]*?>Invia<\/button>/);
	assert.ok(html.includes(model.INTEREST_OWNERSHIP_CONSENT));
	assert.ok(html.includes(model.INTEREST_SHARING_CONSENT));
	const single = render({status: "ready", profiles: [profiles[0]]});
	assert.match(single, /<button(?=[^>]*disabled="")(?=[^>]*data-slot="select-trigger")[^>]*>/);
	assert.match(single, /name="profileType" value="giocatore"/);
});

test("announcement contact dialog offers only official contacts and the title and UUID for copying", () => {
	const html = dialogFixture()({status: "bacheca"}, {kind: "annuncio", id: targetId});
	for (const part of ["mailto:info@bachecadilettanti.it", "tel:", "Titolo locale", targetId, "Copia messaggio"]) assert.ok(html.includes(part), part);
	assert.doesNotMatch(html, /name="email"|<form/);
});

test("guest dialog explains login and returns to the current details; own targets have no button", () => {
	const render = dialogFixture();
	const html = render({status: "guest"});
	assert.match(html, /Accedi per manifestare il tuo interesse!/);
	assert.match(html, /href="\/accedi\?next=%2Fdettagli-profilo/);
	assert.doesNotMatch(html, /<form/);
	assert.equal(render({status: "unavailable"}), "");
});

test("private subprofile identities require ownership and resolve real names and subprofile photo fallbacks", async () => {
	for (const authorized of [false, true]) {
		const calls = [];
		let imageReads = 0;
		const client = {from(table) {
			const filters = [];
			calls.push({table, filters});
			return {select() {return this;}, is(...args) {filters.push(args); return this;}, eq(...args) {filters.push(args); return this;}, async maybeSingle() {
				const rows = {
					profilo: authorized ? {uuid: userId, link_foto_profilo: "/main.webp", profile_type_state: activeProfileStates(["giocatore", "squadra", "arbitro"])} : null,
					profilo_giocatore: {id: 1, nome: "Goncalo", cognome: "Ramos"},
					profilo_squadra: {id: 2, nome_societa: "Squadra Test"},
					profilo_arbitro: {id: 3, nome: "Ada", cognome: "Rossi"},
				};
				return {data: rows[table] ?? null, error: null};
			}};
		}};
		const load = loader({"@/features/profilo/server/profile-images": {loadProfileImageUrlMap: async () => {
			imageReads++;
			return new Map([[`${userId}:giocatore`, "/player.webp"], [`${userId}:squadra`, ""]]);
		}}});
		const {loadOwnedSubprofileIdentities} = load("apps/web/src/features/profilo/server/owned-subprofile-identities.ts");
		const result = await loadOwnedSubprofileIdentities(client, "authenticated-owner", userId);
		assert.ok(calls[0].filters.some(([key, value]) => key === "uuid_utente" && value === "authenticated-owner"));
		if (!authorized) {
			assert.deepEqual(result, []);
			assert.equal(calls.length, 1);
			assert.equal(imageReads, 0);
		} else {
			assert.deepEqual(result, [
				{type: "giocatore", title: "Goncalo Ramos", imageUrl: "/player.webp"},
				{type: "squadra", title: "Squadra Test", imageUrl: null},
				{type: "arbitro", title: "Ada Rossi", imageUrl: "/main.webp"},
			]);
			assert.ok(calls.slice(1).every(call => call.filters.some(([key, value]) => key === "uuid_profilo" && value === userId)
				&& call.filters.some(([key, value]) => key === "nascosto" && value === false)));
		}
	}
});

test("subprofile selectors show two text lines and a right-hand avatar in both trigger and options", () => {
	const wrap = (slot) => function SelectPart({children, ...props}) {
		return React.createElement("div", {"data-test": slot, "aria-disabled": props.disabled, "data-value": props.value}, children);
	};
	const select = Object.fromEntries(["Select", "SelectContent", "SelectGroup", "SelectItem", "SelectTrigger", "SelectValue"].map(name => [name, wrap(name)]));
	const load = loader({"@/components/ui/select": select});
	const Selector = load("apps/web/src/features/profilo/SubprofileSelect.tsx").default;
	const profiles = [{type: "giocatore", title: "Goncalo Ramos", imageUrl: null}, {type: "squadra", title: "Squadra Test", imageUrl: null}];
	const html = renderToStaticMarkup(React.createElement(Selector, {profiles, value: "giocatore", onValueChange() {}, disabled: true, label: "Scegli profilo"}));
	assert.equal((html.match(/font-bold">Goncalo Ramos/g) ?? []).length, 2);
	assert.equal((html.match(/data-profile-icon="giocatore"/g) ?? []).length, 2);
	assert.match(html, /Goncalo Ramos<\/span><span[^>]*>Giocatore<\/span><\/span><span[^>]*data-slot="avatar"/);
	assert.match(html, /aria-disabled="true"/);
	assert.match(html, /data-test="SelectGroup"/);
});

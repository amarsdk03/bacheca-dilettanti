import { PGlite } from "./helpers/pglite.mjs";
import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {fileURLToPath} from "node:url";
import {test} from "node:test";
import {adminServerLoader} from "./helpers/admin-server-loader.mjs";

const {readInterestHistory, readInterestQueue} = adminServerLoader()(
	fileURLToPath(import.meta.resolve("@bacheca/backend/interest-reads")),
);

const migration = readFileSync(new URL("../supabase/migrations/20261005121608_manifestazioni_interesse.sql", import.meta.url), "utf8");
const migrationSql = name => readFileSync(new URL("../supabase/migrations/" + name + ".sql", import.meta.url), "utf8");
function sqlSection(sql, start, end) {
	const first = sql.indexOf(start);
	const last = sql.indexOf(end, first);
	assert.ok(first >= 0 && last > first, start);
	return sql.slice(first, last);
}
const id = (group, n) => `${group}0000000-0000-4000-8000-${String(n).padStart(12, "0")}`;
const tables = ["profilo_giocatore", "profilo_squadra", "profilo_staff_sportivo", "profilo_arbitro", "profilo_torneo_evento", "profilo_campi_impianti", "profilo_servizi_consulenze", "profilo_creator"];

test("interests migration enforces contacts, ownership, privacy, per-user quotas and Italian calendar days", async (t) => {
	const db = await PGlite.create();
	t.after(() => db.close());
	await db.exec(`
		create role anon; create role authenticated; create role service_role bypassrls;
		create schema private;
		create table public.utente (utente_uuid uuid primary key, registrato_il timestamptz);
		create table public.profilo (uuid uuid primary key, uuid_utente uuid references public.utente, nascosto boolean default false);
		create table public.annuncio (uuid uuid primary key, autore_annuncio uuid references public.profilo, stato_annuncio text default 'pubblicato', nascosto boolean default false, privato boolean default false);
		create table private.test_clock (instant timestamptz);
		insert into private.test_clock values ('2026-10-05T10:00:00Z');
		create function private.test_now() returns timestamptz language sql security invoker as $$select instant from private.test_clock$$;
		grant usage on schema public, private to service_role;
		grant select on private.test_clock to service_role;
		grant execute on function private.test_now() to service_role;
	`);
	for (const table of tables) await db.exec(`create table public.${table} (id bigint generated always as identity primary key, uuid_profilo uuid references public.profilo, nascosto boolean default false)`);
	for (let n = 1; n <= 3; n++) {
		await db.query("insert into public.utente values ($1, now())", [id(1, n)]);
		await db.query("insert into public.profilo values ($1, $2, false)", [id(2, n), id(1, n)]);
		for (const table of tables) await db.query(`insert into public.${table} (uuid_profilo) values ($1)`, [id(2, n)]);
	}
	for (let n = 1; n <= 30; n++) await db.query("insert into public.annuncio (uuid, autore_annuncio) values ($1, $2)", [id(3, n), id(2, 2)]);
	await db.exec("grant select, update on all tables in schema public to service_role");
	// Inject a clock only in the isolated database; deploy the unchanged RPC.
	await db.exec(migration.replace("pg_catalog.clock_timestamp()", "private.test_now()"));
	async function as(role) {await db.exec(`reset role; set role ${role}`);}
	async function clock(value) {await db.exec("reset role"); await db.query("update private.test_clock set instant = $1", [value]); await as("service_role");}
	async function clear() {await db.exec("reset role; truncate private.manifestazioni_interesse restart identity"); await as("service_role");}
	async function send(options = {}) {
		const values = {sender: id(1, 1), type: "giocatore", kind: "annuncio", target: id(3, 1), targetType: null,
			email: " user@example.com ", phone: null, ownership: true, sharing: true, version: "2026-10-05-v1", ...options};
		return (await db.query("select public.submit_manifestazione_interesse_v1($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) as result", Object.values(values))).rows[0].result;
	}
	await as("service_role");

	await t.test("both consents and at least one valid contact are enforced in PostgreSQL", async () => {
		for (const options of [{ownership: false}, {sharing: false}, {ownership: null}, {email: null}, {email: "bad"}, {phone: "123"}, {phone: "CALLME"}, {version: "forged"}]) {
			await assert.rejects(() => send(options), {code: "22023"});
		}
		assert.equal((await send({email: null, phone: "+39 (333) 123-4567"})).status, "success");
		const row = (await db.query("select * from private.manifestazioni_interesse")).rows[0];
		assert.equal(row.uuid_utente_destinatario, id(1, 2));
		assert.equal(row.conferma_titolarita, true);
		assert.equal(row.consenso_condivisione, true);
		assert.equal(row.email, null);
		await clear();
		assert.equal((await send()).status, "success");
		assert.equal((await db.query("select email from private.manifestazioni_interesse")).rows[0].email, "user@example.com");
	});

	await t.test("an owned active sender subprofile and registered non-self recipient are required", async () => {
		await clear();
		assert.equal((await send({target: id(2, 1), kind: "profilo", targetType: "giocatore"})).status, "own_target");
		assert.equal((await send({target: id(3, 100)})).status, "invalid_target");
		assert.equal((await send({type: "invented"})).status, "invalid_sender");
		await db.exec("reset role");
		await db.query("update public.profilo_giocatore set nascosto = true where uuid_profilo = $1", [id(2, 1)]);
		await as("service_role");
		assert.equal((await send()).status, "invalid_sender");
		assert.equal((await send({type: "squadra"})).status, "success");
		await db.exec("reset role");
		await db.query("update public.profilo_giocatore set nascosto = false where uuid_profilo = $1", [id(2, 1)]);
		await db.query("update public.utente set registrato_il = null where utente_uuid = $1", [id(1, 2)]);
		await as("service_role");
		assert.equal((await send({target: id(3, 2)})).status, "invalid_target");
		await db.exec("reset role");
		await db.query("update public.utente set registrato_il = now() where utente_uuid = $1", [id(1, 2)]);
		await db.query("update public.annuncio set privato = true where uuid = $1", [id(3, 2)]);
		await as("service_role");
		assert.equal((await send({target: id(3, 2)})).status, "invalid_target");
	});

	await t.test("ten daily sends span sender subprofiles and targets, with the eleventh rejected", async () => {
		await clear();
		for (let n = 3; n <= 12; n++) assert.equal((await send({target: id(3, n), type: n % 2 ? "giocatore" : "squadra"})).status, "success");
		const result = await send({target: id(3, 13), type: "squadra"});
		assert.equal(result.status, "daily_limit");
		assert.equal(new Date(result.retryAt).toISOString(), "2026-10-05T22:00:00.000Z");
		assert.equal((await send({sender: id(1, 3), target: id(3, 13)})).status, "success");
	});

	await t.test("the 60-day cooldown is per target and sender account, independent of chosen sender type", async () => {
		await clear();
		await clock("2026-10-05T10:00:00Z");
		assert.equal((await send()).status, "success");
		assert.equal((await send({type: "squadra"})).status, "target_limit");
		assert.equal((await send({kind: "profilo", target: id(2, 2), targetType: "squadra"})).status, "success");
		assert.equal((await send({kind: "profilo", target: id(2, 2), targetType: "giocatore"})).status, "success");
		assert.equal((await send({kind: "profilo", target: id(2, 2), targetType: "squadra", type: "squadra"})).status, "target_limit");
		await clock("2026-12-04T09:59:59Z");
		assert.equal((await send()).status, "target_limit");
		await clock("2026-12-04T10:00:00Z");
		assert.equal((await send()).status, "success");
	});

	await t.test("Italian midnight resets the daily quota across both daylight-saving changes", async () => {
		for (const [before, after] of [["2026-03-29T21:59:59Z", "2026-03-29T22:00:00Z"], ["2026-10-25T22:59:59Z", "2026-10-25T23:00:00Z"]]) {
			await clear(); await clock(before);
			for (let n = 3; n <= 12; n++) assert.equal((await send({target: id(3, n)})).status, "success");
			const blocked = await send({target: id(3, 13)});
			assert.equal(blocked.status, "daily_limit");
			assert.equal(new Date(blocked.retryAt).toISOString(), new Date(after).toISOString());
			await clock(after);
			assert.equal((await send({target: id(3, 13)})).status, "success");
		}
	});

	await t.test("serialized parallel requests stop at ten and the sender advisory lock lasts until commit", async () => {
		await clear();
		const results = await Promise.all(Array.from({length: 15}, (_, n) => send({target: id(3, n + 3)})));
		assert.equal(results.filter((result) => result.status === "success").length, 10);
		assert.equal(results.filter((result) => result.status === "daily_limit").length, 5);
		await db.exec("begin");
		await send({target: id(3, 20)});
		const locks = (await db.query("select count(*)::int as n from pg_catalog.pg_locks where locktype = 'advisory' and granted")).rows[0].n;
		assert.ok(locks >= 1);
		await db.exec("rollback");
	});

	await t.test("anonymous and authenticated clients cannot read contacts or invoke either function", async () => {
		for (const role of ["anon", "authenticated"]) {
			await as(role);
			await assert.rejects(() => db.query("select * from private.manifestazioni_interesse"), {code: "42501"});
			await assert.rejects(() => send(), {code: "42501"});
			await assert.rejects(() => db.query("select private.interest_subprofile_id($1, 'giocatore')", [id(2, 1)]), {code: "42501"});
		}
	});

	await t.test("B4 keeps historical rows, validates messages, pages private history and delivers exactly once", async (t) => {
		await clear();
		await clock("2026-11-29T10:00:00.123456Z");
		await send();
		await db.exec("reset role");
		await db.exec([
			"create schema auth",
			"create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('test.auth_uid', true), '')::uuid $$",
			"grant usage on schema auth, private to authenticated",
			"alter table public.utente add column auth_user_uuid uuid",
			"update public.utente set auth_user_uuid=utente_uuid",
			"alter table public.profilo add column tipologia_principale text default 'giocatore'",
			"create table public.profile_type_state (profile_id uuid, profile_type text, admin_hidden boolean)",
			"alter table public.annuncio add column titolo_annuncio text default 'Titolo fixture', add column tipologia_annuncio text default 'annuncio_giocatore', add column profile_admin_hidden boolean default false, add column eliminato_il timestamptz",
		].join(";"));
		const notifications = migrationSql("20261005130030_centro_notifiche");
		await db.exec(sqlSection(notifications, "create table private.notifiche", "-- A separate marker"));
		await db.exec(sqlSection(notifications, "create function private.notification_profile_ref", "create function private.notify_follow_v1"));
		await db.exec(sqlSection(notifications, "create function private.notification_display_ref", "create function public.get_notifications_v1"));
		const instances = migrationSql("20261016194927_current_teams_tournaments_and_clean_profile_creation");
		const instanceStart = instances.indexOf("create function private.active_subprofile_instance_v1");
		const instanceEnd = instances.indexOf("$$;", instanceStart + 1);
		await db.exec(instances.slice(instanceStart, instanceEnd + 3));
		const holds = migrationSql("20261115112211_profile_type_verification_and_holds");
		await db.exec(sqlSection(holds, "create function private.profile_is_admin_hidden_v1", "-- Backfill"));
		await db.exec(migrationSql("20261129113950_interest_message_and_history"));

		const call = (target, message, profile = false) => db.query(
			"select public.submit_manifestazione_interesse_v2($1,'giocatore',$2,$3,$4,'b4@example.test',null,true,true,'2026-10-05-v1',$5) result",
			[id(1, 1), profile ? "profilo" : "annuncio", target, profile ? "giocatore" : null, message],
		).then(({rows}) => rows[0].result);
		const history = (direction, cursor) => db.query("select public.my_interest_history($1,$2,$3) result",
			[direction, cursor?.date ?? null, cursor?.id ?? null]).then(({rows}) => rows[0].result);
		const identify = async (user, role = "authenticated") => {
			await as(role);
			await db.query("select set_config('test.auth_uid', $1, false)", [user ? id(1, user) : ""]);
		};

		await as("service_role");
		await assert.rejects(() => call(id(3, 3), "🙂".repeat(301)), {code: "22023"});
		const message = "🙂".repeat(300);
		assert.equal((await call(id(3, 3), message)).status, "success");
		assert.equal((await call(id(3, 3), "Ritentato")).status, "target_limit");
		assert.equal((await call(id(2, 2), " \t\n ", true)).status, "success");
		assert.equal((await send({target:id(3, 4)})).status, "success");
		const events = await db.query("select count(*)::int n from private.notifiche where destinatario=$1 and tipo='interesse'", [id(1, 2)]);
		assert.equal(events.rows[0].n, 4);
		await assert.rejects(() => history("ricevute"), {code: "42501"});

		await identify(1);
		const sent = await history("inviate");
		assert.equal(sent.items.length, 4);
		assert.equal(sent.items[2].message, message);
		assert.equal(sent.items[2].email, "b4@example.test");
		assert.match(sent.items[2].target.href, /dettagli-annuncio/);
		assert.equal(sent.items[2].target.label, "Annuncio");
		assert.equal(sent.items[1].targetKind, "profilo");
		assert.deepEqual(sent.items.map(item => item.message), [null, null, message, null]);
		assert.deepEqual((await history("ricevute")).items, []);
		await assert.rejects(() => history("tutte"), {code: "22023"});
		await assert.rejects(() => history("inviate", {date: sent.items[0].createdAt}), {code: "22023"});
		await assert.rejects(() => call(id(3, 4), "test"), {code: "42501"});
		await assert.rejects(() => db.query("select * from private.manifestazioni_interesse"), {code: "42501"});
		await identify(2);
		assert.deepEqual(await history("ricevute"), sent);
		assert.deepEqual((await history("inviate")).items, []);
		await identify(3);
		assert.deepEqual((await history("ricevute")).items, []);
		assert.deepEqual((await history("inviate")).items, []);
		await identify(0);
		await assert.rejects(() => history("ricevute"), {code: "42501"});
		await identify(2, "anon");
		await assert.rejects(() => history("ricevute"), {code: "42501"});

		await db.exec("reset role");
		await db.query("update public.annuncio set profile_admin_hidden=true where uuid=$1", [id(3, 3)]);
		await db.query("insert into public.profile_type_state values ($1,'giocatore',true)", [id(2, 1)]);
		await identify(2);
		const hidden = (await history("ricevute")).items[2];
		assert.deepEqual(hidden.target, {label: "Annuncio non disponibile", href: null});
		assert.deepEqual(hidden.sender, {label: "Profilo non disponibile", href: null});
		assert.equal(hidden.message, message);

		await db.exec("reset role");
		await db.exec(["insert into private.manifestazioni_interesse",
			"(uuid_utente_mittente,uuid_profilo_mittente,sottoprofilo_mittente,id_sottoprofilo_mittente,uuid_utente_destinatario,",
			"uuid_annuncio,email,conferma_titolarita,consenso_condivisione,versione_consensi,creato_il)",
			"select uuid_utente_mittente,uuid_profilo_mittente,sottoprofilo_mittente,id_sottoprofilo_mittente,uuid_utente_destinatario,",
			"uuid_annuncio,email,true,true,versione_consensi,creato_il",
			"from private.manifestazioni_interesse cross join generate_series(1,31) where id=1"].join(" "));
		await identify(2);
		const first = await history("ricevute");
		const rest = await history("ricevute", first.nextCursor);
		const historyReader = {rpc: async (name, args) => {
			assert.equal(name, "my_interest_history");
			const data = await history(args.p_direction, {date: args.p_cursor_date, id: args.p_cursor_id});
			return {data, error: null};
		}};
		const firstPage = await readInterestHistory(historyReader, "ricevute", null);
		assert.deepEqual(firstPage, first);
		assert.deepEqual(await readInterestHistory(historyReader, "ricevute", firstPage.nextCursor), rest);
		assert.equal(first.items.length, 20);
		assert.match(first.nextCursor.date, /\.123456/);
		assert.equal(rest.items.length, 15);
		assert.equal(rest.nextCursor, null);
		assert.equal(new Set([...first.items, ...rest.items].map(item => item.id)).size, 35);

		await t.test("moderation hides undelivered requests and records exactly one approved delivery", async () => {
			await db.exec(`
				reset role;
				delete from public.profile_type_state;
				create function private.require_admin_context_v1()
				returns table(auth_user_uuid uuid) language plpgsql as $$
				begin
					if auth.uid() is distinct from '${id(1, 3)}'::uuid then
						raise exception 'ADMIN_ACCESS_DENIED' using errcode = '42501';
					end if;
					return query select auth.uid();
				end;
				$$;
			`);
			await db.exec(migrationSql("20261130233759_interest_moderation"));
			const list = (status, before = null) => db.query("select public.admin_list_interests_v1($1,$2) result", [status,before]).then(({rows}) => rows[0].result);
			const decide = (id, status, reason = null) => db.query("select public.admin_decide_interest_v1($1,$2,$3) result", [id,status,reason]).then(({rows}) => rows[0].result);
			const notificationCount = async () => (await db.query("select count(*)::int as n from private.notifiche")).rows[0].n;
			const legacy = await notificationCount();
			await clock("2026-11-30T10:00:00.123456Z");
			assert.deepEqual(await call(id(3, 6), "Da approvare"), {status: "success", moderationStatus: "pending"});
			assert.equal((await call(id(3, 6), "Ritentata")).status, "target_limit");
			assert.equal((await send({target: id(3, 7)})).status, "success");
			assert.equal(await notificationCount(), legacy);
			await assert.rejects(() => list("pending"), {code: "42501"});

			await identify(1);
			const [rejected, approved] = (await history("inviate")).items;
			assert.equal(approved.moderationStatus, "pending");
			assert.equal(approved.message, "Da approvare");
			const oldItem = (await history("inviate")).items.find(item => item.id === first.items[0].id);
			assert.ok(oldItem);
			assert.equal(oldItem.moderationStatus, null);
			await assert.rejects(() => list("pending"), {code: "42501"});
			await assert.rejects(() => decide(approved.id, "approved"), {code: "42501"});
			await identify(2);
			assert.equal((await history("ricevute")).items[0].id, first.items[0].id);
			await identify(3, "anon");
			await assert.rejects(() => list("pending"), {code: "42501"});

			await identify(3);
			const queue = (await list("pending")).items;
			assert.deepEqual(queue.map(item => item.id), [rejected.id, approved.id]);
			assert.equal(queue[1].message, "Da approvare");
			assert.equal(Object.hasOwn(queue[1], "email"), false);
			assert.equal((await list("pending", rejected.id)).items[0].id, approved.id);
			await assert.rejects(() => list("tutte"), {code: "22023"});
			await assert.rejects(() => decide(rejected.id, "rejected", " \t "), {code: "22023"});
			await assert.rejects(() => decide(rejected.id, "rejected", "x".repeat(501)), {code: "22023"});

			// A failure writing the notification must also roll back the approval.
			await db.exec("reset role");
			await db.exec(`alter table private.notifiche add constraint prevent_approval check (interesse_id <> ${approved.id})`);
			await identify(3);
			await assert.rejects(() => decide(approved.id, "approved"), {code: "23514"});
			assert.equal((await list("pending")).items.length, 2);
			await db.exec("reset role; alter table private.notifiche drop constraint prevent_approval");
			await identify(3);
			assert.equal(await decide(approved.id, "approved"), "ok");
			const finalized = (await list("approved")).items[0];
			assert.equal(finalized.id, approved.id);
			assert.equal(finalized.decidedBy, id(1, 3));
			assert.ok(finalized.decidedAt);
			assert.equal(await decide(approved.id, "approved"), "ok");
			assert.deepEqual((await list("approved")).items[0], finalized);
			assert.equal(await decide(approved.id, "rejected", "Tardiva"), "conflict");
			assert.equal(await decide(rejected.id, "rejected", " Non pertinente "), "ok");
			assert.equal(await decide(rejected.id, "rejected", "Non pertinente"), "ok");
			assert.equal(await decide(rejected.id, "rejected", "Altra motivazione"), "conflict");
			assert.equal((await list("pending")).items.length, 0);

			await db.exec("reset role");
			assert.equal(await notificationCount(), legacy + 1);
			const event = (await db.query("select destinatario, interesse_id::text, creato_il from private.notifiche order by id desc limit 1")).rows[0];
			assert.equal(event.destinatario, id(1, 2));
			assert.equal(event.interesse_id, approved.id);
			assert.equal(event.creato_il.toISOString(), new Date(finalized.decidedAt).toISOString());
			await identify(2);
			const received = (await history("ricevute")).items;
			assert.equal(received[0].id, approved.id);
			assert.equal(received[0].moderationReason, null);
			assert.ok(!received.some(item => item.id === rejected.id));
			await identify(1);
			const sent = (await history("inviate")).items;
			assert.equal(sent[0].moderationStatus, "rejected");
			assert.equal(sent[0].moderationReason, "Non pertinente");
			assert.equal(sent[1].moderationStatus, "approved");

			await identify(3);
			const queueReader = {rpc: async (name, args) => {
				assert.equal(name, "admin_list_interests_v1");
				return {data: await list(args.p_status, args.p_before), error: null};
			}};
			const firstQueuePage = await readInterestQueue(queueReader, "approved", null);
			assert.deepEqual(firstQueuePage, await list("approved"));
			const nextQueuePage = await readInterestQueue(queueReader, "approved", firstQueuePage.nextCursor);
			assert.deepEqual(nextQueuePage, await list("approved", firstQueuePage.nextCursor));
			assert.equal(firstQueuePage.items.length, 30);
			assert.equal(nextQueuePage.items.length, 6);
			assert.equal(nextQueuePage.nextCursor, null);
			const items = [...firstQueuePage.items, ...nextQueuePage.items];
			assert.equal(new Set(items.map(item => item.id)).size, 36);
			assert.ok(items.some(item => item.decidedAt === null && item.decidedBy === null && item.message === null));
			assert.ok(items.every(item => !Object.hasOwn(item, "email") && !Object.hasOwn(item, "phone")));

			// A delivery made before moderation is final, even without an admin decision.
			const historical = items.find(item => item.id === oldItem.id);
			assert.ok(historical);
			assert.equal(historical.decidedAt, null);
			assert.equal(historical.decidedBy, null);
			assert.equal(await decide(historical.id, "approved"), "ok");
			assert.equal(await decide(historical.id, "rejected", "Tardiva"), "conflict");
			await db.exec("reset role");
			assert.equal(await notificationCount(), legacy + 1);
			const historicalRow = await db.query("select decisa_il, decisa_da, stato_moderazione from private.manifestazioni_interesse where id=$1", [historical.id]);
			assert.deepEqual(historicalRow.rows, [{decisa_il: null, decisa_da: null, stato_moderazione: "approved"}]);
		});

		await t.test("the moderated v2 writer keeps the Italian day, cooldown, message and role boundaries", async () => {
			await clock("2027-03-28T21:59:59Z");
			const pending = {status: "success", moderationStatus: "pending"};
			await assert.rejects(() => call(id(3, 10), "🙂".repeat(301)), {code: "22023"});
			for (let n = 10; n < 20; n++) assert.deepEqual(await call(id(3, n), "🙂".repeat(300)), pending);
			const daily = await call(id(3, 20), null);
			assert.equal(daily.status, "daily_limit");
			assert.equal(new Date(daily.retryAt).toISOString(), "2027-03-28T22:00:00.000Z");
			await clock("2027-03-28T22:00:00Z");
			assert.deepEqual(await call(id(3, 20), null), pending);
			await clock("2027-05-27T21:59:58Z");
			const sameTarget = await call(id(3, 10), null);
			assert.equal(sameTarget.status, "target_limit");
			assert.equal(new Date(sameTarget.retryAt).toISOString(), "2027-05-27T21:59:59.000Z");
			await clock("2027-05-27T21:59:59Z");
			assert.deepEqual(await call(id(3, 10), null), pending);
			await assert.rejects(() => db.query("select public.admin_decide_interest_v1(1,'approved',null)"), {code: "42501"});
			for (const role of ["anon", "authenticated"]) {
				await as(role);
				await assert.rejects(() => call(id(3, 21), null), {code: "42501"});
			}
		});
	});
});

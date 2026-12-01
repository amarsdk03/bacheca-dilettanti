import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {test} from "node:test";
import {PGlite} from "./helpers/pglite.mjs";

const readMigration = name => readFileSync(new URL(`../supabase/migrations/${name}.sql`, import.meta.url), "utf8");
const migrationSection = (name, start, end) => {
	const sql = readMigration(name);
	const first = sql.indexOf(start);
	const last = sql.indexOf(end, first);
	assert.ok(first >= 0 && last > first, `Missing SQL section in ${name}`);
	return sql.slice(first, last);
};
const profileTables = {
	giocatore: "profilo_giocatore",
	squadra: "profilo_squadra",
	"staff-sportivo": "profilo_staff_sportivo",
	arbitro: "profilo_arbitro",
	"torneo-evento": "profilo_torneo_evento",
};
const profileEntry = type => ({type, draft: {}, locations: []});
const payload = (type, selected = Object.keys(profileTables)) => ({
	version: 2,
	selectedProfileTypes: selected,
	primaryProfileType: type,
	profiles: [profileEntry(type)],
	consents: {
		legalAccepted: true,
		newsletterSubscribed: false,
		termsVersion: "2026-09-23",
		privacyVersion: "2026-09-23",
		cookiePolicyVersion: "2026-09-23",
	},
});

async function installRegistrationFixture(db) {
	await db.exec(`
		create role anon;
		create role authenticated;
		create role service_role bypassrls;
		create schema auth;
		create function auth.uid() returns uuid language sql stable as $$
			select nullif(current_setting('test.auth_uid', true), '')::uuid;
		$$;
		create table auth.users (
			id uuid primary key default gen_random_uuid(),
			email text not null unique, raw_user_meta_data jsonb,
			email_confirmed_at timestamptz, is_anonymous boolean default false
		);
		create table public.utente (
			utente_uuid uuid primary key default gen_random_uuid(),
			auth_user_uuid uuid not null unique references auth.users(id),
			indirizzo_email text, registrato_il timestamptz,
			ultima_modifica_il timestamptz not null default now()
		);
		grant select on public.utente to service_role;
		create table public.profilo (
			uuid uuid primary key default gen_random_uuid(),
			uuid_utente uuid not null unique references public.utente(utente_uuid),
			nascosto boolean not null default false
		);
		${Object.values(profileTables).map(table => `create table public.${table} (
			uuid_profilo uuid primary key references public.profilo(uuid) on delete cascade,
			nascosto boolean not null default false
		);`).join("\n")}
	`);
	await db.exec(migrationSection("20260823154343_registration_profile_provisioning",
		"create schema if not exists private;", "-- Reconcile the existing Auth data"));
	// Keep the fixture writer limited to the account and subprofile rows consumed by B2.
	await db.exec(`
		create function private.provision_auth_user(p_user_id uuid, p_email text, p_payload jsonb default null)
		returns void language plpgsql security definer set search_path = '' as $$
		declare v_user uuid; v_profile uuid; v_entry jsonb; v_table text;
		begin
			insert into public.utente (auth_user_uuid, indirizzo_email, registrato_il)
			values (p_user_id, p_email, now()) returning utente_uuid into v_user;
			insert into public.profilo (uuid_utente) values (v_user) returning uuid into v_profile;
			for v_entry in select value from jsonb_array_elements(p_payload -> 'profiles') loop
				v_table := 'profilo_' || replace(v_entry ->> 'type', '-', '_');
				execute format('insert into public.%I (uuid_profilo) values ($1)', v_table) using v_profile;
			end loop;
		end;
		$$;
		create function private.save_current_team_fields_v1(uuid, text, jsonb)
		returns void language plpgsql as $$ begin null; end; $$;
	`);
	await db.exec(migrationSection("20260824195359_reconcile_auth_identity_registration",
		"create or replace function private.handle_auth_user_created()", "-- Rebuild ownership policies"));
	await db.exec(readMigration("20260923105600_registration_legal_and_newsletter_consents"));
	await db.exec(readMigration("20260924173632_invitation_codes"));
	const teamsSql = readMigration("20261016194927_current_teams_tournaments_and_clean_profile_creation");
	const provisioner = (await db.query(
		"select pg_get_functiondef('private.provision_auth_user(uuid,text,jsonb)'::regprocedure) as definition",
	)).rows[0].definition;
	const currentTeamsCall = teamsSql.match(/perform private\.finalize_registration_current_teams_v1\(p_user_id,p_payload\);/)?.[0];
	assert.ok(currentTeamsCall);
	await db.exec(migrationSection("20261016194927_current_teams_tournaments_and_clean_profile_creation",
		"create function private.finalize_registration_current_teams_v1", "do $writers$"));
	const consentsCall = "perform private.provision_auth_user_with_consents_v1(p_user_id, p_email, p_payload);";
	assert.ok(provisioner.includes(consentsCall));
	await db.exec(provisioner.replace(consentsCall, `${consentsCall}\n  ${currentTeamsCall}`));
}

test("registration profile reminders preserve existing intents and stay private through the subprofile lifecycle", async t => {
	const db = await PGlite.create();
	t.after(() => db.close());
	await installRegistrationFixture(db);

	const row = async (sql, values) => (await db.query(sql, values)).rows[0];
	async function asRole(role, action) {
		await db.exec(`set role ${role}`);
		try {
			return await action();
		} finally {
			await db.exec("reset role");
		}
	}
	const prepare = (email, data, version = 2) => asRole("service_role", async () => {
		const rpc = version === 1 ? "prepare_registration" : "prepare_registration_v2";
		return (await row(`select public.${rpc}($1, $2::jsonb) as token`, [email, JSON.stringify(data)])).token;
	});
	const insertAuthUser = async (email, token) => (await row(
		"insert into auth.users (email, raw_user_meta_data) values ($1, $2) returning id",
		[email, token ? JSON.stringify({registration_intent: token}) : null],
	)).id;
	const account = id => row(`
		select p.uuid as profile_id, u.utente_uuid, u.codice_invito, u.consenso_newsletter
		from public.profilo p join public.utente u on p.uuid_utente = u.utente_uuid
		where u.auth_user_uuid = $1
	`, [id]);
	const identify = id => db.query("select set_config('test.auth_uid', $1, false)", [id]);
	const list = async id => (await db.query(
		"select profile_type from public.list_registration_profile_reminders_v1($1) order by profile_type", [id],
	)).rows.map(({profile_type}) => profile_type);
	const listAsOwner = id => asRole("authenticated", () => list(id));

	const legacyData = {...payload("giocatore", ["giocatore", "squadra"]), version: 1,
		profiles: ["giocatore", "squadra"].map(profileEntry)};
	const legacyToken = await prepare("legacy@example.test", legacyData, 1);
	await db.exec(readMigration("20261128004749_registration_profile_reminders"));
	const legacyId = await insertAuthUser("legacy@example.test", legacyToken);
	const legacy = await account(legacyId);
	assert.ok(await row("select 1 from public.profilo_squadra where uuid_profilo = $1", [legacy.profile_id]));
	await identify(legacyId);
	assert.deepEqual(await listAsOwner(legacy.profile_id), []);

	const selection = payload("giocatore");
	selection.inviteCode = legacy.codice_invito;
	selection.consents.newsletterSubscribed = true;
	const email = "new@example.test";
	const token = await prepare(email, selection);
	const intent = (await row("select payload from private.registration_intent where token = $1", [token])).payload;
	assert.deepEqual(intent.selectedProfileTypes, ["giocatore"]);
	assert.deepEqual(intent.deferredProfileTypes, ["squadra", "staff-sportivo", "arbitro", "torneo-evento"]);
	await assert.rejects(() => insertAuthUser("different@example.test", token), /INVALID_REGISTRATION_INTENT/);
	const ownerId = await insertAuthUser(email, token);
	const owner = await account(ownerId);
	assert.equal(owner.consenso_newsletter, true);
	assert.equal(await row("select 1 from private.registration_intent where token = $1", [token]), undefined);
	assert.equal(await row("select 1 from public.profilo_squadra where uuid_profilo = $1", [owner.profile_id]), undefined);
	const invite = await row("select uuid_invitante, confermato_il from public.invito where uuid_invitato = $1", [owner.utente_uuid]);
	assert.equal(invite.uuid_invitante, legacy.utente_uuid);
	assert.equal(invite.confermato_il, null);
	await db.query("update auth.users set email_confirmed_at = now() where id = $1", [ownerId]);
	assert.ok((await row("select confermato_il from public.invito where uuid_invitato = $1", [owner.utente_uuid])).confermato_il instanceof Date);

	assert.deepEqual(await listAsOwner(owner.profile_id), []);
	await identify(ownerId);
	assert.deepEqual(await listAsOwner(owner.profile_id), ["arbitro", "squadra", "staff-sportivo", "torneo-evento"]);
	await assert.rejects(() => asRole("anon", () => list(owner.profile_id)), /permission denied/);
	await assert.rejects(() => asRole("authenticated", () => db.query("select * from private.registration_profile_reminder")), /permission denied/);
	await assert.rejects(() => asRole("authenticated", () => db.query("select public.prepare_registration_v2($1, $2)", [email, JSON.stringify(selection)])), /permission denied/);
	for (const selected of [[], ["giocatore", "giocatore"], ["giocatore", "creators"], ["giocatore", null], ["squadra"]]) {
		await assert.rejects(() => prepare("invalid@example.test", payload("giocatore", selected)), /INVALID_REGISTRATION_PAYLOAD/);
	}
	await assert.rejects(() => prepare("invalid@example.test", {...selection, profiles: [profileEntry("squadra")]}), /INVALID_REGISTRATION_PAYLOAD/);

	await db.query("insert into public.profilo_squadra (uuid_profilo, nascosto) values ($1, true)", [owner.profile_id]);
	assert.ok((await listAsOwner(owner.profile_id)).includes("squadra"));
	await db.query("update public.profilo_squadra set nascosto = false where uuid_profilo = $1", [owner.profile_id]);
	await db.query("delete from public.profilo_squadra where uuid_profilo = $1", [owner.profile_id]);
	await db.query("insert into public.profilo_arbitro (uuid_profilo) values ($1)", [owner.profile_id]);
	assert.deepEqual(await listAsOwner(owner.profile_id), ["staff-sportivo", "torneo-evento"]);
	await db.query("delete from public.profilo where uuid = $1", [owner.profile_id]);
	assert.equal(await row("select 1 from private.registration_profile_reminder where profile_id = $1", [owner.profile_id]), undefined);

	const otpEmail = "otp@example.test";
	const otpUser = await insertAuthUser(otpEmail);
	const otpToken = await prepare(otpEmail, payload("squadra", ["squadra", "arbitro"]));
	const completeOtp = () => asRole("authenticated", () => db.query("select public.complete_registration_v1($1)", [otpToken]));
	await identify(otpUser);
	await assert.rejects(completeOtp, /EMAIL_NOT_VERIFIED/);
	await db.query("update auth.users set email_confirmed_at = now() where id = $1", [otpUser]);
	await completeOtp();
	assert.deepEqual(await listAsOwner((await account(otpUser)).profile_id), ["arbitro"]);
	await assert.rejects(completeOtp, /ACCOUNT_ALREADY_REGISTERED/);
});

import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {test} from "node:test";
import {PGlite} from "./helpers/pglite.mjs";

const migration = readFileSync(new URL("../supabase/migrations/20261129130216_team_sponsors.sql", import.meta.url), "utf8");
const uuid = n => "11111111-1111-4111-8111-" + String(n).padStart(12, "0");
const owner = uuid(1), outsider = uuid(2), base = uuid(3), foreignBase = uuid(4);

test("team sponsors transact with the profile, enforce ownership and retire detached images", async t => {
	const db = await PGlite.create();
	t.after(() => db.close());
	await db.exec(`
		create role anon; create role authenticated; create role service_role bypassrls;
		create schema private; create schema storage;
		create table storage.buckets(id text primary key, name text, public boolean, file_size_limit bigint, allowed_mime_types text[]);
		create table public.utente(utente_uuid uuid primary key, auth_user_uuid uuid, registrato_il timestamp);
		create table public.profilo(uuid uuid primary key, uuid_utente uuid references public.utente, nascosto boolean default false);
		create table public.profilo_squadra(id bigint generated always as identity primary key, uuid_profilo uuid unique references public.profilo, nascosto boolean default false, name text, social jsonb);
		create table public.profile_type_state(profile_id uuid, profile_type text, admin_hidden boolean);
		create function private.registered_internal_user_id(uuid) returns uuid language sql as $$
			select utente_uuid from public.utente where auth_user_uuid=$1 and registrato_il is not null
		$$;
		create function private.profile_is_admin_hidden_v1(uuid,text) returns boolean language sql as $$
			select coalesce((select admin_hidden from public.profile_type_state where profile_id=$1 and profile_type=$2),false)
		$$;
		create function public.save_owned_subprofile_with_social_links_v1(uuid,text,jsonb,jsonb,jsonb) returns jsonb language sql as $$
			insert into public.profilo_squadra(uuid_profilo,name,social)
			select uuid,$3->>'name',$5 from public.profilo where uuid_utente=private.registered_internal_user_id($1)
			on conflict(uuid_profilo) do update set name=excluded.name,social=excluded.social
			returning jsonb_build_object('status','success')
		$$;
	`);
	await db.query("insert into public.utente values ($1,$1,now()),($2,$2,now())", [owner, outsider]);
	await db.query("insert into public.profilo(uuid,uuid_utente) values ($1,$2),($3,$4)", [base, owner, foreignBase, outsider]);
	await db.exec(migration);
	const role = name => db.exec("reset role; set role " + name);
	const read = (profile = base, viewer = null) => db.query("select public.get_team_sponsors_v1($1,$2) result", [profile, viewer]).then(r => r.rows[0].result);
	const reserve = auth => db.query("select public.reserve_team_sponsor_image_v1($1,'image/png') result", [auth]).then(r => r.rows[0].result);
	const save = (sponsors, {auth = owner, operation = uuid(11), team = null, revision = null, name = "Società", verified = sponsors.map(s => s.imageId)} = {}) => db.query(
		"select public.save_team_with_sponsors_v1($1,$2,'[]'::jsonb,'{}'::jsonb,$3,$4,$5,$6,$7) result",
		[auth, JSON.stringify({name}), team, revision, operation, JSON.stringify(sponsors), verified],
	).then(r => r.rows[0].result);
	const clean = removed => db.query("select * from public.cleanup_team_sponsor_images_v1($1)", [removed]).then(r => r.rows.map(row => row.image_id));
	const sponsor = (id, imageId, link = null) => ({id: uuid(id), imageId, name: "Sponsor " + id, link});

	await role("service_role");
	assert.equal(await read(), null);
	const a = sponsor(20, await reserve(owner), "https://example.test/");
	const b = sponsor(21, await reserve(owner));
	const c = sponsor(22, await reserve(owner));
	const foreign = sponsor(23, await reserve(outsider));
	const initial = [a,b,c];
	assert.deepEqual(await save(initial), {status: "success"});
	const snapshot = await read();
	assert.deepEqual(snapshot.items, initial.map(item => ({...item, mime:"image/png"})));
	assert.equal((await save(initial, {verified: []})).status, "success");
	await assert.rejects(() => save(initial, {name: "Changed"}), /TEAM_SPONSOR_CONFLICT/);
	const edit = {team: snapshot.teamId, revision: snapshot.revision, operation: uuid(12)};
	await assert.rejects(() => save([...initial, foreign], edit), /INVALID_TEAM_SPONSORS/);
	await assert.rejects(() => save([a,foreign], {...edit, name: "Never committed"}), /INVALID_TEAM_SPONSOR_IMAGE/);
	await assert.rejects(() => save([{...a, link:"javascript:confirm(1)"}], edit), /team_sponsors_link_check/);
	assert.deepEqual(await read(), snapshot);
	await db.exec("reset role");
	assert.equal((await db.query("select name from public.profilo_squadra")).rows[0].name, "Società");
	await role("service_role");

	const replacement = {...b, imageId: await reserve(owner)};
	assert.equal((await save([c,replacement,a], {...edit, verified:[replacement.imageId]})).status, "success");
	const reordered = await read();
	assert.deepEqual(reordered.items.map(item => item.imageId), [c.imageId,replacement.imageId,a.imageId]);
	await assert.rejects(() => save([a], {...edit, operation: uuid(13)}), /TEAM_SPONSOR_CONFLICT/);
	await assert.rejects(() => save([a], {...edit, operation: uuid(14), auth: outsider}), /TEAM_SPONSOR_CONFLICT/);
	await db.exec("reset role");
	await db.query("insert into public.profile_type_state values ($1,'squadra',true)", [base]);
	await role("service_role");
	assert.equal(await read(), null);
	assert.equal(await read(base, outsider), null);
	assert.equal((await read(base, owner)).items.length, 3);
	await assert.rejects(() => save([], {team:reordered.teamId,revision:reordered.revision,operation:uuid(15)}), /TEAM_SPONSOR_NOT_AVAILABLE/);
	assert.deepEqual(await clean(null), []);

	await db.exec("reset role");
	await db.exec("update private.team_sponsor_images set expires_at=now()-interval '1 hour'");
	await role("service_role");
	assert.deepEqual(new Set(await clean(null)), new Set([b.imageId,foreign.imageId]));
	assert.deepEqual(new Set(await clean(null)), new Set([b.imageId,foreign.imageId]));
	await clean([b.imageId,foreign.imageId,a.imageId]);
	assert.deepEqual(await clean(null), []);
	assert.equal((await read(base, owner)).items.length, 3);

	await db.exec("reset role");
	await db.exec("delete from public.profilo_squadra; delete from public.profile_type_state");
	await role("service_role");
	assert.equal(await read(), null);
	assert.deepEqual(new Set(await clean(null)), new Set([a.imageId,c.imageId,replacement.imageId]));
	assert.equal((await save([], {operation:uuid(16)})).status, "success");
	const recreated = await read();
	assert.notEqual(recreated.teamId, snapshot.teamId);
	assert.deepEqual(recreated.items, []);
	await assert.rejects(() => save([a], {team:recreated.teamId,revision:recreated.revision,operation:uuid(17)}), /INVALID_TEAM_SPONSOR_IMAGE/);
	for (const browser of ["anon","authenticated"]) {
		await role(browser);
		await assert.rejects(() => read(base, owner), {code:"42501"});
		await assert.rejects(() => reserve(owner), {code:"42501"});
		await assert.rejects(() => save([]), {code:"42501"});
	}
});

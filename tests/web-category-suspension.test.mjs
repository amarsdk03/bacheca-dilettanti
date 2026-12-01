import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {test} from "node:test";
import {PGlite} from "./helpers/pglite.mjs";

const migration = readFileSync(new URL("../supabase/migrations/20261127200822_suspend_web_categories.sql", import.meta.url), "utf8");
const profile = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa";
const owner = "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb";
const mainPath = `${profile}/principale/${owner}.webp`;

test("B1 preserves ownership, scopes image inheritance and guards both publication RPCs", async () => {
  const db = await PGlite.create();
  try {
    await db.exec(`
      create role anon; create role authenticated; create role service_role;
      create schema private; create schema storage;
      create table storage.objects(bucket_id text);
      create table annuncio(uuid uuid, gruppo_pubblicazione uuid, creato_il timestamptz, regione_pubblicazione text,
        stato_annuncio text, tipologia_annuncio text, nascosto boolean, privato boolean, eliminato_il timestamptz, profile_admin_hidden boolean);
      create table profilo(uuid uuid, uuid_utente uuid, nascosto boolean, link_foto_profilo text);
      create table media_profilo(uuid_profilo uuid, formato_media text, sottoprofilo text, link_media text, storage_path text);
      create table profilo_creator(uuid_profilo uuid, nascosto boolean);
      create table profilo_squadra(uuid_profilo uuid, nascosto boolean);
      create function private.profile_is_admin_hidden_v1(uuid,text) returns boolean language sql as $$select false$$;
      create function private.require_admin_context_v1() returns table (id uuid) language plpgsql as $$begin raise exception 'ADMIN_ACCESS_DENIED'; end$$;
    `);
    for (const version of [2,3]) await db.exec(`create function public.publish_announcement_v${version}(
      p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text)
      returns jsonb language plpgsql as $$
begin
  return p_payload;
end $$;`);
    for (const signature of [
      "public.get_owned_priority_checkout_v1(p_announcement_id uuid)",
      "public.submit_manifestazione_interesse_v1(p_sender_user_uuid uuid,p_sender_profile_type text,p_target_kind text,p_target_uuid uuid,p_target_profile_type text,p_email text,p_phone text,p_ownership_consent boolean,p_sharing_consent boolean,p_consent_version text)",
      "private.notification_display_ref(p_ref jsonb,p_owner_target boolean)"
    ]) await db.exec(`create function ${signature} returns jsonb language plpgsql as $$
begin
  return '{"status":"ready"}'::jsonb;
end $$;`);
    await db.exec(migration);
    const scalar = async (sql, params) => Object.values((await db.query(sql,params)).rows[0])[0];
    for (const version of [2,3]) {
      const sql = `select public.publish_announcement_v${version}(null,$1,null,null,null)`;
      for (const payload of [{profile_type:"creators"},{announcement_type:"annuncio_servizi_consulenze"},{announcement_type:"annuncio_campo_impianto"}]) {
        await assert.rejects(db.query(sql,[JSON.stringify(payload)]), /PROFILE_TYPE_UNAVAILABLE/);
      }
      assert.deepEqual(await scalar(sql,['{"profile_type":"squadra"}']), {profile_type:"squadra"});
    }
    await db.query("insert into profilo values ($1,$2,false,$3)",[profile,owner,"https://example.test/storage/v1/object/public/immagini_profili/"+mainPath]);
    await db.query("insert into profilo_creator values ($1,false)",[profile]);
    await db.query("insert into profilo_squadra values ($1,false)",[profile]);
    const image = (scope, viewer = null) => scalar("select public.web_profile_image_path_v1($1,$2,$3)", [profile,scope,viewer]);
    assert.equal(await image("squadra"),mainPath);
    assert.equal(await image("main"),null);
    assert.equal(await image("creators",profile),null);
    assert.equal(await image("creators",owner),mainPath);
    assert.equal(await image("main",owner),mainPath);
    await db.query("insert into media_profilo values ($1,'foto_profilo','squadra','',null)",[profile]);
    assert.equal(await image("squadra"),null);
    await assert.rejects(db.query("select public.admin_profile_image_path_v1($1,'creators')",[profile]), /ADMIN_ACCESS_DENIED/);
    assert.equal(await scalar("select has_function_privilege('authenticated','public.web_profile_image_path_v1(uuid,text,uuid)','execute')"),false);
    await db.exec(`insert into annuncio select gen_random_uuid(), null, now()+i*interval '1 day', 'Lazio', 'pubblicato',
      case when i>6 then 'annuncio_creators' else 'annuncio_giocatore' end, false,false,null,false from generate_series(1,12) i;`);
    const suspended = await scalar("select uuid from annuncio where tipologia_annuncio='annuncio_creators' limit 1");
    assert.equal(await scalar("select public.get_owned_priority_checkout_v1($1)",[suspended]),null);
    assert.deepEqual(await scalar("select private.notification_display_ref($1,false)",[JSON.stringify({kind:"annuncio",id:suspended})]),{href:null,label:"Contenuto non disponibile"});
    assert.deepEqual(await scalar("select public.submit_manifestazione_interesse_v1(null,'squadra','annuncio',$1,null,null,null,true,true,null)",[suspended]),{status:"invalid_target"});
    await db.exec(`alter table public.annuncio enable row level security;
      grant select,update,delete on public.annuncio to authenticated;
      create policy fixture_owned on public.annuncio for all to authenticated using(true) with check(true);
      set role authenticated;`);
    assert.equal((await db.query("select uuid from public.annuncio where uuid=$1",[suspended])).rows.length,1);
    assert.equal((await db.query("update public.annuncio set nascosto=true where uuid=$1 returning uuid",[suspended])).rows.length,0);
    assert.equal((await db.query("delete from public.annuncio where uuid=$1 returning uuid",[suspended])).rows.length,0);
    await db.exec("reset role");
    assert.equal(await scalar("select count(*)::int from public.latest_regional_announcement_ids_v1() x join annuncio a on a.uuid=x.id where a.tipologia_annuncio='annuncio_giocatore'"),6);
  } finally {
    await db.close();
  }
});

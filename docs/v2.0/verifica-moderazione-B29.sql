-- B29 | confronto di sola lettura con il replay al checkpoint 20261130233759.
begin read only;
set local search_path = pg_catalog;
with routines as (
  select p.*, n.nspname || '.' || p.proname || '(' || oidvectortypes(p.proargtypes) || ')' as firma
  from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where (n.nspname, p.proname) in (
    ('private','notify_interest_v1'), ('private','my_interest_history'),
    ('public','submit_manifestazione_interesse_v2'),
    ('private','admin_list_interests_v1'), ('public','admin_list_interests_v1'),
    ('private','admin_decide_interest_v1'), ('public','admin_decide_interest_v1'))
), oggetti(oggetto, valore) as (
  select 'routine ' || firma,
    jsonb_build_array(prokind, pg_get_userbyid(proowner),
      case when prokind in ('f','p') then replace(pg_get_functiondef(oid), chr(13)||chr(10), chr(10)) end)
  from routines
  union all
  select 'execute ' || firma, jsonb_build_array(
    (select jsonb_agg(jsonb_build_array(grantee::regrole::text, grantor::regrole::text, privilege_type, is_grantable)
       order by grantee::regrole::text collate "C", grantor::regrole::text collate "C", privilege_type)
     from aclexplode(coalesce(proacl, acldefault('f', proowner)))),
    (select jsonb_agg(jsonb_build_array(r, has_function_privilege(r, oid, 'EXECUTE'),
                         has_function_privilege(r, oid, 'EXECUTE WITH GRANT OPTION')) order by r collate "C")
     from unnest(array['anon','authenticated','service_role']) r))
  from routines
  union all
  select 'colonna ' || a.attname, jsonb_build_array(format_type(a.atttypid,a.atttypmod),
    a.attnotnull, pg_get_expr(d.adbin,d.adrelid), a.attidentity, a.attgenerated,
    (select jsonb_agg(jsonb_build_array(grantee::regrole::text, grantor::regrole::text, privilege_type, is_grantable)
     order by grantee::regrole::text collate "C", grantor::regrole::text collate "C", privilege_type)
     from aclexplode(a.attacl)))
  from pg_attribute a left join pg_attrdef d on (d.adrelid,d.adnum)=(a.attrelid,a.attnum)
  where a.attrelid=to_regclass('private.manifestazioni_interesse') and not a.attisdropped
    and a.attname in ('stato_moderazione','motivo_rifiuto','decisa_il','decisa_da')
  union all
  select 'vincolo ' || conname, jsonb_build_array(pg_get_constraintdef(oid),convalidated)
  from pg_constraint where conrelid=to_regclass('private.manifestazioni_interesse')
    and conname='interessi_decisione_check'
  union all
  select 'indice interessi_moderazione_idx', jsonb_build_array(pg_get_indexdef(indexrelid),indisvalid,indisready,indislive)
  from pg_index where indexrelid=to_regclass('private.interessi_moderazione_idx')
    and indrelid=to_regclass('private.manifestazioni_interesse')
  union all
  select 'trigger ' || tgname, jsonb_build_array(pg_get_triggerdef(oid),tgenabled)
  from pg_trigger where tgrelid=to_regclass('private.manifestazioni_interesse') and not tgisinternal
    and tgname in ('notification_interest','notification_interest_approval')
), rilevati as (
  select oggetto, encode(sha256(convert_to(valore::text,'UTF8')), 'hex') as impronta from oggetti
), attesi(oggetto, impronta) as (values
    ('colonna decisa_da', '44e6ea8e8a3a9247060eb4bc7c6f2d7b604e78b819458d93bd7654aac1d82411'),
    ('colonna decisa_il', '70c0db13cbe8fbaf3a8b1073d851a4f69277e4a6d0729be4e2bb13b9b0ab0335'),
    ('colonna motivo_rifiuto', '3288a948c91cc5a3fb937d3da1754eabb103f591f3fc946741249b7799f5bb76'),
    ('colonna stato_moderazione', '194183c2e266ddded2b85599401d184160ea3c8e50043486f04a68a3564e1340'),
    ('execute private.admin_decide_interest_v1(bigint, text, text)', '5c76557ef663441853f0ae232f6546a363a357d043c825a4c5f1f64f9bcda049'),
    ('execute private.admin_list_interests_v1(text, bigint)', '5c76557ef663441853f0ae232f6546a363a357d043c825a4c5f1f64f9bcda049'),
    ('execute private.my_interest_history(text, timestamp with time zone, bigint)', '5c76557ef663441853f0ae232f6546a363a357d043c825a4c5f1f64f9bcda049'),
    ('execute private.notify_interest_v1()', '537ab44e9c11b814233bf37b9f65ce7327147352197ff1edce4a60222f09406e'),
    ('execute public.admin_decide_interest_v1(bigint, text, text)', '5c76557ef663441853f0ae232f6546a363a357d043c825a4c5f1f64f9bcda049'),
    ('execute public.admin_list_interests_v1(text, bigint)', '5c76557ef663441853f0ae232f6546a363a357d043c825a4c5f1f64f9bcda049'),
    ('execute public.submit_manifestazione_interesse_v2(uuid, text, text, uuid, text, text, text, boolean, boolean, text, text)', '537ab44e9c11b814233bf37b9f65ce7327147352197ff1edce4a60222f09406e'),
    ('indice interessi_moderazione_idx', '3a21f36d9d6a78544b3509775a5ca086edac3ad58722fc95243c0fede8495759'),
    ('routine private.admin_decide_interest_v1(bigint, text, text)', '63d5c160b710821bf488a8c00bc5b8c65d36ab3cd4ecbaa3deb333a93bee42b4'),
    ('routine private.admin_list_interests_v1(text, bigint)', 'f043a44a2660bb3ef1df7a36b6af0091402d12b9afd93f8982f5ef8896c3a120'),
    ('routine private.my_interest_history(text, timestamp with time zone, bigint)', 'f5c1fad19801f1f5d3182fbc8c85ec0562ddcb0fd16d199e0676449242190894'),
    ('routine private.notify_interest_v1()', '41f00e7aca21bc89555e16cc08da1e0d08f525d88d7e8344df06709d075443a4'),
    ('routine public.admin_decide_interest_v1(bigint, text, text)', '83e9c75d7a995db3c0d490616a36fe5146ff31dedb8840561c800f4c3aff4bab'),
    ('routine public.admin_list_interests_v1(text, bigint)', 'a99ecd6101caf7f6658488dd95921bde9d6940116f8cec68db0f95de5f4ceb6e'),
    ('routine public.submit_manifestazione_interesse_v2(uuid, text, text, uuid, text, text, text, boolean, boolean, text, text)', 'b1e8c8f0a8515c072a6aba2ea3fb8d4367ac40ab949fa5400140c5922fa034fc'),
    ('trigger notification_interest', '9532df5426e6ff849cfbed324a668a38b25e720faddc6a4a7626e28e10ee7143'),
    ('trigger notification_interest_approval', 'f555e37bb4b3da48d413ccc43a3db09e61c7a3f788d754e5ca2c638a27f6ba41'),
    ('vincolo interessi_decisione_check', '57ae9a2eb60b593c937f8eaab6769f51869021c878f572eaf8319a02afe64c87')
), confronto as (
  select oggetto, a.impronta as attesa, r.impronta as rilevata
  from attesi a full join rilevati r using (oggetto)
)
select count(*) filter (where attesa = rilevata) as coincidenti,
       count(*) filter (where attesa is distinct from rilevata) as differenze,
       coalesce(jsonb_agg(jsonb_build_object('oggetto', oggetto, 'attesa', attesa, 'rilevata', rilevata)
         order by oggetto) filter (where attesa is distinct from rilevata), '[]'::jsonb) as dettagli
from confronto;
commit;

-- Terza migrazione B29. Lettura dei cataloghi senza pubblicare annunci.
with scrittori as (
  select ingresso, p.oid, p.prosrc as corpo, punto_inserimento
  from (values
    ('web', 'public.publish_announcement_core_v1(uuid,jsonb,text,text)',
      E'perform pg_catalog.pg_advisory_xact_lock(\n    pg_catalog.hashtextextended(''utente-email:'''),
    ('admin', 'public.admin_create_announcement_before_direct_v1(uuid,jsonb)',
      'if p_payload->>''author_mode''=''registered'' then')
  ) as ingressi(ingresso, firma, punto_inserimento)
  left join pg_catalog.pg_proc p on p.oid = to_regprocedure(firma)
), verifica_definizioni as (
  select ingresso, oid is not null as presente,
    coalesce(cardinality(string_to_array(corpo, 'INVALID_STAFF_ANNOUNCEMENT_DETAIL')) - 1, 0) as guardie,
    coalesce(cardinality(string_to_array(corpo, 'private.staff_step11_detail_is_valid')) - 1, 0) as chiamate_validatore,
    coalesce(strpos(
      regexp_replace(corpo, '[[:space:]]+', '', 'g'),
      regexp_replace($guard$if p_payload ->> 'announcement_type' = 'annuncio_staff_sportivo'
    and not private.staff_step11_detail_is_valid(p_payload -> 'detail') then
    raise exception using errcode = '22023', message = 'INVALID_STAFF_ANNOUNCEMENT_DETAIL';
  end if;
  $guard$ || punto_inserimento, '[[:space:]]+', '', 'g')
    ) > 0, false) as guardia_in_posizione
  from scrittori
)
select
  (select max(version) from supabase_migrations.schema_migrations) as ultima_versione,
  exists(select from supabase_migrations.schema_migrations
    where version = '20261205125951') as staff_registrata,
  to_regprocedure('private.staff_step11_detail_is_valid(jsonb)') is not null as validatore_presente,
  (select to_jsonb(v) - 'ingresso' from verifica_definizioni v where ingresso = 'web') as web,
  (select to_jsonb(v) - 'ingresso' from verifica_definizioni v where ingresso = 'admin') as admin;

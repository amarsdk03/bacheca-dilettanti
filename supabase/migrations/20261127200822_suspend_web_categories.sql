begin;

-- Keep the complete category catalogue and its rows available to Admin.
create or replace function public.latest_regional_announcement_ids_v1()
returns table(id uuid) language sql stable security invoker set search_path='' as $$
  select uuid from (
    select distinct on (coalesce(gruppo_pubblicazione,uuid)) uuid, creato_il
    from public.annuncio
    where stato_annuncio='pubblicato' and nascosto is false and privato is false
      and eliminato_il is null and profile_admin_hidden is false
      and tipologia_annuncio in ('annuncio_giocatore','annuncio_squadra_cerca_giocatore',
        'annuncio_squadra_cerca_staff','annuncio_squadra_cerca_partita','annuncio_squadra_cerca_sponsor',
        'annuncio_staff_sportivo','annuncio_arbitro','annuncio_torneo_evento')
    order by coalesce(gruppo_pubblicazione,uuid), regione_pubblicazione nulls last, uuid
  ) representatives order by creato_il desc nulls last, uuid desc limit 6;
$$;

-- Preserve the installed implementations, including the regional rollout and retry handling.
do $migration$
declare
  signature regprocedure;
  definition text;
  guarded text;
  guard text := $guard$
  if p_payload->>'profile_type' in ('creators','servizi-consulenze','campi-impianti-sportivi')
    or p_payload->>'announcement_type' in ('annuncio_creators','annuncio_servizi_consulenze','annuncio_campo_impianto')
  then raise exception 'PROFILE_TYPE_UNAVAILABLE' using errcode='22023'; end if;
$guard$;
begin
  foreach signature in array array[
    'public.publish_announcement_v2(uuid,jsonb,text,text,text)'::regprocedure,
    'public.publish_announcement_v3(uuid,jsonb,text,text,text)'::regprocedure
  ] loop
    definition := pg_get_functiondef(signature);
    guarded := regexp_replace(definition,'(?in)^begin[[:blank:]]*', 'begin' || guard);
    if definition=guarded then raise exception 'Missing publication guard anchor: %', signature; end if;
    execute guarded;
  end loop;
end
$migration$;

-- These Web entry points also address saved announcements by UUID.
do $migration$
declare
  target record;
  definition text;
  guarded text;
begin
  for target in select * from (values
    ('public.get_owned_priority_checkout_v1(uuid)'::regprocedure, $guard$
      if exists(select 1 from public.annuncio where uuid=p_announcement_id and
        tipologia_annuncio in ('annuncio_creators','annuncio_servizi_consulenze','annuncio_campo_impianto'))
      then return null; end if;
    $guard$),
    ('public.submit_manifestazione_interesse_v1(uuid,text,text,uuid,text,text,text,boolean,boolean,text)'::regprocedure, $guard$
      if p_sender_profile_type in ('creators','campi-impianti-sportivi','servizi-consulenze')
        or p_target_profile_type in ('creators','campi-impianti-sportivi','servizi-consulenze')
        or (p_target_kind='annuncio' and exists(select 1 from public.annuncio where uuid=p_target_uuid and
          tipologia_annuncio in ('annuncio_creators','annuncio_servizi_consulenze','annuncio_campo_impianto')))
      then return jsonb_build_object('status','invalid_target'); end if;
    $guard$),
    ('private.notification_display_ref(jsonb,boolean)'::regprocedure, $guard$
      if (p_ref->>'kind'='profilo' and p_ref->>'type' in ('creators','campi-impianti-sportivi','servizi-consulenze'))
        or (p_ref->>'kind'='annuncio' and exists(select 1 from public.annuncio where uuid=(p_ref->>'id')::uuid and
          tipologia_annuncio in ('annuncio_creators','annuncio_servizi_consulenze','annuncio_campo_impianto')))
      then return jsonb_build_object('label','Contenuto non disponibile','href',null); end if;
    $guard$)
  ) guards(signature, body) loop
    definition := pg_get_functiondef(target.signature);
    guarded := regexp_replace(definition,'(?in)^begin[[:blank:]]*', 'begin ' || target.body);
    if definition=guarded then raise exception 'Missing Web guard anchor: %', target.signature; end if;
    execute guarded;
  end loop;
end
$migration$;

create policy web_category_update on public.annuncio as restrictive for update to authenticated
  using (tipologia_annuncio not in ('annuncio_creators','annuncio_servizi_consulenze','annuncio_campo_impianto'))
  with check (tipologia_annuncio not in ('annuncio_creators','annuncio_servizi_consulenze','annuncio_campo_impianto'));
create policy web_category_delete on public.annuncio as restrictive for delete to authenticated
  using (tipologia_annuncio not in ('annuncio_creators','annuncio_servizi_consulenze','annuncio_campo_impianto'));

-- Resolve only objects belonging to the requested profile and image scope.
-- An explicit empty scoped image disables inheritance from the main image.
create function private.profile_image_path_v1(p_id uuid, p_scope text)
returns text language plpgsql stable security invoker set search_path='' as $$
declare
  scope_key text := nullif(p_scope,'main');
  object_path text;
  link text;
begin
  select storage_path, link_media into object_path, link from public.media_profilo
    where uuid_profilo=p_id and formato_media='foto_profilo' and sottoprofilo is not distinct from scope_key;
  if not found and scope_key is not null then
    return private.profile_image_path_v1(p_id,'main');
  elsif not found then
    select link_foto_profilo into link from public.profilo where uuid=p_id;
  end if;
  if nullif(btrim(link),'') is null then return null; end if;
  object_path := coalesce(object_path, substring(link from '/storage/v1/object/public/immagini_profili/([^?#]+)'));
  if split_part(object_path,'/',1)=p_id::text and (split_part(object_path,'/',2)=coalesce(scope_key,'principale')
      or (scope_key='servizi-consulenze' and split_part(object_path,'/',2)='professionisti-studi'))
    and object_path ~ '^[^/]+/[^/]+/[a-fA-F0-9-]{36}[.]webp$' then return object_path; end if;
  return null;
end $$;

create function public.web_profile_image_path_v1(p_id uuid, p_scope text, p_viewer uuid)
returns text language plpgsql stable security definer set search_path='' as $$
declare
  account_id uuid;
  hidden boolean;
  child_table text;
  visible boolean;
  owned boolean;
begin
  select uuid_utente, nascosto into account_id,hidden from public.profilo where uuid=p_id;
  if account_id is null then return null; end if;
  owned := p_viewer is not null and p_viewer=account_id;
  if p_scope='main' then
    if owned then return private.profile_image_path_v1(p_id,p_scope); end if;
    return null;
  end if;
  if not owned and (hidden is not false or p_scope in ('creators','campi-impianti-sportivi','servizi-consulenze')
      or private.profile_is_admin_hidden_v1(p_id,p_scope)) then return null; end if;
  child_table := case p_scope when 'giocatore' then 'profilo_giocatore' when 'squadra' then 'profilo_squadra'
    when 'staff-sportivo' then 'profilo_staff_sportivo' when 'arbitro' then 'profilo_arbitro'
    when 'torneo-evento' then 'profilo_torneo_evento' when 'creators' then 'profilo_creator'
    when 'campi-impianti-sportivi' then 'profilo_campi_impianti' when 'servizi-consulenze' then 'profilo_servizi_consulenze' end;
  if child_table is null then return null; end if;
  execute format('select exists(select 1 from public.%I where uuid_profilo=$1 and nascosto is false)',child_table)
    into visible using p_id;
  if visible then return private.profile_image_path_v1(p_id,p_scope); end if;
  return null;
end $$;

create function public.admin_profile_image_path_v1(p_id uuid, p_scope text)
returns text language plpgsql stable security definer set search_path='' as $$
begin
  perform private.require_admin_context_v1();
  return private.profile_image_path_v1(p_id,p_scope);
end $$;

revoke all on function private.profile_image_path_v1(uuid,text),
  public.web_profile_image_path_v1(uuid,text,uuid), public.admin_profile_image_path_v1(uuid,text)
  from public,anon,authenticated,service_role;
grant execute on function public.web_profile_image_path_v1(uuid,text,uuid) to service_role;
grant execute on function public.admin_profile_image_path_v1(uuid,text) to authenticated;
create policy admin_profile_image_read on storage.objects for select to authenticated
  using (case when bucket_id='immagini_profili' then exists(select 1 from private.require_admin_context_v1()) else false end);

notify pgrst, 'reload schema';
commit;

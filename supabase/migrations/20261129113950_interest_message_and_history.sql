begin;

alter table private.manifestazioni_interesse
  add column messaggio text constraint interessi_messaggio_check check (char_length(messaggio) between 1 and 300);

-- Extend the installed writer so both API versions share every guard and quota.
do $migration$
declare
  definition text := pg_get_functiondef('public.submit_manifestazione_interesse_v1(uuid,text,text,uuid,text,text,text,boolean,boolean,text)'::regprocedure);
  replacement text;
begin
  replacement := replace(definition, 'public.submit_manifestazione_interesse_v1(', 'private.submit_interest_with_message(');
  replacement := replace(replacement, 'p_consent_version text)', 'p_consent_version text, p_message text)');
  replacement := replace(replacement,
    'email, telefono, conferma_titolarita, consenso_condivisione, versione_consensi, creato_il',
    'email, telefono, conferma_titolarita, consenso_condivisione, versione_consensi, creato_il, messaggio');
  replacement := replace(replacement,
    'v_email, v_phone, p_ownership_consent, p_sharing_consent, p_consent_version, v_now',
    $values$v_email, v_phone, p_ownership_consent, p_sharing_consent, p_consent_version, v_now,
    nullif(regexp_replace(p_message, '^[[:space:]]+|[[:space:]]+$', '', 'g'), '')$values$);
  if strpos(replacement, 'private.submit_interest_with_message(') = 0
    or strpos(replacement, 'p_message text)') = 0
    or strpos(replacement, 'creato_il, messaggio') = 0
    or strpos(replacement, 'regexp_replace(p_message,') = 0 then
    raise exception 'Missing interest writer anchors';
  end if;
  execute replacement;
end;
$migration$;

create function public.submit_manifestazione_interesse_v2(
  p_sender_user_uuid uuid, p_sender_profile_type text, p_target_kind text,
  p_target_uuid uuid, p_target_profile_type text, p_email text, p_phone text,
  p_ownership_consent boolean, p_sharing_consent boolean, p_consent_version text,
  p_message text
) returns jsonb language plpgsql security invoker set search_path = '' as $$
declare
  normalized_message text := replace(replace(p_message, E'\r\n', E'\n'), E'\r', E'\n');
begin
  if char_length(normalized_message) > 300 then
    raise exception 'Invalid interest message length.' using errcode = '22023';
  end if;
  return private.submit_interest_with_message(p_sender_user_uuid, p_sender_profile_type,
    p_target_kind, p_target_uuid, p_target_profile_type, p_email, p_phone,
    p_ownership_consent, p_sharing_consent, p_consent_version, normalized_message);
end;
$$;

create or replace function public.submit_manifestazione_interesse_v1(
  p_sender_user_uuid uuid, p_sender_profile_type text, p_target_kind text,
  p_target_uuid uuid, p_target_profile_type text, p_email text, p_phone text,
  p_ownership_consent boolean, p_sharing_consent boolean, p_consent_version text
) returns jsonb language sql security invoker set search_path = '' as $$
  select public.submit_manifestazione_interesse_v2(p_sender_user_uuid, p_sender_profile_type,
    p_target_kind, p_target_uuid, p_target_profile_type, p_email, p_phone,
    p_ownership_consent, p_sharing_consent, p_consent_version, null);
$$;

create function private.interest_history_profile_ref(p_id uuid, p_type text, p_instance_id bigint default null)
returns jsonb language sql stable security invoker set search_path = '' as $$
  select case when private.profile_is_admin_hidden_v1(p_id, p_type)
    or (p_instance_id is not null and p_instance_id is distinct from private.active_subprofile_instance_v1(p_id, p_type))
    then jsonb_build_object('label', 'Profilo non disponibile', 'href', null)
    else jsonb_build_object('label', 'Profilo', 'href',
      private.notification_display_ref(jsonb_build_object('kind', 'profilo', 'id', p_id, 'type', p_type))->>'href')
  end;
$$;

create function private.my_interest_history(p_direction text, p_cursor_date timestamptz, p_cursor_id bigint)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  account_id uuid;
  history_page jsonb;
begin
  select u.utente_uuid into account_id from public.utente u
    where u.auth_user_uuid = (select auth.uid()) and u.registrato_il is not null;
  if account_id is null then raise exception 'Interest history requires a registered account.' using errcode = '42501'; end if;
  if p_direction is null or p_direction not in ('ricevute', 'inviate')
    or (p_cursor_date is null) <> (p_cursor_id is null)
    or p_cursor_id <= 0 or not isfinite(p_cursor_date) then
    raise exception 'Invalid interest history pagination.' using errcode = '22023';
  end if;

  with page as materialized (
    select i.* from private.manifestazioni_interesse i
    where ((p_direction = 'ricevute' and i.uuid_utente_destinatario = account_id)
      or (p_direction = 'inviate' and i.uuid_utente_mittente = account_id))
      and (p_cursor_date is null or (i.creato_il, i.id) < (p_cursor_date, p_cursor_id))
    order by i.creato_il desc, i.id desc limit 21
  ), shown as (
    select * from page order by creato_il desc, id desc limit 20
  )
  select jsonb_build_object(
    'items', coalesce(jsonb_agg(jsonb_build_object(
      'id', i.id::text, 'createdAt', i.creato_il,
      'senderType', i.sottoprofilo_mittente,
      'sender', private.interest_history_profile_ref(i.uuid_profilo_mittente, i.sottoprofilo_mittente, i.id_sottoprofilo_mittente),
      'targetKind', case when i.uuid_annuncio is null then 'profilo' else 'annuncio' end,
      'target', case
        when i.uuid_annuncio is null then private.interest_history_profile_ref(i.uuid_profilo_destinatario, i.sottoprofilo_destinatario)
        when a.stato_annuncio = 'pubblicato' and a.nascosto is false and a.privato is false
          and a.profile_admin_hidden is false and a.eliminato_il is null
          and a.tipologia_annuncio not in ('annuncio_campo_impianto', 'annuncio_servizi_consulenze', 'annuncio_creators') then
          jsonb_build_object('label', 'Annuncio', 'href', '/dettagli-annuncio?id=' || a.uuid)
        else jsonb_build_object('label', 'Annuncio non disponibile', 'href', null)
      end,
      'email', i.email, 'phone', i.telefono, 'message', i.messaggio
    ) order by i.creato_il desc, i.id desc), '[]'::jsonb),
    'nextCursor', case when (select count(*) from page) > 20 then
      (select jsonb_build_object('date', creato_il, 'id', id::text) from shown order by creato_il, id limit 1)
    end
  ) into history_page
  from shown i left join public.annuncio a on a.uuid = i.uuid_annuncio;
  return history_page;
end;
$$;

create function public.my_interest_history(p_direction text, p_cursor_date timestamptz, p_cursor_id bigint)
returns jsonb language sql stable security invoker set search_path = '' as $$
  select private.my_interest_history(p_direction, p_cursor_date, p_cursor_id);
$$;

revoke all on function private.submit_interest_with_message(uuid,text,text,uuid,text,text,text,boolean,boolean,text,text),
  public.submit_manifestazione_interesse_v2(uuid,text,text,uuid,text,text,text,boolean,boolean,text,text),
  private.interest_history_profile_ref(uuid,text,bigint),
  private.my_interest_history(text,timestamptz,bigint),
  public.my_interest_history(text,timestamptz,bigint) from public, anon, authenticated, service_role;
grant execute on function private.submit_interest_with_message(uuid,text,text,uuid,text,text,text,boolean,boolean,text,text),
  public.submit_manifestazione_interesse_v2(uuid,text,text,uuid,text,text,text,boolean,boolean,text,text) to service_role;
grant execute on function private.my_interest_history(text,timestamptz,bigint),
  public.my_interest_history(text,timestamptz,bigint) to authenticated;

notify pgrst, 'reload schema';
commit;

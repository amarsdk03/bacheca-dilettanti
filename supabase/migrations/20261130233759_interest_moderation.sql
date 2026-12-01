begin;
set local lock_timeout = '10s';

-- Preserve delivery for existing requests, then queue future inserts.
alter table private.manifestazioni_interesse
  add column stato_moderazione text not null default 'approved',
  add column motivo_rifiuto text,
  add column decisa_il timestamptz,
  add column decisa_da uuid,
  add constraint interessi_decisione_check check ((
    (decisa_il is null) = (decisa_da is null)
    and (case stato_moderazione
      when 'pending' then decisa_il is null and motivo_rifiuto is null
      when 'approved' then motivo_rifiuto is null
      when 'rejected' then decisa_il is not null and char_length(motivo_rifiuto) between 1 and 500
      else false
    end)
  ) is true);

alter table private.manifestazioni_interesse alter column stato_moderazione set default 'pending';

create index interessi_moderazione_idx
  on private.manifestazioni_interesse (stato_moderazione, id desc);

create or replace function private.notify_interest_v1()
returns trigger language plpgsql security invoker set search_path = '' as $$
begin
  insert into private.notifiche (destinatario,tipo,evento,dati,interesse_id,creato_il)
  values (new.uuid_utente_destinatario,'interesse','interesse:'||new.id,
    jsonb_build_object('actor',private.notification_profile_ref(new.uuid_profilo_mittente,new.sottoprofilo_mittente),
      'target',private.notification_target_ref(new.uuid_annuncio,new.uuid_profilo_destinatario,new.sottoprofilo_destinatario)),
    new.id,coalesce(new.decisa_il,new.creato_il)) on conflict (destinatario, evento) do nothing;
  return new;
end;
$$;

drop trigger notification_interest on private.manifestazioni_interesse;
create trigger notification_interest after insert on private.manifestazioni_interesse
  for each row when (new.stato_moderazione = 'approved')
  execute function private.notify_interest_v1();
create trigger notification_interest_approval after update of stato_moderazione on private.manifestazioni_interesse
  for each row when (old.stato_moderazione = 'pending' and new.stato_moderazione = 'approved')
  execute function private.notify_interest_v1();

create or replace function public.submit_manifestazione_interesse_v2(
  p_sender_user_uuid uuid, p_sender_profile_type text, p_target_kind text,
  p_target_uuid uuid, p_target_profile_type text, p_email text, p_phone text,
  p_ownership_consent boolean, p_sharing_consent boolean, p_consent_version text,
  p_message text
) returns jsonb language plpgsql security invoker set search_path = '' as $$
declare
  result jsonb;
  normalized_message text := replace(replace(p_message, E'\r\n', E'\n'), E'\r', E'\n');
begin
  if char_length(normalized_message) > 300 then
    raise exception 'Invalid interest message length.' using errcode = '22023';
  end if;
  result := private.submit_interest_with_message(p_sender_user_uuid, p_sender_profile_type,
    p_target_kind, p_target_uuid, p_target_profile_type, p_email, p_phone,
    p_ownership_consent, p_sharing_consent, p_consent_version, normalized_message);
  if result->>'status' = 'success' then
    result := result || jsonb_build_object('moderationStatus', 'pending');
  end if;
  return result;
end;
$$;

create or replace function private.my_interest_history(p_direction text, p_cursor_date timestamptz, p_cursor_id bigint)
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
    where ((p_direction = 'ricevute' and i.uuid_utente_destinatario = account_id and i.stato_moderazione = 'approved')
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
      'email', i.email, 'phone', i.telefono, 'message', i.messaggio,
      'moderationStatus', case when p_direction = 'inviate'
        and (i.decisa_il is not null or i.stato_moderazione = 'pending') then i.stato_moderazione end,
      'moderationReason', case when p_direction = 'inviate' then i.motivo_rifiuto end
    ) order by i.creato_il desc, i.id desc), '[]'::jsonb),
    'nextCursor', case when (select count(*) from page) > 20 then
      (select jsonb_build_object('date', creato_il, 'id', id::text) from shown order by creato_il, id limit 1)
    end
  ) into history_page
  from shown i left join public.annuncio a on a.uuid = i.uuid_annuncio;
  return history_page;
end;
$$;

create function private.admin_list_interests_v1(p_status text, p_before bigint)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  result jsonb;
begin
  if current_setting('role', true) is distinct from 'authenticated' then
    raise exception 'ADMIN_ACCESS_DENIED' using errcode = '42501';
  end if;
  perform private.require_admin_context_v1();
  if p_status is null or p_status not in ('pending', 'approved', 'rejected') or p_before <= 0 then
    raise exception 'INVALID_INPUT' using errcode = '22023';
  end if;

  with page as materialized (
    select i.* from private.manifestazioni_interesse i
      where i.stato_moderazione = p_status and (p_before is null or i.id < p_before)
      order by i.id desc limit 31
  ), shown as (
    select * from page order by id desc limit 30
  )
  select jsonb_build_object(
    'items', coalesce(jsonb_agg(jsonb_build_object(
      'id', i.id::text, 'createdAt', i.creato_il,
      'senderProfileId', i.uuid_profilo_mittente, 'senderType', i.sottoprofilo_mittente,
      'targetId', coalesce(i.uuid_annuncio,i.uuid_profilo_destinatario),
      'targetKind', case when i.uuid_annuncio is not null then 'annuncio' else 'profilo' end,
      'targetTitle', a.titolo_annuncio,
      'message', i.messaggio, 'reason', i.motivo_rifiuto,
      'decidedAt', i.decisa_il, 'decidedBy', i.decisa_da
    ) order by i.id desc),'[]'::jsonb),
    'nextCursor', case when (select count(*) from page) > 30 then min(i.id)::text end
  ) into result from shown i left join public.annuncio a on a.uuid = i.uuid_annuncio;
  return result;
end;
$$;

create function private.admin_decide_interest_v1(p_id bigint, p_status text, p_reason text)
returns text language plpgsql security definer set search_path = '' as $$
declare
  actor record;
  interest private.manifestazioni_interesse;
  reason text := nullif(regexp_replace(p_reason, '^[[:space:]]+|[[:space:]]+$', '', 'g'), '');
begin
  if current_setting('role', true) is distinct from 'authenticated' then
    raise exception 'ADMIN_ACCESS_DENIED' using errcode = '42501';
  end if;
  select * into strict actor from private.require_admin_context_v1();
  if p_id is null or p_id <= 0 or p_status is null or p_status not in ('approved','rejected')
    or char_length(p_reason) > 500
    or (p_status = 'rejected') <> (reason is not null) then
    raise exception 'INVALID_INPUT' using errcode = '22023';
  end if;

  select * into interest from private.manifestazioni_interesse where id = p_id for update;
  if not found then return 'not_found'; end if;
  if interest.stato_moderazione = p_status and interest.motivo_rifiuto is not distinct from reason then
    return 'ok';
  end if;
  if interest.stato_moderazione <> 'pending' then return 'conflict'; end if;

  update private.manifestazioni_interesse
    set stato_moderazione = p_status, motivo_rifiuto = reason,
        decisa_il = clock_timestamp(), decisa_da = actor.auth_user_uuid
    where id = p_id;
  return 'ok';
end;
$$;

create function public.admin_list_interests_v1(p_status text, p_before bigint)
returns jsonb language sql stable security invoker set search_path = '' as $$
  select private.admin_list_interests_v1(p_status, p_before);
$$;

create function public.admin_decide_interest_v1(p_id bigint, p_status text, p_reason text)
returns text language sql security invoker set search_path = '' as $$
  select private.admin_decide_interest_v1(p_id, p_status, p_reason);
$$;

revoke all on function private.admin_list_interests_v1(text,bigint), private.admin_decide_interest_v1(bigint,text,text),
  public.admin_list_interests_v1(text,bigint), public.admin_decide_interest_v1(bigint,text,text)
  from public, anon, authenticated, service_role;
grant execute on function private.admin_list_interests_v1(text,bigint), private.admin_decide_interest_v1(bigint,text,text),
  public.admin_list_interests_v1(text,bigint), public.admin_decide_interest_v1(bigint,text,text) to authenticated;

notify pgrst, 'reload schema';
commit;

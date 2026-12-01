begin;

set local lock_timeout = '10s';

create table private.registration_profile_reminder (
  profile_id uuid not null references public.profilo(uuid) on delete cascade,
  profile_type text not null check (
    profile_type in ('giocatore', 'squadra', 'staff-sportivo', 'arbitro', 'torneo-evento')
  ),
  primary key (profile_id, profile_type)
);

alter table private.registration_profile_reminder enable row level security;
revoke all on table private.registration_profile_reminder from public, anon, authenticated, service_role;

-- Stage a compatible profile payload so both Auth entry points can keep using
-- the existing consent, invitation and subprofile writers.
create function public.prepare_registration_v2(p_email text, p_payload jsonb)
returns uuid language plpgsql security invoker set search_path = '' as $$
declare
  v_selected jsonb := p_payload -> 'selectedProfileTypes';
  v_profiles jsonb := p_payload -> 'profiles';
  v_primary text := p_payload ->> 'primaryProfileType';
  v_deferred jsonb;
begin
  if p_payload -> 'version' is distinct from '2'::jsonb
    or jsonb_typeof(v_selected) is distinct from 'array'
    or jsonb_typeof(v_profiles) is distinct from 'array' then
    raise exception using errcode = '22023', message = 'INVALID_REGISTRATION_PAYLOAD';
  end if;

  if jsonb_array_length(v_selected) not between 1 and 5
    or (select count(distinct type) from jsonb_array_elements_text(v_selected) as selection(type)) <> jsonb_array_length(v_selected)
    or exists (
      select from jsonb_array_elements_text(v_selected) as selection(type)
      where type not in ('giocatore', 'squadra', 'staff-sportivo', 'arbitro', 'torneo-evento')
    )
    or v_primary is null or not (v_selected ? v_primary)
    or jsonb_array_length(v_profiles) <> 1
    or v_profiles -> 0 ->> 'type' is distinct from v_primary
    or jsonb_typeof(v_profiles -> 0 -> 'draft') is distinct from 'object'
    or jsonb_typeof(v_profiles -> 0 -> 'locations') is distinct from 'array' then
    raise exception using errcode = '22023', message = 'INVALID_REGISTRATION_PAYLOAD';
  end if;

  select coalesce(jsonb_agg(type), '[]'::jsonb) into v_deferred
    from jsonb_array_elements_text(v_selected) as selection(type) where type <> v_primary;

  return public.prepare_registration(p_email, p_payload || jsonb_build_object(
    'version', 1,
    'selectedProfileTypes', jsonb_build_array(v_primary),
    'deferredProfileTypes', v_deferred
  ));
end;
$$;

create function private.save_registration_profile_reminders_v1(p_user_id uuid, p_payload jsonb)
returns void language plpgsql set search_path = '' as $$
declare
  v_profile_id uuid;
begin
  if jsonb_typeof(p_payload -> 'deferredProfileTypes') is distinct from 'array' then return; end if;

  select p.uuid into strict v_profile_id
    from public.profilo p join public.utente u on u.utente_uuid = p.uuid_utente
    where u.auth_user_uuid = p_user_id;

  insert into private.registration_profile_reminder (profile_id, profile_type)
  select v_profile_id, selection.type
    from jsonb_array_elements_text(p_payload -> 'deferredProfileTypes') as selection(type)
    where selection.type <> p_payload ->> 'primaryProfileType'
      and not exists (
        select from (
          select 'giocatore' as type from public.profilo_giocatore where uuid_profilo = v_profile_id and nascosto is false
          union all select 'squadra' from public.profilo_squadra where uuid_profilo = v_profile_id and nascosto is false
          union all select 'staff-sportivo' from public.profilo_staff_sportivo where uuid_profilo = v_profile_id and nascosto is false
          union all select 'arbitro' from public.profilo_arbitro where uuid_profilo = v_profile_id and nascosto is false
          union all select 'torneo-evento' from public.profilo_torneo_evento where uuid_profilo = v_profile_id and nascosto is false
        ) active where active.type = selection.type
      )
  on conflict (profile_id, profile_type) do nothing;
end;
$$;

-- Both the Auth insert trigger and completion of a verified OTP identity call
-- this provisioner. Keep its checks and ordering, including the invitation path.
do $migration$
declare
  v_definition text := pg_get_functiondef('private.provision_auth_user(uuid,text,jsonb)'::regprocedure);
  v_anchor constant text := 'perform private.finalize_registration_current_teams_v1(p_user_id,p_payload);';
begin
  if strpos(v_definition, v_anchor) = 0 then
    raise exception 'Registration provisioner insertion point not found';
  end if;
  execute replace(v_definition, v_anchor, v_anchor || chr(10) ||
    '  perform private.save_registration_profile_reminders_v1(p_user_id,p_payload);');
end;
$migration$;

create function private.complete_registration_profile_reminder_v1()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.nascosto is false then
    delete from private.registration_profile_reminder
      where profile_id = new.uuid_profilo and profile_type = tg_argv[0];
  end if;
  return new;
end;
$$;

do $migration$
declare
  v_target record;
begin
  for v_target in select * from (values
    ('profilo_giocatore', 'giocatore'),
    ('profilo_squadra', 'squadra'),
    ('profilo_staff_sportivo', 'staff-sportivo'),
    ('profilo_arbitro', 'arbitro'),
    ('profilo_torneo_evento', 'torneo-evento')
  ) targets(table_name, profile_type) loop
    execute format(
      'create trigger complete_registration_profile_reminder
        after insert or update of nascosto on public.%I for each row
        execute function private.complete_registration_profile_reminder_v1(%L)',
      v_target.table_name, v_target.profile_type
    );
  end loop;
end;
$migration$;

create function private.list_registration_profile_reminders_v1(p_profile_id uuid)
returns table (profile_type text) language sql stable security definer set search_path = '' as $$
  select r.profile_type
  from private.registration_profile_reminder r
  join public.profilo p on p.uuid = r.profile_id
  join public.utente u on u.utente_uuid = p.uuid_utente
  where r.profile_id = p_profile_id and p.nascosto is false
    and u.registrato_il is not null and u.auth_user_uuid = (select auth.uid());
$$;

create function public.list_registration_profile_reminders_v1(p_profile_id uuid)
returns table (profile_type text) language sql stable security invoker set search_path = '' as $$
  select * from private.list_registration_profile_reminders_v1(p_profile_id);
$$;

revoke all on function public.prepare_registration_v2(text,jsonb),
  private.save_registration_profile_reminders_v1(uuid,jsonb),
  private.complete_registration_profile_reminder_v1(),
  private.list_registration_profile_reminders_v1(uuid),
  public.list_registration_profile_reminders_v1(uuid)
  from public, anon, authenticated, service_role;
grant execute on function public.prepare_registration_v2(text,jsonb) to service_role;
grant usage on schema private to authenticated;
grant execute on function private.list_registration_profile_reminders_v1(uuid) to authenticated;
grant execute on function public.list_registration_profile_reminders_v1(uuid) to authenticated;

notify pgrst, 'reload schema';
commit;

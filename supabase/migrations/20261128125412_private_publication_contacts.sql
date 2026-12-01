begin;

create table private.publication_contact_default (
  profile_id uuid not null references public.profilo(uuid) on delete cascade,
  profile_type text not null,
  instance_id bigint not null,
  email text, phone text, contact_role text,
  primary key (profile_id, profile_type),
  check (email is not null or phone is not null)
);
alter table private.publication_contact_default enable row level security;
revoke all on private.publication_contact_default from public, anon, authenticated, service_role;

create function private.my_publication_contacts()
returns table(profile_type text, email text, phone text, contact_role text)
language sql stable security definer set search_path='' as $$
  select d.profile_type,d.email,d.phone,d.contact_role from private.publication_contact_default d
  join public.profilo p on p.uuid=d.profile_id
  join public.utente u on u.utente_uuid=p.uuid_utente
  where u.auth_user_uuid=(select auth.uid()) and u.registrato_il is not null and not p.nascosto
    and d.instance_id=private.active_subprofile_instance_v1(p.uuid,d.profile_type);
$$;
create function public.my_publication_contacts()
returns table(profile_type text, email text, phone text, contact_role text)
language sql stable security invoker set search_path='' as $$
  select * from private.my_publication_contacts();
$$;

-- The core already validates the format and length of each supplied contact.
do $migration$
declare
  target regprocedure;
  old_guard text;
  new_guard text;
  definition text;
begin
  for target,old_guard,new_guard in select * from (values
    ('public.publish_announcement_core_v1(uuid,jsonb,text,text)'::regprocedure,
     'if v_is_anonymous and v_contact_email is null and v_contact_phone is null then',
     'if v_contact_email is null and v_contact_phone is null then'),
    ('public.admin_create_announcement_before_direct_v1(uuid,jsonb)'::regprocedure,
     'if p_payload->>''author_mode''=''unregistered'' and not exists(select 1 from public.contatto_annuncio where uuid_annuncio=ann_id)',
     $guard$if not exists(select 1 from public.contatto_annuncio where uuid_annuncio=ann_id)
       or exists (
         select 1 from public.contatto_annuncio where uuid_annuncio=ann_id and (
           char_length(referente)>120 or
           (tipo='email' and (char_length(valore)>254 or valore !~ '^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$')) or
           (tipo='telefono' and (char_length(valore)>40 or valore !~ '^[+0-9().[:space:]-]+$'
             or char_length(regexp_replace(valore,'[^0-9]','','g')) not between 6 and 20))
         )
       )$guard$)
  ) as guards(signature,previous,replacement) loop
    definition:=pg_get_functiondef(target);
    if strpos(definition,old_guard)=0 then raise exception 'Missing contacts guard on %',target; end if;
    execute replace(definition,old_guard,new_guard);
  end loop;
end;
$migration$;

create function private.publish_with_contact_default(
  p_submission_id uuid,p_payload jsonb,p_terms_version text,p_privacy_version text,p_visibility text,p_save_contacts boolean
) returns jsonb language plpgsql security definer set search_path='' as $$
declare
  result jsonb;
  owner_profile uuid;
  kind text := p_payload->>'profile_type';
  instance bigint;
  announcement_id uuid;
begin
  result:=public.publish_announcement_v3(p_submission_id,p_payload,p_terms_version,p_privacy_version,p_visibility);
  if p_save_contacts is not true or result->>'status' is distinct from 'success'
    or (result->>'idempotent')::boolean is true then return result; end if;
  if exists (select 1 from private.announcement_submission
    where submission_id=p_submission_id and anonymous_at_publish) then return result; end if;
  announcement_id:=(result->>'announcementId')::uuid;
  select p.uuid into strict owner_profile from public.annuncio a
    join public.profilo p on p.uuid=a.autore_annuncio
    join public.utente u on u.utente_uuid=p.uuid_utente
    where a.uuid=announcement_id and u.auth_user_uuid=(select auth.uid()) and u.registrato_il is not null
    for update of p;
  instance:=private.active_subprofile_instance_v1(owner_profile,kind);
  insert into private.publication_contact_default(profile_id,profile_type,instance_id,email,phone,contact_role)
    select owner_profile,kind,instance,max(valore) filter(where tipo='email'),
      max(valore) filter(where tipo='telefono'),max(referente)
    from public.contatto_annuncio where uuid_annuncio=announcement_id
    on conflict(profile_id,profile_type) do update set instance_id=excluded.instance_id,
      email=excluded.email,phone=excluded.phone,contact_role=excluded.contact_role;
  return result;
end;
$$;

create function public.publish_announcement_v4(
  p_submission_id uuid,p_payload jsonb,p_terms_version text,p_privacy_version text,p_visibility text,p_save_contacts boolean
) returns jsonb language sql security invoker set search_path='' as $$
  select private.publish_with_contact_default(p_submission_id,p_payload,p_terms_version,p_privacy_version,p_visibility,p_save_contacts);
$$;

revoke all on function private.my_publication_contacts(),public.my_publication_contacts(),
  private.publish_with_contact_default(uuid,jsonb,text,text,text,boolean),
  public.publish_announcement_v4(uuid,jsonb,text,text,text,boolean) from public,anon,authenticated,service_role;
grant execute on function private.my_publication_contacts(),public.my_publication_contacts(),
  private.publish_with_contact_default(uuid,jsonb,text,text,text,boolean),
  public.publish_announcement_v4(uuid,jsonb,text,text,text,boolean) to authenticated;

notify pgrst,'reload schema';
commit;

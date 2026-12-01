begin;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('immagini_sponsor', 'immagini_sponsor', false, 5242880, array['image/png','image/jpeg','image/webp']);

create table private.team_sponsor_images (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid,
  mime text not null check (mime in ('image/png','image/jpeg','image/webp')),
  expires_at timestamptz not null,
  retired_at timestamptz
);
create index team_sponsor_images_owner_idx on private.team_sponsor_images(owner_id);
create index team_sponsor_images_expiry_idx on private.team_sponsor_images(expires_at);

create table private.team_sponsors (
  id uuid primary key,
  team_id bigint not null references public.profilo_squadra(id) on delete cascade,
  position smallint not null check (position between 1 and 3),
  name text not null check (char_length(btrim(name)) between 1 and 120),
  link text check (char_length(link) <= 2048 and link ~* '^https?://[^[:space:]/?#]+[^[:space:]]*$'),
  image_id uuid not null unique references private.team_sponsor_images(id),
  unique (team_id, position) deferrable initially deferred
);

create table private.team_sponsor_revisions (
  team_id bigint primary key references public.profilo_squadra(id) on delete cascade,
  revision uuid not null
);

create table private.team_sponsor_receipts (
  auth_id uuid not null,
  operation_id uuid not null,
  team_id bigint not null references public.profilo_squadra(id) on delete cascade,
  request_hash bytea not null,
  primary key (auth_id, operation_id)
);
create index team_sponsor_receipts_team_idx on private.team_sponsor_receipts(team_id);

alter table private.team_sponsor_images enable row level security;
alter table private.team_sponsors enable row level security;
alter table private.team_sponsor_revisions enable row level security;
alter table private.team_sponsor_receipts enable row level security;
revoke all on private.team_sponsor_images, private.team_sponsors, private.team_sponsor_revisions, private.team_sponsor_receipts
  from public, anon, authenticated, service_role;

create function private.retire_team_sponsor_image() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  if tg_op = 'DELETE' or old.image_id is distinct from new.image_id then
    update private.team_sponsor_images set retired_at = clock_timestamp(), owner_id = null where id = old.image_id;
  end if;
  return null;
end;
$$;
create trigger retire_team_sponsor_image after delete or update of image_id on private.team_sponsors
for each row execute function private.retire_team_sponsor_image();

create function public.reserve_team_sponsor_image_v1(p_auth_id uuid, p_mime text, p_id uuid default gen_random_uuid())
returns uuid language plpgsql security definer set search_path='' as $$
declare
  viewer_id uuid := private.registered_internal_user_id(p_auth_id);
  base_id uuid;
begin
  select p.uuid into base_id from public.profilo p
    where p.uuid_utente=viewer_id and p.nascosto is false for update;
  if base_id is null or private.profile_is_admin_hidden_v1(base_id, 'squadra') then
    raise exception 'TEAM_SPONSOR_NOT_AVAILABLE' using errcode='42501';
  end if;
  if (select count(*) from private.team_sponsor_images i where i.owner_id=viewer_id and i.retired_at is null
      and i.expires_at > now() and not exists(select 1 from private.team_sponsors s where s.image_id=i.id)) >= 12 then
    raise exception 'TEAM_SPONSOR_UPLOAD_LIMIT' using errcode='22023';
  end if;
  -- Keep reservations long enough for the two-hour Storage token to expire.
  insert into private.team_sponsor_images(id,owner_id,mime,expires_at)
    values(p_id,viewer_id,p_mime,clock_timestamp()+interval '2 hours 5 minutes');
  return p_id;
end;
$$;

create function public.team_sponsor_uploads_v1(p_auth_id uuid, p_ids uuid[])
returns table(id uuid, mime text) language sql stable security definer set search_path='' as $$
  select i.id,i.mime from private.team_sponsor_images i
  where i.id=any(p_ids) and i.owner_id=private.registered_internal_user_id(p_auth_id)
    and i.retired_at is null and i.expires_at > now()
    and not exists(select 1 from private.team_sponsors s where s.image_id=i.id);
$$;

create function public.get_team_sponsors_v1(p_profile uuid, p_viewer uuid)
returns jsonb language sql stable security definer set search_path='' as $$
  select jsonb_build_object('teamId', t.id::text, 'revision', r.revision,
    'items', coalesce((
      select jsonb_agg(jsonb_build_object('id',s.id,'name',s.name,'link',s.link,'imageId',i.id,'mime',i.mime)
        order by s.position)
      from private.team_sponsors s join private.team_sponsor_images i on i.id=s.image_id
      where s.team_id=t.id and i.retired_at is null
    ), '[]'::jsonb))
  from public.profilo p join public.profilo_squadra t on t.uuid_profilo=p.uuid
  left join private.team_sponsor_revisions r on r.team_id=t.id
  where p.uuid=p_profile and p.nascosto is false and t.nascosto is false
    and (p.uuid_utente=p_viewer or (p.uuid_utente is not null and not private.profile_is_admin_hidden_v1(p.uuid,'squadra')));
$$;

create function public.save_team_with_sponsors_v1(
  p_auth_id uuid, p_draft jsonb, p_locations jsonb, p_social_links jsonb,
  p_expected_team_id bigint, p_revision uuid, p_operation_id uuid,
  p_sponsors jsonb, p_verified_images uuid[]
) returns jsonb language plpgsql security definer set search_path='' as $$
declare
  viewer_id uuid := private.registered_internal_user_id(p_auth_id);
  base_id uuid;
  current_team_id bigint;
  current_revision uuid;
  result jsonb;
  saved_request_hash bytea;
  payload_hash bytea := sha256(convert_to(jsonb_build_array(p_draft,p_locations,p_social_links,
    p_expected_team_id,p_revision,p_sponsors)::text,'UTF8'));
  entry record;
  existing_image uuid;
  new_image uuid;
begin
  if p_operation_id is null or jsonb_typeof(p_sponsors) is distinct from 'array' then
    raise exception 'INVALID_TEAM_SPONSORS' using errcode='22023';
  end if;
  if jsonb_array_length(p_sponsors)>3
    or (select count(distinct value->>'id') from jsonb_array_elements(p_sponsors))<>jsonb_array_length(p_sponsors)
    or (select count(distinct value->>'imageId') from jsonb_array_elements(p_sponsors))<>jsonb_array_length(p_sponsors) then
    raise exception 'INVALID_TEAM_SPONSORS' using errcode='22023';
  end if;
  select p.uuid into base_id from public.profilo p where p.uuid_utente=viewer_id and p.nascosto is false for update;
  if base_id is null then raise exception 'TEAM_SPONSOR_NOT_AVAILABLE' using errcode='42501'; end if;

  select request_hash into saved_request_hash from private.team_sponsor_receipts
    where auth_id=p_auth_id and operation_id=p_operation_id;
  if found then
    if saved_request_hash<>payload_hash then raise exception 'TEAM_SPONSOR_CONFLICT' using errcode='40001'; end if;
    return jsonb_build_object('status','success');
  end if;

  select t.id into current_team_id from public.profilo_squadra t
    where t.uuid_profilo=base_id and t.nascosto is false for update;
  perform 1 from public.profile_type_state where profile_id=base_id and profile_type='squadra' for update;
  if private.profile_is_admin_hidden_v1(base_id,'squadra') then
    raise exception 'TEAM_SPONSOR_NOT_AVAILABLE' using errcode='42501';
  end if;
  select revision into current_revision from private.team_sponsor_revisions where team_id=current_team_id;
  if current_team_id is distinct from p_expected_team_id or current_revision is distinct from p_revision then
    raise exception 'TEAM_SPONSOR_CONFLICT' using errcode='40001';
  end if;

  result := public.save_owned_subprofile_with_social_links_v1(p_auth_id,'squadra',p_draft,p_locations,p_social_links);
  select t.id into strict current_team_id from public.profilo_squadra t where t.uuid_profilo=base_id and t.nascosto is false;

  delete from private.team_sponsors s where s.team_id=current_team_id
    and not exists(select 1 from jsonb_array_elements(p_sponsors) as item where (item->>'id')::uuid=s.id);
  for entry in select value,ordinality from jsonb_array_elements(p_sponsors) with ordinality loop
    new_image := (entry.value->>'imageId')::uuid;
    select s.image_id into existing_image from private.team_sponsors s
      where s.id=(entry.value->>'id')::uuid and s.team_id=current_team_id;
    if existing_image is distinct from new_image then
      if (new_image=any(p_verified_images)) is distinct from true then
        raise exception 'INVALID_TEAM_SPONSOR_IMAGE' using errcode='22023';
      end if;
      perform 1 from private.team_sponsor_images i where i.id=new_image and i.owner_id=viewer_id
        and i.retired_at is null and i.expires_at > now() for update;
      if not found then raise exception 'INVALID_TEAM_SPONSOR_IMAGE' using errcode='22023'; end if;
    end if;
    insert into private.team_sponsors as s(id,team_id,position,name,link,image_id)
      values((entry.value->>'id')::uuid,current_team_id,entry.ordinality,btrim(entry.value->>'name'),
        nullif(btrim(entry.value->>'link'),''),new_image)
      on conflict (id) do update set position=excluded.position,name=excluded.name,link=excluded.link,image_id=excluded.image_id
        where s.team_id=current_team_id;
    if not found then raise exception 'INVALID_TEAM_SPONSORS' using errcode='22023'; end if;
  end loop;
  insert into private.team_sponsor_revisions(team_id,revision) values(current_team_id,gen_random_uuid())
    on conflict(team_id) do update set revision=excluded.revision;
  insert into private.team_sponsor_receipts(auth_id,operation_id,team_id,request_hash)
    values(p_auth_id,p_operation_id,current_team_id,payload_hash);
  return result;
end;
$$;

create function public.cleanup_team_sponsor_images_v1(p_removed uuid[])
returns table(image_id uuid) language plpgsql security definer set search_path='' as $$
begin
  if p_removed is not null then
    delete from private.team_sponsor_images i where i.id=any(p_removed) and i.retired_at is not null
      and i.expires_at <= now() and not exists(select 1 from private.team_sponsors s where s.image_id=i.id);
    return;
  end if;

  return query with expired as (
    select i.id from private.team_sponsor_images i where i.expires_at <= now()
      and not exists(select 1 from private.team_sponsors s where s.image_id=i.id)
    order by i.expires_at limit 24 for update skip locked
  )
  update private.team_sponsor_images i set retired_at=coalesce(i.retired_at,clock_timestamp()),owner_id=null
    from expired where i.id=expired.id returning i.id;
end;
$$;

revoke all on function private.retire_team_sponsor_image() from public,anon,authenticated,service_role;
revoke all on function public.reserve_team_sponsor_image_v1(uuid,text,uuid), public.team_sponsor_uploads_v1(uuid,uuid[]),
  public.get_team_sponsors_v1(uuid,uuid), public.save_team_with_sponsors_v1(uuid,jsonb,jsonb,jsonb,bigint,uuid,uuid,jsonb,uuid[]),
  public.cleanup_team_sponsor_images_v1(uuid[]) from public,anon,authenticated,service_role;
grant execute on function public.reserve_team_sponsor_image_v1(uuid,text,uuid), public.team_sponsor_uploads_v1(uuid,uuid[]),
  public.get_team_sponsors_v1(uuid,uuid), public.save_team_with_sponsors_v1(uuid,jsonb,jsonb,jsonb,bigint,uuid,uuid,jsonb,uuid[]),
  public.cleanup_team_sponsor_images_v1(uuid[]) to service_role;

notify pgrst, 'reload schema';
commit;

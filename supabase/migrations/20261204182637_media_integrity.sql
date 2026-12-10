begin;

-- Image keys use the uploading Auth UUID, which can differ from the advertised author.
create function public.announcement_image_bound_v1(p_id uuid, p_path text, p_mime text)
returns boolean language sql stable security definer set search_path='' as $$
  select private.admin_announcement_image_path_valid_v1(p_path,p_mime)
    and exists (select from public.media_annuncio where uuid_annuncio=p_id and link_media=p_path and formato_media=p_mime)
    and exists (
      select from private.regional_publication_item item
      join private.admin_creation_submission_v1 receipt on receipt.publication_uuid=item.publication_id
      where item.announcement_id=p_id and receipt.actor_auth_uuid::text=split_part(p_path,'/',1)
        and receipt.submission_uuid::text=split_part(p_path,'/',2)
      union all
      select from private.announcement_submission receipt
      join public.utente u on u.utente_uuid=receipt.utente_id
      where receipt.submission_id::text=split_part(p_path,'/',2) and u.auth_user_uuid::text=split_part(p_path,'/',1)
        and (receipt.announcement_id=p_id or exists (
          select from private.regional_publication g join private.regional_publication_item i on i.publication_id=g.id
          where i.announcement_id=p_id and g.submission_id=receipt.submission_id))
    )
$$;

-- Every Web publication version delegates to the original extras validation.
-- Change only the shape check and retain the existing Auth + submission prefix check.
do $migration$
declare fn regprocedure := 'public.publish_announcement_v1(uuid,jsonb,text,text)'::regprocedure;
  original text := pg_get_functiondef(fn); needle text := 'or pg_catalog.char_length(v_image_path) > 300';
begin
  if strpos(original,needle)=0 then raise exception 'Unexpected publication definition'; end if;
  execute replace(original,needle,'or not private.admin_announcement_image_path_valid_v1(v_image_path,v_image_mime)');
end $migration$;

create table private.profile_image_revision (
  revision uuid primary key,
  profile_id uuid not null,
  scope text not null,
  object_path text unique,
  state text not null check (state in ('pending','active','retired','removed')),
  committed boolean not null default false,
  created_at timestamptz not null default now()
);
create index profile_image_pending on private.profile_image_revision(created_at) where state='pending';
create index profile_image_retired on private.profile_image_revision(created_at) where state='retired';
alter table private.profile_image_revision enable row level security;
revoke all on private.profile_image_revision from public,anon,authenticated,service_role;

create function private.lock_image_scope(p_auth uuid,p_profile uuid,p_scope text,p_deleting boolean default false) returns void
language plpgsql set search_path='' as $$
declare child text; visible boolean;
begin
  perform from public.profilo p join public.utente u on u.utente_uuid=p.uuid_utente
    where p.uuid=p_profile and u.auth_user_uuid=p_auth and p.nascosto is false for update of p;
  if not found then raise exception 'PROFILE_NOT_FOUND' using errcode='42501'; end if;
  if p_scope='main' then return; end if;
  child := case p_scope when 'giocatore' then 'profilo_giocatore' when 'squadra' then 'profilo_squadra'
    when 'arbitro' then 'profilo_arbitro' when 'staff-sportivo' then 'profilo_staff_sportivo'
    when 'torneo-evento' then 'profilo_torneo_evento' end;
  if child is null then raise exception 'PROFILE_TYPE_UNAVAILABLE'; end if;
  execute format('select exists(select from public.%I where uuid_profilo=$1 and (nascosto is false or $2))',child)
    into visible using p_profile,p_deleting;
  if not visible then raise exception 'PROFILE_NOT_FOUND'; end if;
end $$;

create function public.reserve_profile_image_v1(p_auth uuid,p_profile uuid,p_scope text,p_revision uuid)
returns text language plpgsql security definer set search_path='' as $$
declare path text := p_profile::text||'/'||case when p_scope='main' then 'principale' else p_scope end||'/'||p_revision::text||'.webp';
begin
  perform private.lock_image_scope(p_auth,p_profile,p_scope);
  insert into private.profile_image_revision(revision,profile_id,scope,object_path,state)
    values(p_revision,p_profile,p_scope,path,'pending');
  return path;
end $$;

-- Runs under the writer's profile lock. A detached historical key may be retired only
-- when it belongs to this exact slot. URL-only historical objects remain untouched.
create function private.retire_profile_image(p_profile uuid,p_scope text,p_path text) returns void
language plpgsql set search_path='' as $$
declare folder text := case when p_scope='main' then 'principale' else p_scope end;
begin
  if p_path is null or split_part(p_path,'/',1)<>p_profile::text or split_part(p_path,'/',2)<>folder
    or p_path !~ '^[^/]+/[^/]+/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}[.]webp$' then return; end if;
  insert into private.profile_image_revision(revision,profile_id,scope,object_path,state,committed)
    values(gen_random_uuid(),p_profile,p_scope,p_path,'retired',true)
    on conflict(object_path) do update set state='retired' where profile_image_revision.state='active';
end $$;

create function public.change_profile_image_v1(p_auth uuid,p_profile uuid,p_scope text,p_revision uuid,p_remove boolean)
returns void language plpgsql security definer set search_path='' as $$
declare previous public.media_profilo; pending private.profile_image_revision; link text; scope_key text:=nullif(p_scope,'main');
begin
  perform private.lock_image_scope(p_auth,p_profile,p_scope);
  if p_remove is null then raise exception 'INVALID_IMAGE_OPERATION' using errcode='22023'; end if;
  select * into pending from private.profile_image_revision where revision=p_revision and profile_id=p_profile and scope=p_scope for update;
  if found and pending.committed and (pending.object_path is null)=p_remove then return; end if;
  if p_remove then
    insert into private.profile_image_revision(revision,profile_id,scope,state,committed) values(p_revision,p_profile,p_scope,'removed',true);
  else
    if pending.state is distinct from 'pending' then raise exception 'IMAGE_REVISION_UNAVAILABLE'; end if;
    link := '/api/profili/immagine?id='||p_profile::text||'&type='||p_scope||'&v='||p_revision::text;
    update private.profile_image_revision set state='active',committed=true where revision=p_revision;
  end if;
  select * into previous from public.media_profilo where uuid_profilo=p_profile and formato_media='foto_profilo'
    and sottoprofilo is not distinct from scope_key for update;
  if p_remove and scope_key is null then
    delete from public.media_profilo where id=previous.id;
  elsif previous.id is not null then
    update public.media_profilo set link_media=coalesce(link,''),storage_path=case when not p_remove then pending.object_path end where id=previous.id;
  else
    insert into public.media_profilo(uuid_profilo,sottoprofilo,formato_media,link_media,storage_path)
      values(p_profile,scope_key,'foto_profilo',coalesce(link,''),case when not p_remove then pending.object_path end);
  end if;
  if scope_key is null then update public.profilo set link_foto_profilo=link where uuid=p_profile; end if;
  perform private.retire_profile_image(p_profile,p_scope,previous.storage_path);
end $$;

create function public.delete_subprofile_with_image_v1(p_auth uuid,p_profile uuid,p_scope text)
returns void language plpgsql security definer set search_path='' as $$
declare old_path text;
begin
  perform private.lock_image_scope(p_auth,p_profile,p_scope,true);
  if p_scope='main' then raise exception 'PROFILE_TYPE_UNAVAILABLE'; end if;
  select storage_path into old_path from public.media_profilo where uuid_profilo=p_profile and formato_media='foto_profilo' and sottoprofilo=p_scope for update;
  perform public.delete_owned_subprofile(p_auth,p_scope);
  delete from public.media_profilo where uuid_profilo=p_profile and formato_media='foto_profilo' and sottoprofilo=p_scope;
  perform private.retire_profile_image(p_profile,p_scope,old_path);
end $$;

-- Serializes with commit on the same revision. A late commit cannot reactivate it.
create function public.resolve_profile_image_v1(p_profile uuid,p_scope text,p_revision uuid) returns boolean
language plpgsql security definer set search_path='' as $$
declare result boolean;
begin
  perform from public.profilo where uuid=p_profile for update;
  -- Fence an unobserved removal so a delayed request cannot clear a subsequent save.
  insert into private.profile_image_revision(revision,profile_id,scope,state) values(p_revision,p_profile,p_scope,'removed')
    on conflict(revision) do nothing;
  update private.profile_image_revision set state=case when state='pending' then 'retired' else state end
    where revision=p_revision and profile_id=p_profile and scope=p_scope returning committed into result;
  return coalesce(result,false);
end $$;

create function public.cleanup_profile_images_v1(p_removed text[] default '{}') returns table(path text)
language plpgsql security definer set search_path='' as $$
begin
  update private.profile_image_revision set state='removed' where state='retired' and object_path=any(p_removed);
  update private.profile_image_revision set state='retired' where state='pending' and created_at < now()-interval '1 day';
  return query select r.object_path from private.profile_image_revision r where r.state='retired'
    -- A timed-out upload can still be writing. Keep its revision until the object
    -- appears, even if an earlier cleanup observed no file at this key.
    and (r.committed or exists(select from storage.objects o where o.bucket_id='immagini_profili' and o.name=r.object_path))
    and not exists(select from public.media_profilo m where m.storage_path=r.object_path
      or substring(m.link_media from '/storage/v1/object/public/immagini_profili/([^?#]+)')=r.object_path)
    and not exists(select from public.profilo p where substring(p.link_foto_profilo from '/storage/v1/object/public/immagini_profili/([^?#]+)')=r.object_path)
    order by r.created_at,r.revision limit 32;
end $$;

revoke all on function private.lock_image_scope(uuid,uuid,text,boolean),private.retire_profile_image(uuid,text,text) from public,anon,authenticated,service_role;
revoke all on function public.announcement_image_bound_v1(uuid,text,text),public.reserve_profile_image_v1(uuid,uuid,text,uuid),
 public.change_profile_image_v1(uuid,uuid,text,uuid,boolean),public.resolve_profile_image_v1(uuid,text,uuid),
 public.cleanup_profile_images_v1(text[]),public.delete_subprofile_with_image_v1(uuid,uuid,text) from public,anon,authenticated,service_role;
grant execute on function public.announcement_image_bound_v1(uuid,text,text),public.reserve_profile_image_v1(uuid,uuid,text,uuid),
 public.change_profile_image_v1(uuid,uuid,text,uuid,boolean),public.resolve_profile_image_v1(uuid,text,uuid),
 public.cleanup_profile_images_v1(text[]),public.delete_subprofile_with_image_v1(uuid,uuid,text) to service_role;
notify pgrst,'reload schema';
commit;

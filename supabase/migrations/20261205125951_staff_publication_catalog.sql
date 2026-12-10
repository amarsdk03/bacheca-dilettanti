begin;

-- Reuse the installed catalog in both writers, after their existing receipt branches.
-- Replacing the function bodies in place retains the signatures, owners and grants.
do $migration$
declare
  target regprocedure;
  anchor text;
  definition text;
  guard constant text := $guard$if p_payload ->> 'announcement_type' = 'annuncio_staff_sportivo'
    and not private.staff_step11_detail_is_valid(p_payload -> 'detail') then
    raise exception using errcode = '22023', message = 'INVALID_STAFF_ANNOUNCEMENT_DETAIL';
  end if;

  $guard$;
begin
  for target, anchor in select * from (values
    ('public.publish_announcement_core_v1(uuid,jsonb,text,text)'::regprocedure,
     E'perform pg_catalog.pg_advisory_xact_lock(\n    pg_catalog.hashtextextended(''utente-email:'''),
    ('public.admin_create_announcement_before_direct_v1(uuid,jsonb)'::regprocedure,
     'if p_payload->>''author_mode''=''registered'' then')
  ) as writers(signature, marker) loop
    definition := pg_catalog.pg_get_functiondef(target);
    if pg_catalog.array_length(pg_catalog.string_to_array(definition, anchor), 1) <> 2 then
      raise exception 'Unexpected Staff validation anchor in %', target;
    end if;
    execute pg_catalog.replace(definition, anchor, guard || anchor);
  end loop;
end
$migration$;

commit;

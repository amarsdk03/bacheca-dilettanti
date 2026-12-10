begin read only;
set local role anon;
do $probe$
begin
  perform public.announcement_directory_v1('{}','{}','{}','{}',1,2026,'{}');
  raise exception 'anon could execute directory reader';
exception when insufficient_privilege then null;
end $probe$;
set local role authenticated;
do $probe$
begin
  perform public.announcement_directory_v1('{}','{}','{}','{}',1,2026,'{}');
  raise exception 'authenticated could execute directory reader';
exception when insufficient_privilege then null;
end $probe$;
set local role service_role;
do $probe$
begin
  if public.announcement_directory_v1('{}','{}','{}','{}',9007199254740991,2026,'{}')
    is distinct from '{"rows":[],"currentPage":1,"total":0,"regionCounts":{}}'::jsonb then
    raise exception 'unexpected empty page';
  end if;
  if has_table_privilege(current_user,'private.directory_catalog_v1','insert,update,delete') then
    raise exception 'directory catalog must be read only to API roles';
  end if;
end $probe$;
rollback;

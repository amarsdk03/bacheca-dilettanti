begin read only;
set local role anon;
do $$ begin
  perform public.profile_directory_v1('{}','{}','{}','{}',1,0,date '2026-12-01');
  raise exception 'anon could run profile directory';
exception when insufficient_privilege then null;
end $$;
set local role authenticated;
do $$ begin
  perform public.profile_directory_v1('{}','{}','{}','{}',1,0,date '2026-12-01');
  raise exception 'authenticated could run profile directory';
exception when insufficient_privilege then null;
end $$;
set local role service_role;
do $$ begin
  if public.profile_directory_v1('{}','{}','{}','{}',1000,0,date '2026-12-01')
    is distinct from '{"rows":[],"regionCounts":{},"total":0,"currentPage":1}'::jsonb then
    raise exception 'unexpected empty profile directory';
  end if;
  if has_table_privilege(current_user,'private.profile_directory_labels_v1','insert,update,delete') then
    raise exception 'profile catalog writable';
  end if;
end $$;
rollback;

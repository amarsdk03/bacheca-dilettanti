-- Quinta migrazione B29. Verifica delle definizioni e dei privilegi.
with oggetti as (
  select to_regprocedure('public.profile_directory_v1(text[],text[],jsonb,text[],integer,bigint,date)') as rpc,
         to_regclass('private.profile_directory_labels_v1') as catalogo,
         to_regclass('private.pdir_children_v1') as vista
)
select
  exists(select from pg_proc where oid = rpc and provolatile = 's' and not prosecdef)
    as rpc_di_lettura,
  coalesce(has_function_privilege('service_role', rpc, 'EXECUTE')
    and not has_function_privilege('anon', rpc, 'EXECUTE')
    and not has_function_privilege('authenticated', rpc, 'EXECUTE'), false)
    as permessi_rpc,
  exists(select from pg_class where oid = catalogo and relkind = 'r' and relrowsecurity)
    as catalogo_con_rls,
  coalesce(has_table_privilege('service_role', catalogo, 'SELECT')
    and not has_table_privilege('service_role', catalogo, 'INSERT,UPDATE,DELETE,TRUNCATE')
    and not has_table_privilege('anon', catalogo, 'SELECT')
    and not has_table_privilege('authenticated', catalogo, 'SELECT'), false)
    as permessi_catalogo,
  exists(select from pg_class where oid = vista and relkind = 'v'
    and 'security_invoker=true' = any(reloptions)
    and has_table_privilege('service_role', vista, 'SELECT')
    and not has_table_privilege('anon', vista, 'SELECT')
    and not has_table_privilege('authenticated', vista, 'SELECT')) as vista_con_accessi_previsti
from oggetti;

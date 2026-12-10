-- Quarta migrazione B29. Verifica delle definizioni e dei privilegi.
with oggetti as (
  select to_regprocedure('public.announcement_directory_v1(text[],text[],jsonb,text[],bigint,integer,jsonb)') as rpc,
         to_regclass('private.directory_catalog_v1') as catalogo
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
  exists(select from pg_collation where oid = to_regcollation('private.directory_italian_v1')
    and collprovider = 'i') as ordinamento_italiano
from oggetti;

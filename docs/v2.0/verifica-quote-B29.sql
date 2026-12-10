-- Seconda migrazione B29. Lettura dei soli cataloghi, senza consumare quote.
with rpc as (
  select to_regprocedure(firma) as id
  from (values
    ('public.consume_otp_attempt_v1(text,text)'),
    ('public.submit_anonymous_report_v2(text,uuid,text,text,text,text)')
  ) as firme(firma)
)
select
  exists (
    select from pg_class
    where oid = to_regclass('private.abuse_attempt') and relkind = 'r' and relrowsecurity
  ) as tabella_con_rls,
  (select count(*) = 2 from pg_index
    where indrelid = to_regclass('private.abuse_attempt') and indisvalid and indisready
      and indexrelid in (to_regclass('private.abuse_attempt_window'),
                         to_regclass('private.abuse_attempt_expiry'))) as due_indici_validi,
  exists (
    select from pg_proc where oid = to_regprocedure('private.expire_abuse_attempts()')
      and not has_function_privilege('anon', oid, 'EXECUTE')
      and not has_function_privilege('authenticated', oid, 'EXECUTE')
      and not has_function_privilege('service_role', oid, 'EXECUTE')
  ) as pulizia_interna,
  (select count(*) = 2 from rpc join pg_proc p on p.oid = rpc.id
    where p.prosecdef and has_function_privilege('service_role', p.oid, 'EXECUTE')
      and not has_function_privilege('anon', p.oid, 'EXECUTE')
      and not has_function_privilege('authenticated', p.oid, 'EXECUTE')) as permessi_due_rpc;

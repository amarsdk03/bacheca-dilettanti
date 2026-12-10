-- One named object per line. All identities and references are independent of OIDs.
SET search_path = pg_catalog;
WITH ns AS (
  SELECT oid, nspname, nspowner, nspacl FROM pg_namespace
  WHERE nspname IN ('public', 'private', 'auth', 'storage')
), relations AS (
  SELECT c.*, n.nspname AS schema FROM pg_class c JOIN ns n ON n.oid=c.relnamespace
  WHERE c.relkind IN ('r','p','v','m','S','f')
), entries(kind, value) AS (
  SELECT 'role', to_jsonb(x) FROM (
    SELECT rolname AS name, rolsuper AS superuser, rolbypassrls AS bypass_rls, rolinherit AS inherit,
      rolcanlogin AS login, rolcreaterole AS create_role, rolcreatedb AS create_db
    FROM pg_roles WHERE rolname !~ '^pg_'
  ) x
  UNION ALL SELECT 'membership', to_jsonb(x) FROM (
    SELECT pg_get_userbyid(member) AS member, pg_get_userbyid(roleid) AS granted_role,
      pg_get_userbyid(grantor) AS grantor, admin_option, inherit_option, set_option
    FROM pg_auth_members WHERE pg_get_userbyid(member) !~ '^pg_'
  ) x
  UNION ALL SELECT 'schema', to_jsonb(x) FROM (
    SELECT nspname AS schema, pg_get_userbyid(nspowner) AS owner, nspacl::text AS acl FROM ns
  ) x
  UNION ALL SELECT 'relation', to_jsonb(x) FROM (
    SELECT schema, relname AS name, relkind AS kind, pg_get_userbyid(relowner) AS owner,
      relacl::text AS acl, relrowsecurity AS rls, relforcerowsecurity AS force_rls, reloptions AS options,
      CASE WHEN relkind IN ('v','m') THEN pg_get_viewdef(oid) END AS definition FROM relations
  ) x
  UNION ALL SELECT 'column', to_jsonb(x) FROM (
    SELECT c.schema, c.relname AS relation, a.attname AS name, a.attnum AS position,
      format_type(a.atttypid,a.atttypmod) AS type, a.attnotnull AS required,
      a.attidentity AS identity, a.attgenerated AS generated, a.attacl::text AS acl,
      pg_get_expr(d.adbin,d.adrelid) AS default_expr FROM relations c
    JOIN pg_attribute a ON c.oid=a.attrelid LEFT JOIN pg_attrdef d ON d.adrelid=c.oid AND d.adnum=a.attnum
    WHERE a.attnum>0 AND NOT a.attisdropped AND c.relkind <> 'S'
  ) x
  UNION ALL SELECT 'constraint', to_jsonb(x) FROM (
    SELECT c.schema, c.relname AS relation, k.conname AS name, pg_get_constraintdef(k.oid) AS definition,
      k.convalidated AS validated FROM pg_constraint k JOIN relations c ON c.oid=k.conrelid
  ) x
  UNION ALL SELECT 'index', to_jsonb(x) FROM (
    SELECT c.schema, c.relname AS relation, pg_get_indexdef(i.indexrelid) AS definition, i.indisvalid AS valid
    FROM pg_index i JOIN relations c ON c.oid=i.indrelid
  ) x
  UNION ALL SELECT 'trigger', to_jsonb(x) FROM (
    SELECT c.schema, c.relname AS relation, pg_get_triggerdef(t.oid) AS definition, t.tgenabled AS enabled
    FROM pg_trigger t JOIN relations c ON c.oid=t.tgrelid WHERE NOT t.tgisinternal
  ) x
  UNION ALL SELECT 'policy', to_jsonb(p) FROM pg_policies p WHERE schemaname IN (SELECT nspname FROM ns)
  UNION ALL SELECT 'enum', to_jsonb(x) FROM (
    SELECT n.nspname AS schema,t.typname AS name,array_agg(e.enumlabel ORDER BY e.enumsortorder) AS labels
    FROM pg_enum e JOIN pg_type t ON t.oid=e.enumtypid JOIN ns n ON n.oid=t.typnamespace GROUP BY 1,2
  ) x
  UNION ALL SELECT 'routine', to_jsonb(x) FROM (
    SELECT n.nspname AS schema,p.proname AS name,pg_get_function_arguments(p.oid) AS arguments,
      pg_get_function_result(p.oid) AS result,pg_get_userbyid(p.proowner) AS owner,p.prosecdef AS definer,
      p.proconfig AS settings, p.proacl::text AS acl, md5(pg_get_functiondef(p.oid)) AS definition_md5,
      ARRAY(SELECT r FROM unnest(ARRAY['anon','authenticated','service_role']) r
            WHERE has_function_privilege(r,p.oid,'execute') ORDER BY r) AS executable_by
    FROM pg_proc p JOIN ns n ON n.oid=p.pronamespace WHERE p.prokind IN ('f','p')
  ) x
  UNION ALL SELECT 'default_acl', to_jsonb(x) FROM (
    SELECT n.nspname AS schema,pg_get_userbyid(d.defaclrole) AS owner,d.defaclobjtype AS kind,d.defaclacl::text AS acl
    FROM pg_default_acl d LEFT JOIN ns n ON n.oid=d.defaclnamespace WHERE n.oid IS NOT NULL OR d.defaclnamespace=0
  ) x
  UNION ALL SELECT 'event_trigger', to_jsonb(x) FROM (
    SELECT evtname AS name,evtevent AS event,evtfoid::regprocedure::text AS routine,evtenabled AS enabled,
      evttags AS tags,pg_get_userbyid(evtowner) AS owner FROM pg_event_trigger
  ) x
)
SELECT jsonb_build_array(kind,value)::text FROM entries ORDER BY kind COLLATE "C",value::text COLLATE "C";

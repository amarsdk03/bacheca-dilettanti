DO $check$
BEGIN
    IF (SELECT count(*) FROM pg_tables WHERE schemaname IN ('public', 'private')) <> 61
       OR (SELECT count(*) FROM pg_proc WHERE pronamespace IN ('public'::regnamespace, 'private'::regnamespace)) <> 248
       OR (SELECT count(*) FROM pg_policies WHERE schemaname IN ('public', 'private')) <> 62
       OR EXISTS (SELECT FROM pg_tables WHERE schemaname IN ('public', 'private') AND NOT rowsecurity)
       OR (SELECT count(*) FROM pg_trigger WHERE tgrelid = 'auth.users'::regclass
              AND NOT tgisinternal AND tgenabled = 'O' AND tgfoid IN
              (SELECT oid FROM pg_proc WHERE pronamespace = 'private'::regnamespace)) <> 3
       OR NOT EXISTS (SELECT FROM pg_event_trigger WHERE evtname = 'ensure_rls' AND evtenabled = 'O')
    THEN RAISE EXCEPTION 'Incomplete snapshot inventory'; END IF;

    IF (SELECT md5(prosrc) FROM pg_proc WHERE oid = 'private.admin_people_query_v1(jsonb,text)'::regprocedure)
           <> '7c8cf640c5473169edbf9b557a86943c'
       OR (SELECT md5(prosrc) FROM pg_proc WHERE oid = 'private.admin_people_read_v1(text,jsonb,uuid,text)'::regprocedure)
           <> '297b8b59093510d26928b184228dada4'
    THEN RAISE EXCEPTION 'Structural cut mismatch'; END IF;
END
$check$;

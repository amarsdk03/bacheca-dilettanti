DO $check$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_policies WHERE schemaname = 'storage' AND tablename = 'objects'
                   AND policyname = 'admin_profile_image_read')
       OR to_regclass('private.registration_profile_reminder') IS NULL
       OR to_regclass('private.publication_contact_default') IS NULL
       OR NOT EXISTS (SELECT FROM pg_attribute WHERE attrelid = 'private.manifestazioni_interesse'::regclass
                      AND attname = 'messaggio' AND NOT attisdropped)
       OR to_regclass('private.team_sponsors') IS NULL
       OR to_regclass('private.interessi_moderazione_idx') IS NULL
       OR has_function_privilege('anon', 'public.admin_decide_interest_v1(bigint,text,text)', 'EXECUTE')
       OR NOT has_function_privilege('authenticated', 'public.admin_decide_interest_v1(bigint,text,text)', 'EXECUTE')
    THEN RAISE EXCEPTION 'Upgrade catalog mismatch'; END IF;
END
$check$;

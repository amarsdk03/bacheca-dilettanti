-- One disposable transaction. Roles execute the reads, not the bootstrap user.
BEGIN;
INSERT INTO auth.users(id,email,email_confirmed_at)
SELECT ('b0500000-0000-4000-8000-00000000000' || n)::uuid, 'b05-' || n || '@example.test', now()
FROM generate_series(1,3) n;
INSERT INTO public.utente(auth_user_uuid, indirizzo_email, tipologia_utente)
SELECT id,email,CASE WHEN email='b05-3@example.test' THEN 'Admin' ELSE 'Utente' END FROM auth.users;
INSERT INTO private.admin_session_policy_v1(verified_at,unsupported_auth_settings) VALUES(now(), false);
INSERT INTO auth.sessions(id,user_id,created_at)
VALUES ('b0500000-0000-4000-8000-000000000009','b0500000-0000-4000-8000-000000000003',now()),
       ('b0500000-0000-4000-8000-000000000008','b0500000-0000-4000-8000-000000000002',now());
INSERT INTO public.annuncio(tipologia_annuncio,stato_annuncio,nascosto,privato)
VALUES ('annuncio_giocatore','pubblicato',false,false), ('annuncio_giocatore','pubblicato',false,true);

SET LOCAL ROLE anon;
DO $$ BEGIN
  BEGIN PERFORM auth_user_uuid FROM public.utente; RAISE EXCEPTION 'anon read users';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN PERFORM public.latest_regional_announcement_ids_v1(); RAISE EXCEPTION 'anon called server RPC';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
SET LOCAL ROLE service_role;
DO $$ BEGIN
  IF (SELECT count(*) FROM public.latest_regional_announcement_ids_v1()) <> 1
     OR EXISTS (SELECT FROM public.latest_regional_announcement_ids_v1() r JOIN public.annuncio a ON a.uuid=r.id WHERE a.privato)
  THEN RAISE EXCEPTION 'Public directory projection changed'; END IF;
END $$;
RESET ROLE;
SET LOCAL ROLE authenticated;
DO $$ DECLARE actor text; BEGIN
  FOREACH actor IN ARRAY ARRAY['b0500000-0000-4000-8000-000000000001','b0500000-0000-4000-8000-000000000002'] LOOP
    PERFORM set_config('request.jwt.claims', jsonb_build_object('role','authenticated','sub',actor)::text,true);
    IF (SELECT count(*) FROM public.utente) <> 1 OR NOT EXISTS (SELECT FROM public.utente WHERE auth_user_uuid=actor::uuid)
    THEN RAISE EXCEPTION 'Owner isolation changed'; END IF;
  END LOOP;
  PERFORM set_config('request.jwt.claims',jsonb_build_object('role','authenticated','sub',actor,
    'session_id','b0500000-0000-4000-8000-000000000008','exp',trunc(extract(epoch FROM now()))+1800)::text,true);
  BEGIN PERFORM public.admin_get_context_v1(); RAISE EXCEPTION 'Ordinary user accepted as Admin';
  EXCEPTION WHEN insufficient_privilege THEN IF SQLERRM <> 'ADMIN_ACCESS_DENIED' THEN RAISE; END IF; END;
  PERFORM set_config('request.jwt.claims',jsonb_build_object('role','authenticated','sub','b0500000-0000-4000-8000-000000000003',
    'session_id','b0500000-0000-4000-8000-000000000009','exp',trunc(extract(epoch FROM now()))+1800)::text,true);
  IF (SELECT auth_user_uuid FROM public.admin_get_context_v1()) IS DISTINCT FROM 'b0500000-0000-4000-8000-000000000003'::uuid
  THEN RAISE EXCEPTION 'Admin context missing'; END IF;
END $$;
RESET ROLE;
DELETE FROM auth.sessions;
SET LOCAL ROLE authenticated;
DO $$ BEGIN
  BEGIN PERFORM public.admin_get_context_v1(); RAISE EXCEPTION 'Revoked session accepted';
  EXCEPTION WHEN insufficient_privilege THEN IF SQLERRM <> 'ADMIN_ACCESS_DENIED' THEN RAISE; END IF; END;
END $$;
RESET ROLE;
DO $$ BEGIN
  IF EXISTS (SELECT FROM unnest(ARRAY['anon','authenticated','service_role']) r
    WHERE has_function_privilege(r,'public.admin_create_announcement_before_direct_v1(uuid,jsonb)','execute'))
  THEN RAISE EXCEPTION 'Unexpected API grant on internal routine'; END IF;
END $$;
ROLLBACK;

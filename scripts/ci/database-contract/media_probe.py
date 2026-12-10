"""Exercise B10 against the disposable cluster used to verify the generated contract."""
from concurrent.futures import ThreadPoolExecutor
from uuid import UUID


def verify(db):
    def uid(n):
        return str(UUID(int=n))

    auth, user, profile = (uid(i) for i in (101, 201, 301))
    db.sql(f"""
      INSERT INTO auth.users(id,email,email_confirmed_at) VALUES ('{auth}','photo@example.test',now());
      INSERT INTO public.utente(auth_user_uuid,utente_uuid,tipologia_utente,registrato_il)
        VALUES ('{auth}','{user}','Utente',now());
      INSERT INTO public.profilo(uuid,uuid_utente) VALUES ('{profile}','{user}');
    """)
    args = f"'{auth}','{profile}','main'"
    def reserve(n):
        return db.sql(f"SET ROLE service_role; SELECT public.reserve_profile_image_v1({args},'{uid(n)}');")

    def change(n, remove=False):
        return f"SELECT public.change_profile_image_v1({args},'{uid(n)}',{str(remove).lower()});"

    def state():
        return db.sql(f"""SELECT coalesce(p.link_foto_profilo,'empty'),coalesce(m.link_media,'empty'),coalesce(m.storage_path,'empty')
          FROM public.profilo p LEFT JOIN public.media_profilo m ON m.uuid_profilo=p.uuid AND m.sottoprofilo IS NULL
          WHERE p.uuid='{profile}'""").split("|")

    def resolve(n):
        return db.sql(f"SET ROLE service_role; SELECT public.resolve_profile_image_v1('{profile}','main','{uid(n)}');")

    def race(n, m, remove):
        # The holder waits for evidence that connection two is blocked on its transaction.
        signal = """DO $$ BEGIN WHILE NOT EXISTS (SELECT FROM pg_locks WHERE locktype='advisory'
          AND granted AND classid=0 AND objid=81010) LOOP PERFORM pg_sleep(.02); END LOOP; END $$;"""
        blocked = """DO $$ BEGIN WHILE NOT EXISTS (SELECT FROM pg_locks WHERE locktype='transactionid'
          AND NOT granted AND transactionid=pg_current_xact_id()::text::xid)
          LOOP PERFORM pg_sleep(.02); END LOOP; END $$;"""
        txn = "BEGIN; SET LOCAL statement_timeout='15s'; SET LOCAL ROLE service_role;"
        with ThreadPoolExecutor(max_workers=2) as pool:
            first = pool.submit(db.sql, txn + change(n) + "SELECT pg_advisory_xact_lock(81010);" + blocked + "COMMIT;")
            second = pool.submit(db.sql, txn + signal + change(m, remove) + "COMMIT;")
            first.result()
            second.result()

    db.sql(f"""
      SET ROLE service_role;
      DO $$ BEGIN
        BEGIN
          PERFORM public.reserve_profile_image_v1('{uid(102)}','{profile}','main','{uid(21)}');
          RAISE EXCEPTION 'Unexpected permission to change another profile';
        EXCEPTION WHEN insufficient_privilege THEN NULL; END;
        BEGIN
          PERFORM public.reserve_profile_image_v1('{auth}','{profile}','creators','{uid(22)}');
          RAISE EXCEPTION 'Suspended scope accepted';
        EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'PROFILE_TYPE_UNAVAILABLE' THEN RAISE; END IF; END;
      END $$;
    """)
    paths = {i: reserve(i) for i in (11, 12, 13, 14)}
    race(11, 12, False)
    link = f"/api/profili/immagine?id={profile}&type=main&v={uid(12)}"
    assert state() == [link, link, paths[12]]
    assert resolve(12) == "t"   # commit response lost
    db.sql("BEGIN;" + change(13) + "ROLLBACK;")
    assert state() == [link, link, paths[12]]
    assert resolve(13) == "f"
    cleanup = "SELECT path FROM public.cleanup_profile_images_v1() ORDER BY path;"
    assert db.sql(cleanup).splitlines() == [paths[11]]
    # Simulate the Storage service completing an upload after its caller timed out.
    db.sql(f"INSERT INTO storage.buckets(id,name) VALUES ('immagini_profili','immagini_profili');"
           f"INSERT INTO storage.objects(bucket_id,name) VALUES ('immagini_profili','{paths[13]}');")
    assert db.sql(cleanup).splitlines() == sorted([paths[11], paths[13]])
    race(14, 15, True)
    assert state() == ["empty"] * 3 and resolve(15) == "t"
    db.sql(change(12))  # replaying an already superseded operation must never restore its object
    assert state() == ["empty"] * 3
    for _ in range(2):
        db.sql("SELECT * FROM public.cleanup_profile_images_v1(ARRAY[" +
               ",".join("'" + path + "'" for path in paths.values()) + "]);")
        assert db.sql(cleanup) == ""

    # Removing a whole owned subprofile also retires its last photo, including a
    # subprofile hidden since the upload. Its sibling and the main slot survive.
    scoped_path = f"{profile}/arbitro/{uid(31)}.webp"
    db.sql(f"""
      INSERT INTO public.profilo_arbitro(uuid_profilo,nascosto) VALUES ('{profile}',true);
      INSERT INTO public.profilo_squadra(uuid_profilo,nascosto) VALUES ('{profile}',true);
      UPDATE public.media_profilo SET storage_path='{scoped_path}',link_media='fixture'
        WHERE uuid_profilo='{profile}' AND sottoprofilo='arbitro' AND formato_media='foto_profilo';
      SET ROLE service_role;
      SELECT public.delete_subprofile_with_image_v1('{auth}','{profile}','arbitro');
    """)
    assert state() == ["empty"] * 3 and db.sql(cleanup) == scoped_path
    assert db.sql(f"SELECT count(*) FROM public.profilo_squadra WHERE uuid_profilo='{profile}';") == "1"
    assert db.sql(f"SELECT count(*) FROM public.media_profilo WHERE uuid_profilo='{profile}' AND sottoprofilo='arbitro';") == "0"

    # A regional sibling uses the Web submission; Admin publication identifies the operator.
    group, submission, admin_group = uid(401), uid(501), uid(402)
    main, sibling, admin_ad, foreign = [uid(i) for i in range(601,605)]
    key = f"{auth}/{submission}/" + "a" * 64 + ".jpg"
    actor = uid(102)
    admin_key = f"{actor}/{uid(502)}/" + "b" * 64 + ".png"
    db.sql(f"""
      BEGIN;
      INSERT INTO private.regional_publication_context VALUES(txid_current(),'publish');
      INSERT INTO auth.users(id,email) VALUES ('{actor}','operator@example.test');
      INSERT INTO private.regional_publication(id,submission_id,owner_id) VALUES
        ('{group}','{submission}','{user}'),('{admin_group}',null,'{user}'),('{uid(403)}',null,'{user}');
      INSERT INTO public.annuncio(uuid,tipologia_annuncio,gruppo_pubblicazione,regione_pubblicazione) VALUES
        ('{main}','annuncio_giocatore','{group}','Lazio'),('{sibling}','annuncio_giocatore','{group}','Lombardia'),
        ('{admin_ad}','annuncio_giocatore','{admin_group}',null),('{foreign}','annuncio_giocatore','{uid(403)}',null);
      INSERT INTO public.localita_annuncio(uuid_annuncio,regione) VALUES ('{main}','Lazio'),('{sibling}','Lombardia');
      INSERT INTO private.announcement_submission(submission_id,announcement_id,utente_id,normalized_email,
        anonymous_at_publish,terms_version,privacy_version) VALUES ('{submission}','{main}','{user}','photo@example.test',false,'test','test');
      INSERT INTO private.regional_publication_item VALUES ('{group}','{main}','Lazio'),('{group}','{sibling}','Lombardia'),
        ('{admin_group}','{admin_ad}',null),('{uid(403)}','{foreign}',null);
      INSERT INTO private.admin_creation_submission_v1(actor_auth_uuid,submission_uuid,publication_uuid,payload_hash,source)
        VALUES ('{actor}','{uid(502)}','{admin_group}',repeat('b',64),'manual');
      INSERT INTO public.media_annuncio(uuid_annuncio,formato_media,link_media) VALUES
        ('{main}','image/jpeg','{key}'),('{sibling}','image/jpeg','{key}'),('{foreign}','image/jpeg','{key}'),
        ('{admin_ad}','image/png','{admin_key}');
      SET CONSTRAINTS ALL IMMEDIATE;
      DELETE FROM private.regional_publication_context WHERE transaction_id=txid_current();
      COMMIT;
    """)
    for item, path, mime, allowed in ((main,key,"jpeg","t"),(sibling,key,"jpeg","t"),(foreign,key,"jpeg","f"),
                                       (admin_ad,admin_key,"png","t"),(main,key,"png","f")):
        assert db.sql(f"SET ROLE service_role; SELECT public.announcement_image_bound_v1('{item}','{path}','image/{mime}');") == allowed
    assert db.sql("""SELECT bool_and(NOT has_function_privilege('authenticated',p.oid,'execute')
      AND NOT has_function_privilege('anon',p.oid,'execute') AND has_function_privilege('service_role',p.oid,'execute'))
      FROM pg_proc p WHERE p.pronamespace='public'::regnamespace AND p.proname IN
      ('reserve_profile_image_v1','change_profile_image_v1','resolve_profile_image_v1','cleanup_profile_images_v1',
       'delete_subprofile_with_image_v1','announcement_image_bound_v1');""") == "t"
    print("B10 passed: concurrent saves and removal, rollback, recovery, cleanup, publication bindings and grants.")

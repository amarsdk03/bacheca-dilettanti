"""B11 quota, report and privilege checks on the second disposable database."""
from concurrent.futures import ThreadPoolExecutor
from json import loads
from uuid import UUID


def verify(db):
    digest = "a" * 64
    def otp(op, subject=digest):
        return loads(db.sql(f"SET ROLE service_role; SELECT public.consume_otp_attempt_v1('{op}','{subject}');"))

    assert otp("registration_send")["status"] == "allowed"
    assert otp("registration_send")["limit"] == "cooldown"
    for _ in range(4):
        db.sql("UPDATE private.abuse_attempt SET attempted_at=attempted_at-interval '61 seconds' WHERE operation='registration_send';")
        assert otp("registration_send")["status"] == "allowed"
    assert otp("registration_send")["limit"] == "window"
    for _ in range(9):
        assert otp("otp_verify")["status"] == "allowed"
    with ThreadPoolExecutor(max_workers=2) as pool:
        result = list(pool.map(lambda _: otp("otp_verify")["status"], range(2)))
    assert sorted(result) == ["allowed", "rate_limited"]
    db.sql("UPDATE private.abuse_attempt SET attempted_at=attempted_at-interval '2 days', expires_at=now()-interval '1 second';")
    assert otp("registration_send")["status"] == "allowed"
    assert otp("otp_verify")["status"] == "allowed"
    assert db.sql("SELECT count(*) FROM private.abuse_attempt") == "2"

    # Synthetic profiles are valid public report targets. Use different cookies
    # to exercise the network quota independently of the existing cookie policy.
    targets = []
    for i in range(6):
        auth, user, profile = (str(UUID(int=offset+i)) for offset in (8200,8300,8400))
        db.sql(f"INSERT INTO auth.users(id,email,email_confirmed_at) VALUES ('{auth}','b11-{i}@example.test',now());"
               f"INSERT INTO public.utente(auth_user_uuid,utente_uuid,tipologia_utente,registrato_il) VALUES ('{auth}','{user}','Utente',now());"
               f"INSERT INTO public.profilo(uuid,uuid_utente) VALUES ('{profile}','{user}');")
        targets.append(profile)

    today, yesterday, tomorrow = ("d"*64, "e"*64, "f"*64)
    def report(target, cookie=1, current=today, previous=yesterday, rollback=False):
        query = (f"SELECT public.submit_anonymous_report_v2('profilo','{target}','{cookie:064x}',null,'{current}','{previous}');")
        if rollback:
            return db.sql("BEGIN; SET LOCAL ROLE service_role;" + query + "ROLLBACK;")
        return loads(db.sql("SET ROLE service_role;" + query))["status"]

    assert report(str(UUID(int=9001))) == "invalid_target"
    report(targets[0],rollback=True)
    assert report(targets[0]) == "success"
    assert report(targets[0],2,tomorrow,today) == "rate_limited"
    for target in targets[1:4]:
        assert report(target) == "success"
    with ThreadPoolExecutor(max_workers=2) as pool:
        results = list(pool.map(report,targets[4:]))
    assert sorted(results) == ["rate_limited","success"]
    assert db.sql("SELECT count(*) FROM private.abuse_attempt WHERE operation='report'") == "5"
    db.sql("UPDATE private.abuse_attempt SET attempted_at=now()-interval '25 hours',expires_at=now()-interval '1 hour' WHERE operation='report';")
    assert report(targets[0],2) == "success"

    for fn in ["public.consume_otp_attempt_v1(text,text)", "public.submit_anonymous_report_v2(text,uuid,text,text,text,text)"]:
        assert db.sql(f"SELECT has_function_privilege('service_role','{fn}','EXECUTE') AND NOT has_function_privilege('anon','{fn}','EXECUTE') AND NOT has_function_privilege('authenticated','{fn}','EXECUTE');") == "t"
    print("B11 passed: rolling quotas, concurrency, rollback, expiry, midnight overlap and grants.")

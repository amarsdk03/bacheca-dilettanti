"""Exercise B08 moderation with two sessions of a disposable loopback PostgreSQL 17."""

import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import runpy
import tempfile


bootstrap = runpy.run_path(str(Path(__file__).with_name("verify-db-bootstrap.py")))
require = bootstrap["require"]


def fixture_uuid(group, index):
    return f"{group}0000000-0000-4000-8000-{index:012d}"


def seed(db):
    # Users 1 and 2 own the profiles; users 3 and 4 moderate from separate sessions.
    for i in range(1, 5):
        auth, user = fixture_uuid(1, i), fixture_uuid(2, i)
        db.sql(f"""
          INSERT INTO auth.users(id,email,email_confirmed_at) VALUES ('{auth}','user{i}@example.test',now());
          INSERT INTO public.utente(auth_user_uuid,utente_uuid,tipologia_utente)
          VALUES ('{auth}','{user}','{"Admin" if i >= 3 else "Utente"}');
        """)
        if i >= 3:
            db.sql(f"INSERT INTO auth.sessions(id,user_id,created_at) VALUES ('{fixture_uuid(3,i)}','{auth}',now());")
        else:
            db.sql(f"INSERT INTO public.profilo(uuid,uuid_utente) VALUES ('{fixture_uuid(4,i)}','{user}');")
    db.sql("INSERT INTO private.admin_session_policy_v1(verified_at,unsupported_auth_settings) VALUES(now(),false);")


def admin_session(i):
    return f"""
      BEGIN;
      SET LOCAL statement_timeout = '20s';
      SET LOCAL ROLE authenticated;
      SET LOCAL request.jwt.claims =
        '{{"role":"authenticated","sub":"{fixture_uuid(1,i)}","session_id":"{fixture_uuid(3,i)}","exp":4102444800}}';
    """


def wait_for(predicate):
    # Bound both rendezvous; the losing UPDATE must really reach the row lock.
    return f"""
      DO $$ DECLARE deadline timestamptz := clock_timestamp() + interval '12 seconds';
      BEGIN
        WHILE NOT EXISTS ({predicate}) LOOP
          IF clock_timestamp() > deadline THEN RAISE EXCEPTION 'lock rendezvous timeout'; END IF;
          PERFORM pg_sleep(0.02);
        END LOOP;
      END $$;
    """


def race(db, first_status, second_status):
    interest = db.sql(f"""
      INSERT INTO private.manifestazioni_interesse(uuid_utente_mittente,uuid_profilo_mittente,
        sottoprofilo_mittente,id_sottoprofilo_mittente,uuid_utente_destinatario,uuid_profilo_destinatario,
        sottoprofilo_destinatario,email,conferma_titolarita,consenso_condivisione,versione_consensi)
      VALUES ('{fixture_uuid(2,1)}','{fixture_uuid(4,1)}','giocatore',1,'{fixture_uuid(2,2)}',
        '{fixture_uuid(4,2)}','squadra','fixture@example.test',true,true,'2026-10-05-v1') RETURNING id;
    """)
    require(interest.isdecimal(), "Missing fixture interest")

    def decide(status):
        reason = "NULL" if status == "approved" else "'Motivo fixture'"
        return f"SELECT public.admin_decide_interest_v1({interest},'{status}',{reason});"

    state = f"""SELECT stato_moderazione, decisa_da, decisa_il, motivo_rifiuto,
         (SELECT count(*) FROM private.notifiche WHERE interesse_id={interest})
         FROM private.manifestazioni_interesse WHERE id={interest};"""
    first = (admin_session(3) + decide(first_status) + "RESET ROLE;" + state
             + "SELECT pg_advisory_xact_lock(81008);"
             + wait_for("SELECT FROM pg_locks WHERE locktype='transactionid' AND NOT granted "
                        "AND transactionid=pg_current_xact_id()::text::xid") + "COMMIT;")
    second = (admin_session(4) + wait_for("SELECT FROM pg_locks WHERE locktype='advisory' AND granted "
                                         "AND classid=0 AND objid=81008 AND objsubid=1")
              + decide(second_status) + "COMMIT;")
    with ThreadPoolExecutor(max_workers=2) as pool:
        winner = pool.submit(db.sql, first)
        waiter = pool.submit(db.sql, second)
        first_result = winner.result().splitlines()
        second_result = waiter.result()
    require(first_result[0] == "ok", "First decision failed")
    require(second_result == ("ok" if first_status == second_status else "conflict"), "Unexpected waiting decision")
    require(db.sql(state) == first_result[1], "Retry or conflict changed the first decision or its delivery")
    status, actor, instant, reason, notifications = first_result[1].split("|")
    require(status == first_status and actor == fixture_uuid(1, 3) and instant, "Incorrect decision audit")
    require((reason, notifications) == (("", "1") if status == "approved" else ("Motivo fixture", "0")),
            "Incorrect reason or notification count")
    print(f"{first_status} / {second_status}: ok / {second_result}, notifications={notifications}", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pg-bin", required=True, type=Path)
    args = parser.parse_args()
    baseline, migrations = bootstrap["inputs"]()
    with tempfile.TemporaryDirectory(prefix="bacheca-b08-pg-") as directory:
        db = bootstrap["Cluster"](Path(directory), args.pg_bin.resolve())
        with db.running():
            db.sql("BEGIN;\n" + baseline + "\nCOMMIT;")
            for _, _, transaction in migrations:
                db.sql(transaction + "\nCOMMIT;")
            seed(db)
            for first, second in [("approved", "approved"), ("approved", "rejected"), ("rejected", "approved")]:
                race(db, first, second)


if __name__ == "__main__":
    main()

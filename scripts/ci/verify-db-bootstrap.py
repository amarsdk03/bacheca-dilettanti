"""Rehearse the B04 schema and upgrade on two fresh, private PostgreSQL 17 clusters."""

import argparse
from contextlib import contextmanager
import hashlib
import json
import os
from pathlib import Path
import re
import secrets
import socket
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / "supabase/bootstrap/b04"
MIGRATIONS = ROOT / "supabase/migrations"
ROLES, PLATFORM, APPLICATION = "roles.sql", "platform.sql", "application.sql"


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def verified_file(path, expected):
    data = path.read_bytes().replace(b"\r\n", b"\n")
    require(digest(data) == expected, f"Checksum mismatch: {path.name}")
    return data.decode("utf-8")


def inputs():
    manifest = json.loads((BASE / "manifest.json").read_text(encoding="utf-8"))
    cut, target = manifest["source"]["structuralCut"], manifest["target"]
    files = sorted(p.name for p in MIGRATIONS.glob("*.sql") if cut < p.name[:14] <= target)
    require(files == sorted(manifest["migrations"]) and files and files[-1][:14] == target, "Unexpected migration range")
    require(len({name[:14] for name in files}) == len(files), "Duplicate migration version")
    baseline = "\n".join(verified_file(BASE / name, manifest["artifacts"][name])
                         for name in (ROLES, PLATFORM, APPLICATION))
    migrations = []
    for name in files:
        checksum = manifest["migrations"][name]
        sql = verified_file(MIGRATIONS / name, checksum).strip()
        require(re.fullmatch(r"\d{14}_[a-z0-9_]+\.sql", name), "Unexpected migration filename")
        require(sql.lower().startswith("begin;") and sql.lower().endswith("commit;")
                and len(re.findall(r"(?im)^\s*commit\s*;", sql)) == 1, f"Unexpected transaction: {name}")
        migrations.append((name[:14], checksum, sql[:-len("commit;")]))
    return baseline, migrations


class Cluster:
    def __init__(self, directory, bindir):
        self.directory = directory
        self.bindir = bindir
        self.identity = "b04_" + secrets.token_hex(12)
        with socket.socket() as sock:
            sock.bind(("127.0.0.1", 0))
            self.port = sock.getsockname()[1]
        self.env = {k: os.environ[k] for k in ("SystemRoot", "WINDIR", "ComSpec") if k in os.environ}
        self.env.update(PATH=str(bindir) + os.pathsep + os.defpath, LC_ALL="C", TZ="UTC",
                        HOME=str(directory), APPDATA=str(directory), TEMP=str(directory),
                        TMP=str(directory), PGCLIENTENCODING="UTF8")
        self.password = secrets.token_hex(32)
        self.connection = ["-h", "127.0.0.1", "-p", str(self.port), "-U", "postgres", "-d", "postgres", "-w"]

    def run(self, tool, args, stdin="", client=False):
        binary = self.bindir / (tool + (".exe" if os.name == "nt" else ""))
        env = self.env | ({"PGPASSWORD": self.password} if client else {})
        result = subprocess.run([binary, *args], input=stdin.encode(), capture_output=True,
                                cwd=self.directory, env=env, timeout=100, check=False)
        if result.returncode:
            detail = result.stderr.decode("utf-8", "replace").strip()
            raise RuntimeError(f"{tool} exited {result.returncode}: {detail[:1400]}")
        return result.stdout.decode("utf-8", "replace").replace("\r\n", "\n").strip()

    def sql(self, sql, identity=None):
        token = self.identity if identity is None else identity
        require(re.fullmatch(r"b04_[a-f0-9]{24}", token), "Invalid cluster identity")
        # Check in the same authenticated session before every write.
        guard = f"""DO $$ BEGIN
          IF current_setting('cluster_name') <> '{token}' OR inet_server_addr() <> '127.0.0.1'
             OR inet_server_port() <> {self.port} OR current_database() <> 'postgres'
             OR current_setting('server_version_num')::int / 10000 <> 17 THEN
            RAISE EXCEPTION 'B04 target mismatch';
          END IF; END $$;"""
        return self.run("psql", [*self.connection, "-XqAt", "-v", "ON_ERROR_STOP=1", "-f", "-"],
                        guard + "\n" + sql, client=True)

    def fingerprint(self):
        ddl = self.run("pg_dump", [*self.connection, "--schema-only"], client=True)
        ddl = re.sub(r"(?m)^\\(un)?restrict \w+$", "", ddl)
        return digest(ddl.encode())

    @contextmanager
    def running(self):
        require(re.search(r"\b17\.", self.run("postgres", ["--version"])), "PostgreSQL 17 required")
        password_file = self.directory / "init-password"
        password_file.write_text(self.password, encoding="ascii")
        data = str(self.directory / "data")
        self.run("initdb", ["-D", data, "-U", "postgres", "--no-locale", "-E", "UTF8",
                            "--auth=scram-sha-256", "--pwfile", str(password_file)])
        password_file.unlink()
        config = Path(data) / "postgresql.conf"
        with config.open("a", encoding="ascii") as output:
            output.write(f"\nlisten_addresses = '127.0.0.1'\nport = {self.port}\n"
                         f"unix_socket_directories = ''\ncluster_name = '{self.identity}'\n")
        try:
            # On Windows the postmaster can inherit pg_ctl's pipes and keep communicate() open.
            ctl = self.bindir / ("pg_ctl.exe" if os.name == "nt" else "pg_ctl")
            with (self.directory / "startup.log").open("wb") as log:
                status = subprocess.run([ctl, "-D", data, "-l", str(self.directory / "postgres.log"), "-w", "start"],
                                        env=self.env, cwd=self.directory, stdin=subprocess.DEVNULL,
                                        stdout=log, stderr=subprocess.STDOUT, timeout=90, check=False)
            if status.returncode:
                raise RuntimeError((self.directory / "startup.log").read_text(errors="replace")[:600])
            yield
        finally:
            if (Path(data) / "postmaster.pid").exists():
                self.run("pg_ctl", ["-D", data, "-w", "-m", "fast", "stop"])


def expect_failure(callback, reason):
    try:
        callback()
    except RuntimeError as err:
        if reason in str(err):
            return
        raise
    raise RuntimeError(f"Expected failure: {reason}")


def ledger(db):
    return db.sql("SELECT version || ':' || checksum FROM b04_test.receipt ORDER BY version;").splitlines()


def replay(db, migrations, interrupt=None):
    receipts = ledger(db)
    expected = [version + ":" + checksum for version, checksum, _ in migrations]
    require(receipts == expected[:len(receipts)], "Ledger is not a verified prefix")
    for version, checksum, transaction in migrations[len(receipts):]:
        marker = "DO $$ BEGIN RAISE EXCEPTION 'B04 simulated interruption'; END $$;" if version == interrupt else ""
        try:
            db.sql(f"{transaction}\n{marker}\nINSERT INTO b04_test.receipt VALUES ('{version}', '{checksum}');\nCOMMIT;")
        except RuntimeError as err:
            raise RuntimeError(f"Migration {version}: {err}") from err
    require(ledger(db) == expected, "Incomplete replay ledger")


def verify_rows(db, upgraded):
    # Inspect every ordinary/partitioned relation; only the sponsor bucket is seeded by the upgrade.
    result = db.sql(r"""SELECT format('SELECT %L WHERE EXISTS (SELECT FROM %I.%I);',
        schemaname || '.' || tablename, schemaname, tablename)
        FROM pg_tables WHERE schemaname IN ('auth','storage','public','private')
        ORDER BY schemaname, tablename
        \gexec
    """)
    expected = "private.directory_catalog_v1\nprivate.profile_directory_labels_v1\nstorage.buckets" if upgraded else ""
    require(result == expected, "Unexpected nonempty tables: " + result)
    if upgraded:
        require(db.sql("""SELECT count(*) = 1 AND bool_and(id = 'immagini_sponsor' AND public IS FALSE
            AND file_size_limit = 5242880 AND allowed_mime_types = ARRAY['image/png','image/jpeg','image/webp'])
            FROM storage.buckets;""") == "t", "Unexpected synthetic bucket configuration")


def exercise(db, baseline, migrations, interrupted):
    expect_failure(lambda: db.sql("CREATE SCHEMA wrong_target;", "b04_" + "0" * 24), "B04 target mismatch")
    require(db.sql("SELECT to_regnamespace('wrong_target') IS NULL;") == "t", "Target guard wrote to database")
    db.sql("BEGIN;\n" + baseline + "\nCOMMIT;")
    verify_rows(db, upgraded=False)
    db.sql((BASE / "verify-cut.sql").read_text(encoding="utf-8"))
    db.sql("CREATE SCHEMA b04_test; CREATE TABLE b04_test.receipt(version text PRIMARY KEY, checksum text NOT NULL);")
    before = db.fingerprint()
    if interrupted:
        replay(db, migrations[:2])
        prefix = db.fingerprint()
        expect_failure(lambda: replay(db, migrations, interrupt=migrations[2][0]), "B04 simulated interruption")
        require(db.fingerprint() == prefix and len(ledger(db)) == 2, "Interrupted migration left changes")
        # Exercise the actual upgrade with pre-existing Web/Admin receipts in a rolled-back transaction.
        index = next(i for i, migration in enumerate(migrations) if migration[0] == "20261205125951")
        replay(db, migrations[:index])
        probe = (ROOT / "scripts/ci/database-contract/staff-publication.sql").read_text(encoding="utf8")
        db.sql(probe.replace("-- Apply B12 here.", migrations[index][2].removeprefix("begin;")))
        print("B12 passed: Staff publication and receipt recovery through both writers.", flush=True)
    replay(db, migrations)
    verify_rows(db, upgraded=True)
    db.sql((BASE / "verify-upgrade.sql").read_text(encoding="utf-8"))
    db.sql((ROOT / "scripts/ci/database-contract/announcement-directory.sql").read_text(encoding="utf-8"))
    db.sql((ROOT / "scripts/ci/database-contract/profile-directory.sql").read_text(encoding="utf-8"))
    after = db.fingerprint()
    replay(db, migrations)
    require(after == db.fingerprint(), "Retry changed final catalog")
    return before, after


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pg-bin", type=Path, required=True, help="directory containing PostgreSQL 17 binaries")
    parser.add_argument("--supabase-cli", type=Path, help="run B05 with the pinned Supabase CLI binary")
    parser.add_argument("--update-contract", action="store_true", help="write the verified B05 artifacts")
    args = parser.parse_args()
    if args.update_contract and not args.supabase_cli:
        parser.error("--update-contract needs --supabase-cli")
    if args.supabase_cli:
        import importlib.util
        spec = importlib.util.spec_from_file_location("database_contract", Path(__file__).with_name("database_contract.py"))
        contract = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(contract)
    contracts = []
    baseline, migrations = inputs()
    if args.supabase_cli:
        pending = sorted(p.name for p in MIGRATIONS.glob("*.sql") if p.name[:14] > migrations[-1][0])
        require(not pending, "Contract replay does not cover migrations: " + ", ".join(pending))
    results = []
    for number in (1, 2):
        with tempfile.TemporaryDirectory(prefix="bacheca-b04-") as work:
            directory = Path(work).resolve()
            require(directory.parent == Path(tempfile.gettempdir()).resolve(), "Unexpected temporary directory")
            db = Cluster(directory, args.pg_bin.resolve())
            print(f"Cluster {number}: {db.run('postgres', ['--version'])}", flush=True)
            tampered = directory / "checksum-test"
            tampered.write_bytes(b"synthetic change")
            expect_failure(lambda: verified_file(tampered, digest(b"original")), "Checksum mismatch")
            with db.running():
                results.append(exercise(db, baseline, migrations, interrupted=number == 2))
                print(f"Cut {results[-1][0]} / target {results[-1][1]}", flush=True)
                if args.supabase_cli:
                    contracts.append(contract.verify(db, args.supabase_cli.resolve(), probe=number == 2))
    require(results[0] == results[1], "Different catalogs across independent clusters")
    print(f"B04 passed: identical catalogs, {len(migrations)} receipts, rollback/resume and negative controls.")
    if contracts:
        contract.finish(contracts, args.update_contract)


if __name__ == "__main__":
    main()

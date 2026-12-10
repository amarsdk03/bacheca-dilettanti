"""Verify B05 artifacts on the already upgraded B04 clusters."""
import json
import runpy
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CHECKS = Path(__file__).with_name("database-contract")
PACKAGE = ROOT / "packages/database"
TYPES = PACKAGE / "src/database.generated.ts"
CATALOG = PACKAGE / "catalog.generated.jsonl"


def generate(db, cli):
    env = db.env | {"SUPABASE_HOME": str(db.directory), "USERPROFILE": str(db.directory),
                    "DO_NOT_TRACK": "1", "SUPABASE_TELEMETRY_DISABLED": "1"}
    version = subprocess.check_output([cli, "--version"], env=env, cwd=db.directory, timeout=20)
    if version.strip() != b"3.4.0":
        raise RuntimeError("Expected Supabase CLI 3.4.0")
    uri = f"postgresql://postgres:{db.password}@127.0.0.1:{db.port}/postgres?sslmode=disable"
    result = subprocess.run([cli, "gen", "types", "--lang=typescript", "--schema", "public", "--remote=" + uri],
                            cwd=db.directory, env=env, capture_output=True, timeout=60)
    if result.returncode:
        raise RuntimeError("Local Supabase type generation failed")
    source = result.stdout.decode("utf8").replace("\r\n", "\n").strip() + "\n"
    parser = """const ts=require('typescript'), fs=require('node:fs');
    const src=ts.createSourceFile('db.ts',fs.readFileSync(0,'utf8'),ts.ScriptTarget.Latest,true);
    if(src.parseDiagnostics.length || !src.statements.some(x=>ts.isTypeAliasDeclaration(x) && x.name.text==='Database')) process.exit(1);"""
    subprocess.run([shutil.which("node"), "-e", parser], input=source.encode(), env=env,
                   cwd=ROOT, timeout=30, check=True)
    return source


def catalog(db):
    lines = db.sql((CHECKS / "catalog.sql").read_text(encoding="utf8")).splitlines()
    # JSON serialization also normalizes the ordering of object keys across clients.
    return "".join(json.dumps(json.loads(line), sort_keys=True, ensure_ascii=False) + "\n" for line in lines)


def verify(db, cli, probe):
    artifacts = (generate(db, cli), catalog(db))
    db.sql((CHECKS / "permissions.sql").read_text(encoding="utf8"))
    if probe:
        runpy.run_path(str(CHECKS / "media_probe.py"))["verify"](db)
        runpy.run_path(str(CHECKS / "abuse_probe.py"))["verify"](db)
        db.sql("GRANT EXECUTE ON FUNCTION public.admin_create_announcement_before_direct_v1(uuid,jsonb) TO anon;")
        if catalog(db) == artifacts[1] or generate(db, cli) != artifacts[0]:
            raise RuntimeError("Privilege-only drift probe failed")
        db.sql("ALTER TABLE public.utente ADD COLUMN b05_drift_probe boolean;")
        if generate(db, cli) == artifacts[0]:
            raise RuntimeError("Column drift probe failed")
    return artifacts


def finish(results, update):
    if results[0] != results[1]:
        raise RuntimeError("Generated artifacts differ across independent clusters")
    for path, content in zip((TYPES, CATALOG), results[0]):
        if update:
            path.write_bytes(content.encode("utf8"))
        elif not path.exists() or path.read_text(encoding="utf8") != content:
            raise RuntimeError(f"Database drift: {path.name}")
    print("B05 passed: types, catalog, role matrix and drift probes.")

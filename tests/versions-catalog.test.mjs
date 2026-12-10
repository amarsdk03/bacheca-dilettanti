import assert from "node:assert/strict";
import {test} from "node:test";
import {mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {adminServerLoader} from "./helpers/admin-server-loader.mjs";
import {compareVersions, consolidate, readSources, releaseNotes, validateCatalog} from "../scripts/versions.mjs";

const example = {id: "correzione-annunci", category: "Annunci", type: "correzione", scope: "backend", text: "La ricerca conserva i filtri."};
const sha = "a".repeat(40);
const attest = (version, date) => ({version, confirmedAt: `2026-12-${date}T10:00:00Z`, revision: sha, confirmedBy: "Responsabile Web"});

test("the packaged Admin catalog matches the sources and keeps historical push dates distinct", () => {
  const catalog = validateCatalog(readSources());
  const embedded = JSON.parse(readFileSync(new URL("../apps/admin/src/features/versions/catalog.generated.json", import.meta.url)));
  assert.deepEqual(embedded, catalog);
  assert.deepEqual(catalog.releases.filter(({version}) => ["1.0.0", "0.8.0"].includes(version))
    .map(({version,pushDate,releaseDate}) => [version,pushDate,releaseDate]), [
    ["1.0.0","2026-11-16",null], ["0.8.0","2026-09-17",null],
  ]);
  assert.match(releaseNotes(catalog, "1.0.0"), /Push del 2026-11-16\n\nData di rilascio sconosciuta/);
  assert.throws(() => releaseNotes(catalog, "9.0.0"), /sconosciuta/);
});

test("SemVer compares numeric precedence, prereleases and ignores build metadata", () => {
  assert(compareVersions("10.0.0", "2.0.0") > 0);
  assert(compareVersions("3.0.0", "3.0.0-rc.11") > 0);
  assert(compareVersions("3.0.0-rc.11", "3.0.0-rc.2") > 0);
  assert(compareVersions("3.0.0-2", "3.0.0-rc") < 0);
  assert.equal(compareVersions("1.0.0+a", "1.0.0+b"), 0);
  for (const version of ["01.1.0", "1.0.0-rc.01", "v1.0.0", "1.0.0+"]) {
    const data = readSources();
    data.releases[0].version = version;
    assert.throws(() => validateCatalog(data), /pattern/);
  }
  const data = readSources();
  assert.throws(() => validateCatalog({...data, releases: data.releases.toReversed()}), /Ordine SemVer/);
  data.releases[0].pushDate = "2026-02-31";
  assert.throws(() => validateCatalog(data), /Data non valida/);
});

test("validation rejects duplicate IDs across the history and duplicate phrases within a release", () => {
  const data = readSources();
  data.unreleased = [{...example, id: data.releases[0].changes[0].id}];
  assert.throws(() => validateCatalog(data), /ID duplicato/);
  data.unreleased = [example, {...example, id: "duplicata", text: example.text.toUpperCase()}];
  assert.throws(() => validateCatalog(data), /Frase duplicata/);
});

test("unattested deploy stays unknown and a confirmed rollback supersedes the newer release", () => {
  const data = readSources();
  assert.equal(validateCatalog({...data, deployments: []}).latestDeployment, null);
  const deployments = [attest("1.0.0", "04"), attest("0.8.0", "05")];
  assert.deepEqual(validateCatalog({...data, deployments}).latestDeployment, deployments[1]);
  assert.throws(() => validateCatalog({...data, deployments: deployments.toReversed()}), /cronologico/);
  assert.throws(() => validateCatalog({...data, deployments: [attest("9.0.0", "06")]}), /sconosciuta/);
});

test("consolidation consumes fragments once and supports retry after partial cleanup", t => {
  const dir = mkdtempSync(join(tmpdir(), "bacheca-versions-"));
  t.after(() => rmSync(dir, {recursive: true, force: true}));
  mkdirSync(join(dir, "releases"));
  mkdirSync(join(dir, "unreleased"));
  writeFileSync(join(dir, "web-deployments.json"), "[]");
  const file = join(dir, "unreleased", example.id + ".json");
  writeFileSync(file, JSON.stringify(example));
  assert.match(releaseNotes(validateCatalog(readSources(dir))), /In preparazione[\s\S]*La ricerca conserva i filtri/);
  consolidate(dir, "2.0.0");
  const after = validateCatalog(readSources(dir));
  assert.deepEqual(after.unreleased, []);
  assert.deepEqual(after.releases[0].changes, [example]);
  writeFileSync(file, JSON.stringify(example));
  consolidate(dir, "2.0.0");
  assert.deepEqual(validateCatalog(readSources(dir)), after);
  assert.throws(() => consolidate(dir, "2.1.0"), /fewer than 1/);
});

test("search, scope and type combine across category, version and accent-insensitive text", () => {
  const {filterChanges, groupChanges} = adminServerLoader()("apps/admin/src/features/versions/catalog-view.ts");
  const both = {...example, id: "entrambi", scope: "entrambi", text: "La visibilità migliora."};
  const frontend = {...example, id: "interfaccia", scope: "frontend", category: "Notifiche", type: "modifica"};
  const changes = [example, both, frontend];
  assert.deepEqual(filterChanges(changes, "VISIBILITA 1.0.0", "frontend", "correzione", "1.0.0"), [both]);
  assert.deepEqual(filterChanges(changes, "", "backend", "correzione"), [example, both]);
  assert.deepEqual(filterChanges(changes, "", "entrambi", ""), [both]);
  assert.deepEqual(filterChanges(changes, "notifiche", "backend", ""), []);
  assert.deepEqual([...groupChanges(changes).keys()], ["Annunci", "Notifiche"]);
});

import {closeSync, openSync, readFileSync, readdirSync, writeFileSync, unlinkSync} from "node:fs";
import {join, resolve} from "node:path";
import {fileURLToPath, pathToFileURL} from "node:url";
import Ajv from "ajv";

const root = fileURLToPath(new URL("../versions/", import.meta.url));
const read = path => JSON.parse(readFileSync(path, "utf8"));
const json = value => JSON.stringify(value, null, 2) + "\n";
const schema = read(join(root, "schema.json"));
const ajv = new Ajv({schemas: [{...schema, $id: "versions"}]});
const validators = Object.fromEntries(Object.keys(schema.definitions).map(name => [
  name, ajv.compile({$ref: `versions#/definitions/${name}`}),
]));

function assertSchema(name, value, source) {
  const validate = validators[name];
  if (!validate(value)) throw new Error(`${source}: ${ajv.errorsText(validate.errors)}`);
}

function validateDate(value) {
  if (value === null) return;
  const utc = value.length === 10 ? `${value}T00:00:00Z` : value;
  const parsed = new Date(utc);
  if (!Number.isFinite(parsed.valueOf()) || parsed.toISOString().replace(".000Z", "Z") !== utc) {
    throw new Error(`Data non valida: ${value}`);
  }
}

export function compareVersions(left, right) {
  const parts = version => version.split("+")[0].match(/^(\d+)\.(\d+)\.(\d+)(?:-(.+))?$/).slice(1);
  const [a, b] = [parts(left), parts(right)];
  for (let index = 0; index < 3; index++) {
    if (a[index] !== b[index]) return BigInt(a[index]) < BigInt(b[index]) ? -1 : 1;
  }
  if (!a[3] || !b[3]) return Number(!a[3]) - Number(!b[3]);
  const [preA, preB] = [a[3].split("."), b[3].split(".")];
  for (let index = 0; index < Math.min(preA.length, preB.length); index++) {
    const [x, y] = [preA[index], preB[index]];
    if (x === y) continue;
    const [numericX, numericY] = [/^\d+$/.test(x), /^\d+$/.test(y)];
    if (numericX && numericY) return BigInt(x) < BigInt(y) ? -1 : 1;
    if (numericX !== numericY) return numericX ? -1 : 1;
    return x < y ? -1 : 1;
  }
  return preA.length - preB.length;
}

export function validateCatalog({releases, unreleased, deployments}) {
  const ids = new Set();
  function validateChanges(changes) {
    const phrases = new Set();
    for (const change of changes) {
      assertSchema("change", change, change?.id ?? "Modifica");
      if (ids.has(change.id)) throw new Error(`ID duplicato: ${change.id}`);
      const phrase = change.text.normalize("NFC").toLowerCase().replace(/\s+/g, " ").replace(/[.!?]+$/, "");
      if (/[.!?]\s+\p{Lu}/u.test(change.text)) throw new Error(`Usare una sola frase: ${change.id}`);
      if (phrases.has(phrase)) throw new Error(`Frase duplicata: ${change.id}`);
      ids.add(change.id);
      phrases.add(phrase);
    }
  }
  for (const [index, release] of releases.entries()) {
    assertSchema("release", release, release?.version ?? "Release");
    if (index && compareVersions(releases[index - 1].version, release.version) <= 0) {
      throw new Error(`Ordine SemVer o precedenza duplicata: ${release.version}`);
    }
    validateDate(release.pushDate);
    validateDate(release.releaseDate);
    validateChanges(release.changes);
  }
  validateChanges(unreleased);
  assertSchema("deployments", deployments, "Registro deploy Web");
  for (const [index, deployment] of deployments.entries()) {
    validateDate(deployment.confirmedAt);
    if (!releases.some(({version}) => version === deployment.version)) throw new Error(`Release Web sconosciuta: ${deployment.version}`);
    if (index && deployments[index - 1].confirmedAt >= deployment.confirmedAt) throw new Error("Conferme Web fuori ordine cronologico");
  }
  return {releases, unreleased, latestDeployment: deployments.at(-1) ?? null};
}

function readEntries(dir, key, kind) {
  return readdirSync(dir).filter(name => name.endsWith(".json")).sort().map(name => {
    const value = read(join(dir, name));
    assertSchema(kind, value, name);
    if (name !== `${value[key]}.json`) throw new Error(`Nome file incoerente: ${name}`);
    return value;
  });
}

export function readSources(directory = root) {
  const releases = readEntries(join(directory, "releases"), "version", "release").sort((a, b) => compareVersions(b.version, a.version));
  const unreleased = readEntries(join(directory, "unreleased"), "id", "change");
  const deployments = read(join(directory, "web-deployments.json"));
  return {releases, unreleased, deployments};
}

export function consolidate(directory, version) {
  assertSchema("version", version, "Versione");
  const lock = join(directory, ".consolidate.lock");
  const handle = openSync(lock, "wx");
  try {
    consumeFragments(directory, version);
  } finally {
    closeSync(handle);
    unlinkSync(lock);
  }
}

function consumeFragments(directory, version) {
  const data = readSources(directory);
  const existing = data.releases.find(release => release.version === version);
  if (existing) {
    // Riprende la pulizia dopo una scrittura completata e una rimozione interrotta.
    if (existing.source !== "versions/unreleased" || data.unreleased.some(change =>
      !existing.changes.some(saved => json(saved) === json(change)))) throw new Error("La versione esiste già");
    validateCatalog({...data, unreleased: []});
  } else {
    const release = {version, pushDate: null, releaseDate: null, source: "versions/unreleased", changes: data.unreleased};
    if (data.releases.length && compareVersions(version, data.releases[0].version) <= 0) throw new Error("La nuova release deve seguire la cronologia SemVer");
    validateCatalog({...data, releases: [release, ...data.releases], unreleased: []});
    writeFileSync(join(directory, "releases", `${version}.json`), json(release), {flag: "wx"});
  }
  for (const change of data.unreleased) unlinkSync(join(directory, "unreleased", `${change.id}.json`));
}

export function releaseNotes(catalog, version) {
  const release = catalog.releases.find(entry => entry.version === version);
  if (version && !release) throw new Error(`Release sconosciuta: ${version}`);
  const lines = [release ? `# ${release.version}` : "# In preparazione", ""];
  if (release) {
    if (release.pushDate) lines.push(`Push del ${release.pushDate}`, "");
    lines.push(release.releaseDate ? `Rilascio del ${release.releaseDate}` : "Data di rilascio sconosciuta", "");
  }
  const changes = release?.changes ?? catalog.unreleased;
  for (const category of new Set(changes.map(change => change.category))) {
    lines.push(`## ${category}`, "", ...changes.filter(change => change.category === category)
      .map(change => `- **${change.type} · ${change.scope}**. ${change.text}`), "");
  }
  return lines.join("\n");
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  const [command = "check", version, extra] = process.argv.slice(2);
  if (extra || !["check", "generate", "notes", "consolidate"].includes(command)
    || (["check", "generate"].includes(command) && version)) throw new Error("Uso: versions.mjs check|generate|notes [versione]|consolidate <versione>");
  if (command === "consolidate") consolidate(root, version);
  const catalog = validateCatalog(readSources());
  const output = join(root, "../apps/admin/src/features/versions/catalog.generated.json");
  if (command === "notes") process.stdout.write(releaseNotes(catalog, version));
  else if (command === "check") {
    if (json(read(output)) !== json(catalog)) throw new Error("Aggiornare il catalogo con npm run versions:generate");
  } else writeFileSync(output, json(catalog));
}

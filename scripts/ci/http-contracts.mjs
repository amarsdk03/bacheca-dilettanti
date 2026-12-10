import assert from "node:assert/strict";
import {execFileSync} from "node:child_process";
import {mkdtempSync, readdirSync, readFileSync, rmdirSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {isAbsolute, join, relative, resolve} from "node:path";
import {fileURLToPath, pathToFileURL} from "node:url";
import {bundle, createConfig} from "@redocly/openapi-core";
import Ajv2020 from "ajv/dist/2020.js";
import standalone from "ajv/dist/standalone/index.js";
import openapiTS, {astToString} from "openapi-typescript";
import {parse} from "yaml";
import ts from "typescript";

const root = fileURLToPath(new URL("../../", import.meta.url));
const contracts = join(root, "contracts/http");
export const apps = ["web", "admin"];
export const methods = ["get", "post", "put", "patch", "delete", "head", "options"];
const config = await createConfig({rules: {struct: "error", "no-unresolved-refs": "error",
  "operation-operationId-unique": "error", "path-parameters-defined": "error"}});

export async function readSpec(app, directory = contracts) {
  const filename = join(directory, app + ".yaml");
  for (const relativePath of readdirSync(directory).filter(path => path.endsWith(".yaml"))) {
    const visit = value => {
      if (!value || typeof value !== "object") return;
      if (typeof value.$ref === "string") {
        const path = value.$ref.split("#")[0];
        assert(!isAbsolute(path) && !path.includes(":") && !path.includes("\\") && !path.split("/").includes(".."),
          `Use local contract references only: ${value.$ref}`);
      }
      Object.values(value).forEach(visit);
    };
    visit(parse(readFileSync(join(directory, relativePath), "utf8")));
  }
  const result = await bundle({ref: filename, config, dereference: true});
  assert.deepEqual(result.problems.filter(problem => problem.severity === "error"), []);
  const spec = result.bundle.parsed;
  assert.equal(spec.openapi, "3.1.2");
  return spec;
}

export function operations(spec) {
  return Object.entries(spec.paths).flatMap(([path, item]) =>
    methods.filter(method => item[method]).map(method => ({path, method, operation: item[method]})));
}

export function routeMethods(app) {
  const dir = join(root, `apps/${app}/src/app/api`);
  return readdirSync(dir, {recursive: true}).filter(path => /(^|[/\\])route\.ts$/.test(path)).flatMap(file => {
    const filename = join(dir, file);
    const source = ts.createSourceFile(file, readFileSync(filename, "utf8"), ts.ScriptTarget.Latest, true);
    const path = "/api/" + relative(dir, filename).replaceAll("\\", "/").replace(/\/route\.ts$/, "").replace(/\[([^\]]+)\]/g, "{$1}");
    const exported = source.statements.flatMap(statement => {
      if (ts.isExportDeclaration(statement) && statement.exportClause && ts.isNamedExports(statement.exportClause)) {
        return statement.exportClause.elements.map(element => element.name.text);
      }
      if (!statement.modifiers?.some(modifier => modifier.kind === ts.SyntaxKind.ExportKeyword)) return [];
      if (ts.isFunctionDeclaration(statement) && statement.name) return [statement.name.text];
      if (ts.isVariableStatement(statement)) return statement.declarationList.declarations.map(declaration => declaration.name.getText(source));
      return [];
    });
    const verbs = exported.map(name => name.toLowerCase()).filter(method => methods.includes(method));
    assert(verbs.length, `No explicit HTTP method for ${app} ${file}`);
    return verbs.map(method => method + " " + path);
  }).sort();
}

const uuid = /^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;
const jsonSchema = () => new Ajv2020({strict: false, formats: {uuid, binary: true}, code: {source: true, esm: true}});
export const validateSchema = (schema, value) => jsonSchema().compile(schema)(value);

export function responseSchema(operation, status, media) {
  return operation.responses[status]?.content?.[media]?.schema;
}

function assertWireEqual(base, next, label) {
  assert.deepEqual(wire(next), wire(base), `Existing HTTP contract changed: ${label}`);
}

function wire(value) {
  if (Array.isArray(value)) return value.map(wire);
  if (!value || typeof value !== "object") return value;
  const documentation = new Set(["description", "summary", "example", "examples", "title"]);
  return Object.fromEntries(Object.entries(value).filter(([key]) => !documentation.has(key))
    .map(([key, child]) => [key, ["properties", "headers", "content"].includes(key)
      ? Object.fromEntries(Object.entries(child).map(([name, entry]) => [name, wire(entry)])) : wire(child)]));
}

export function compareContracts(base, candidate) {
  assertWireEqual(base.components?.securitySchemes, candidate.components?.securitySchemes, "security schemes");
  assertWireEqual(base.security, candidate.security, "default security");
  for (const {path, method, operation} of operations(base)) {
    assertWireEqual(operation, candidate.paths[path]?.[method], method.toUpperCase() + " " + path);
  }
}

function docs(app, spec) {
  const rows = operations(spec);
  const index = rows.map(({path, method, operation}) =>
    `| ${method.toUpperCase()} | \`${path}\` | ${operation["x-consumer"]} | ${Object.keys(operation.responses).join(", ")} |`);
  const details = rows.map(({path, method, operation}) => {
    const security = operation.security.flatMap(rule => Object.keys(rule));
    const auth = security.length ? security.join(", ") + (operation.security.some(rule => !Object.keys(rule).length) ? " (facoltativa)" : "") : "Pubblica";
    const parameters = (operation.parameters ?? []).map(({name, in: location, required, description}) =>
      `- \`${name}\` (${location}, ${required ? "obbligatorio" : "facoltativo"})${description ? ". " + description : ""}`);
    const media = Object.keys(operation.requestBody?.content ?? {});
    const statuses = Object.entries(operation.responses).map(([status, response]) =>
      `- \`${status}\` ${response.description}${response.content ? " · " + Object.keys(response.content).join(", ") : ""}`);
    return [`## \`${method.toUpperCase()} ${path}\``, "", operation.description, "", `Autenticazione **${auth}**.`, "",
      ...parameters, ...(media.length ? [`- Corpo ${media.join(", ")}`] : []), ...(parameters.length || media.length ? [""] : []),
      ...statuses, ""].join("\n");
  });
  return `# Contratto HTTP interno ${app}\n\n[Specifica OpenAPI](../${app}.yaml)\n\n| Metodo | URL | Consumer | Stati |\n|---|---|---|---|\n${index.join("\n")}\n\n${details.join("\n")}\n`;
}

async function generate(app, spec) {
  const rows = operations(spec);
  assert.deepEqual(rows.map(({method, path}) => method + " " + path).sort(), routeMethods(app));
  const ajv = jsonSchema();
  for (const {operation} of rows) {
    assert(operation.operationId && operation.description && operation["x-consumer"] && operation.security);
    for (const scheme of operation.security.flatMap(rule => Object.keys(rule))) {
      assert(spec.components?.securitySchemes?.[scheme], `Unknown security scheme: ${scheme}`);
    }
    for (const parameter of operation.parameters ?? []) ajv.compile(parameter.schema);
    for (const response of Object.values(operation.responses)) {
      for (const {schema, example} of Object.values(response.content ?? {})) {
        const validate = ajv.compile(schema);
        assert.notEqual(example, undefined, operation.operationId);
        assert(validate(example), `${operation.operationId}: ${JSON.stringify(validate.errors)}`);
      }
    }
    for (const {schema, example} of Object.values(operation.requestBody?.content ?? {})) {
      assert(ajv.compile(schema)(example), `Invalid request example: ${operation.operationId}`);
    }
  }
  const types = astToString(await openapiTS(pathToFileURL(join(contracts, app + ".yaml")), {redocly: config}));
  const lookup = jsonSchema();
  const squad = spec.paths["/api/profili/squadre"].get;
  const validation = lookup.compile(responseSchema(squad, 200, "application/json"));
  const compiled = standalone(lookup, validation).replace(/export default validate\d+;/, "");
  return {
    [`${app}.ts`]: "// Generato da scripts/ci/http-contracts.mjs.\n\n" + types,
    [`${app}.md`]: docs(app, spec),
    [`${app}-team-lookup.ts`]: `// @ts-nocheck\n// Generato da scripts/ci/http-contracts.mjs.\nimport type { operations } from "./${app}";\n${compiled}\n\nexport default function validateLookup(value: unknown): value is operations["${squad.operationId}"]["responses"][200]["content"]["application/json"] {\n  return validate(value);\n}\n`,
  };
}

async function compareGitBase(revisionName, specs) {
  const git = (...args) => execFileSync("git", args, {cwd: root, encoding: "utf8"});
  const revision = git("rev-parse", "--verify", "--end-of-options", revisionName + "^{commit}").trim();
  const folder = mkdtempSync(join(tmpdir(), "bacheca-http-"));
  try {
    const files = git("ls-tree", "--name-only", revision, "contracts/http/").trim().split("\n")
      .filter(path => /^contracts\/http\/[a-z-]+\.yaml$/.test(path));
    for (const path of files) writeFileSync(join(folder, path.split("/").at(-1)), git("show", `${revision}:${path}`));
    for (const app of apps) {
      if (files.includes(`contracts/http/${app}.yaml`)) compareContracts(await readSpec(app, folder), specs[app]);
      else console.log(`${app}: primo contratto rispetto a ${revision.slice(0, 12)}`);
    }
  } finally {
    for (const name of readdirSync(folder)) rmSync(join(folder, name));
    rmdirSync(folder);
  }
}

async function main() {
  const args = process.argv.slice(2);
  assert(!args.length || args[0] === "--write" && args.length === 1 || args[0] === "--base" && args.length === 2);
  const specs = {};
  for (const app of apps) {
    const spec = await readSpec(app);
    specs[app] = spec;
    for (const [file, contents] of Object.entries(await generate(app, spec))) {
      const path = join(contracts, "generated", file);
      if (args[0] === "--write") writeFileSync(path, contents);
      else assert.equal(readFileSync(path, "utf8").replaceAll("\r\n", "\n"), contents, `${file} requires regeneration`);
    }
    console.log(`${app}: ${operations(spec).length} operazioni verificate`);
  }
  if (args[0] === "--base") await compareGitBase(args[1], specs);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) await main();

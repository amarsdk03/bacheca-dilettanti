import assert from "node:assert/strict";
import {readFileSync, readdirSync} from "node:fs";
import {createRequire} from "node:module";
import {posix, relative} from "node:path";
import {fileURLToPath} from "node:url";
import {test} from "node:test";
import ts from "typescript";

const root = new URL("../", import.meta.url);
const require = createRequire(new URL("package.json", root));
const graph = new Map();
const workspaces = ["apps/web", "apps/admin", ...readdirSync(new URL("packages/", root)).map(name => "packages/" + name)];
const manifests = new Map(workspaces.map(workspace => [
  workspace, JSON.parse(readFileSync(new URL(workspace + "/package.json", root), "utf8")),
]));
for (const workspace of workspaces) {
  const dir = workspace + "/src/";
  for (const name of readdirSync(new URL(dir, root), {recursive: true})) {
    if (!/\.tsx?$/.test(name)) continue;
    const file = dir + name.replaceAll("\\", "/");
    const source = ts.createSourceFile(file, readFileSync(new URL(file, root), "utf8"), ts.ScriptTarget.Latest);
    const imports = [];
    function visit(node) {
      if ((ts.isImportDeclaration(node) || ts.isExportDeclaration(node)) && node.moduleSpecifier) {
        const bindings = node.importClause?.namedBindings ?? node.exportClause;
        const typesOnly = node.isTypeOnly || node.importClause?.isTypeOnly ||
          (!node.importClause?.name && bindings?.elements?.length && bindings.elements.every(item => item.isTypeOnly));
        imports.push({name: node.moduleSpecifier.text, runtime: !typesOnly});
      } else if (ts.isImportTypeNode(node) && ts.isLiteralTypeNode(node.argument) && ts.isStringLiteral(node.argument.literal)) {
        imports.push({name: node.argument.literal.text, runtime: false});
      } else if (ts.isCallExpression(node) && (node.expression.kind === ts.SyntaxKind.ImportKeyword ||
        (ts.isIdentifier(node.expression) && node.expression.text === "require")) && node.arguments[0] && ts.isStringLiteral(node.arguments[0])) {
        imports.push({name: node.arguments[0].text, runtime: true});
      }
      ts.forEachChild(node, visit);
    }
    visit(source);
    const directives = [];
    for (const statement of source.statements) {
      if (!ts.isExpressionStatement(statement) || !ts.isStringLiteral(statement.expression)) break;
      directives.push(statement.expression.text);
    }
    graph.set(file, {workspace, imports, client: directives.includes("use client"), action: directives.includes("use server"), edges: []});
  }
}

function localTarget(file, workspace, name) {
  if (name.startsWith("@bacheca/")) {
    const pkg = name.split("/").slice(0, 2).join("/");
    const target = require.resolve(name);
    const base = fileURLToPath(new URL("node_modules/" + pkg + "/", root));
    // npm may link dependencies from a separate fixture checkout.
    return "packages/" + pkg.slice(9) + "/" + relative(ts.sys.realpath(base), target).replaceAll("\\", "/");
  }
  const local = name.startsWith("@/") ? workspace + "/src/" + name.slice(2)
    : name.startsWith(".") ? posix.join(posix.dirname(file), name) : null;
  if (!local) return null;
  const stem = local.replace(/\.jsx?$/, "");
  return [local, stem + ".ts", stem + ".tsx", local + "/index.ts", local + "/index.tsx"].find(path => graph.has(path));
}

test("workspace imports respect exports and dependency direction", () => {
  for (const target of Object.values(manifests.get("packages/backend").exports)) {
    const file = posix.join("packages/backend", target);
    assert(graph.get(file)?.imports.some(i => i.name === "server-only" && i.runtime), file + " lacks server-only");
  }
  for (const [file, entry] of graph) {
    for (const {name, runtime} of entry.imports) {
      if (entry.workspace === "packages/domain") assert(name.startsWith(".") || name.startsWith("@bacheca/domain/"), file + " imports " + name);
      if (entry.workspace.startsWith("packages/")) assert(!name.startsWith("@/"), file + " imports an app alias");
      const target = localTarget(file, entry.workspace, name);
      if (name.startsWith("@bacheca/")) assert(graph.has(target), file + " unresolved export " + name);
      if (!target) continue;
      const other = graph.get(target).workspace;
      if (other !== entry.workspace) {
        assert(name.startsWith("@bacheca/") && other.startsWith("packages/"), file + " crosses into " + target);
        const manifest = manifests.get(entry.workspace);
        assert(Object.hasOwn(manifest.dependencies ?? {}, "@bacheca/" + other.split("/")[1]), file + " undeclared dependency " + other);
      }
      if (runtime) entry.edges.push(target);
    }
  }
  // Follow declared package dependencies too, including type-only dependencies.
  function acyclic(pkg, path) {
    assert(!path.includes(pkg), [...path, pkg].join(" -> "));
    const manifest = manifests.get(pkg);
    for (const dep of Object.keys({...manifest.dependencies, ...manifest.peerDependencies})) {
      if (dep.startsWith("@bacheca/")) acyclic("packages/" + dep.slice(9), [...path, pkg]);
    }
  }
  workspaces.forEach(pkg => acyclic(pkg, []));

  const checked = new Set();
  function clientSafe(file, path) {
    const entry = graph.get(file);
    if (checked.has(file)) return;
    const trace = [...path, file];
    assert(entry.workspace !== "packages/backend", trace.join(" -> "));
    if (entry.action) return;
    assert(!entry.imports.some(i => i.name === "server-only"), trace.join(" -> "));
    checked.add(file);
    entry.edges.forEach(edge => clientSafe(edge, trace));
  }
  for (const [file, entry] of graph) {
    if (entry.client || file.startsWith("packages/announcements/src/ui/")) clientSafe(file, []);
  }
});

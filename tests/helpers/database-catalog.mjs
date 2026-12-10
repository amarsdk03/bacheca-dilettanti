import { readFileSync } from "node:fs";

const catalog = readFileSync(new URL("../../packages/database/catalog.generated.jsonl", import.meta.url), "utf8");
export const publicColumns = new Map();
for (const line of catalog.trimEnd().split("\n")) {
  const [kind, field] = JSON.parse(line);
  if (kind !== "column" || field.schema !== "public") continue;
  const columns = publicColumns.get(field.relation) ?? [];
  columns.push(field);
  publicColumns.set(field.relation, columns);
}

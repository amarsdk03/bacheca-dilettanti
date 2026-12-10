import { readdirSync } from "node:fs";

const root = new URL("../../", import.meta.url);
const workspacePaths = ["", "apps/web/", "apps/admin/"];

for (const workspacePath of workspacePaths) {
  const entries = readdirSync(new URL(workspacePath, root));
  if (entries.some(name => /^\.env/i.test(name) && name !== ".env.example")) {
    console.error(`Unexpected environment file in ${workspacePath || "repository root"}. Use a clean fixture workspace.`);
    process.exitCode = 1;
  }
}

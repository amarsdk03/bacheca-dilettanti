type Change = {id: string; category: string; type: string; scope: string; text: string};
type Release = {version: string; pushDate: string | null; releaseDate: string | null; source: string; changes: Change[]};
export type Catalog = {
  releases: Release[];
  unreleased: Change[];
  latestDeployment: {version: string; revision: string; confirmedAt: string; confirmedBy: string} | null;
};

const normalize = (value: string) => value.normalize("NFD").replace(/\p{M}/gu, "").toLowerCase();

export function filterChanges(changes: Change[], search: string, scope: string, type: string, version = "") {
  const terms = normalize(search.trim()).split(/\s+/).filter(Boolean);
  return changes.filter(change => {
    if (scope && change.scope !== scope && !(scope !== "entrambi" && change.scope === "entrambi")) return false;
    if (type && change.type !== type) return false;
    const text = normalize(`${version} ${change.category} ${change.text}`);
    return terms.every(term => text.includes(term));
  });
}

export function groupChanges(changes: Change[]) {
  const groups = new Map<string, Change[]>();
  for (const change of changes) {
    const group = groups.get(change.category);
    if (group) group.push(change);
    else groups.set(change.category, [change]);
  }
  return groups;
}

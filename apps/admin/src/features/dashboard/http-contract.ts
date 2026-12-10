import type {paths} from "../../../../../contracts/http/generated/admin";

type GetPath = {
  [Path in keyof paths]: NonNullable<paths[Path]["get"]> extends never ? never : Path;
}[keyof paths];
type ResolvePath<Path extends string> = Path extends `${infer Prefix}/{id}` ? `${Prefix}/${string}` : Path;
type ReadPath = ResolvePath<GetPath>;
export type AdminReadHref = ReadPath | `${ReadPath}?${string}`;
export type AnnouncementExportRequest =
  paths["/api/annunci/export"]["post"]["requestBody"]["content"]["application/json"];

export const ANNOUNCEMENT_EXPORT_ENDPOINT = "/api/annunci/export" satisfies keyof paths;

export function adminListHref(endpoint: Exclude<GetPath, `${string}/{id}`>, pageHref: string): AdminReadHref {
  const search = pageHref.indexOf("?");
  return search === -1 ? endpoint : `${endpoint}?${pageHref.slice(search + 1)}`;
}

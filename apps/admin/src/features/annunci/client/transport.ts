import {adminListHref, type AdminReadHref} from "../../dashboard/http-contract";
import {ADMIN_READ_STATUS, readAdminJson} from "../../dashboard/client/read-json";
import type {AnnouncementDetailResult, AnnouncementListResult} from "../contracts";
import type {AnnunciUrl} from "../url-state";

type Result = AnnouncementListResult | AnnouncementDetailResult;
async function read<T extends Result>(href: AdminReadHref, signal: AbortSignal): Promise<T> {
  const {status, body} = await readAdminJson(href, signal, ADMIN_READ_STATUS, "ANNOUNCEMENTS_UNAVAILABLE");
  return (status === "denied" ? {status, code: "ACCESS_DENIED"} : body) as unknown as T;
}

export const announcementTransport = {
  list: (query: AnnunciUrl, signal: AbortSignal) => read<AnnouncementListResult>(adminListHref("/api/annunci", query.href), signal),
  detail: (id: string, signal: AbortSignal) => read<AnnouncementDetailResult>(`/api/annunci/${encodeURIComponent(id)}`, signal),
};

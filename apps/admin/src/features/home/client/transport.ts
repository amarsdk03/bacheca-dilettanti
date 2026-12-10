import type {AdminReadHref} from "../../dashboard/http-contract";
import {readAdminJson} from "../../dashboard/client/read-json";
import type {HomeActivityResult, HomeSummaryResult} from "../contracts";
import {databaseTimestamp, record} from "../../annunci/validation";

const STATUS = {ok: 200, invalid: 400, denied: 403, unavailable: 503} as const;

async function read<T extends HomeActivityResult | HomeSummaryResult>(href: AdminReadHref, signal: AbortSignal): Promise<T> {
  const {status, body: value} = await readAdminJson(href, signal, STATUS, "HOME_UNAVAILABLE", "error");
  if (status === "denied") return {status, code: "ACCESS_DENIED"} as T;
  if (!value) throw new Error("HOME_UNAVAILABLE");
  if (value.status === "ok" && href.endsWith("summary")) {
    const summary = "summary" in value ? value.summary : null;
    if (!record(summary) || !databaseTimestamp(summary.asOf) || ![summary.users, summary.announcements, summary.pending].every(n => typeof n === "number" && Number.isSafeInteger(n) && n >= 0) ||
      (summary.pending as number) > (summary.announcements as number) || !record(summary.profits) || summary.profits.available !== false) throw new Error("HOME_UNAVAILABLE");
  }
  // A malformed activity response must never turn Home into a full audit list.
  if (value.status === "ok" && href.endsWith("activity") && (!("page" in value) || !value.page || typeof value.page !== "object" || !("items" in value.page) || !Array.isArray(value.page.items) || value.page.items.length > 5)) throw new Error("HOME_UNAVAILABLE");
  return value as unknown as T;
}
export const homeTransport = {
  summary: (signal: AbortSignal) => read<HomeSummaryResult>("/api/home/summary", signal),
  activity: (signal: AbortSignal) => read<HomeActivityResult>("/api/home/activity", signal),
};

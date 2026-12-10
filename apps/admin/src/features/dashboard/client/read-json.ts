import type {AdminReadHref} from "../http-contract";

export const ADMIN_READ_STATUS = {ok: 200, invalid: 400, denied: 403, not_found: 404, unavailable: 503} as const;
export const ADMIN_DATA_STATUS = {...ADMIN_READ_STATUS, conflict: 409} as const;

/** Validate the envelope before a feature parser consumes the untrusted body. */
export async function readAdminJson<Status extends string>(
  href: AdminReadHref, signal: AbortSignal, statuses: Readonly<Record<Status, number>>, errorCode: string,
  redirect?: RequestRedirect,
) {
  signal.throwIfAborted();
  const response = await fetch(href, {
    signal, cache: "no-store", credentials: "same-origin", headers: {Accept: "application/json"},
    ...(redirect && {redirect}),
  });
  signal.throwIfAborted();
  if (response.status === 403) return {status: "denied", body: null} as const;
  if (!response.headers.get("content-type")?.includes("application/json")) throw new Error(errorCode);
  const body: unknown = await response.json();
  signal.throwIfAborted();
  if (!body || typeof body !== "object" || Array.isArray(body) || !("status" in body) ||
    typeof body.status !== "string" || !Object.hasOwn(statuses, body.status) ||
    statuses[body.status as Status] !== response.status) throw new Error(errorCode);
  return {status: body.status as Status, body: body as Record<string, unknown>};
}

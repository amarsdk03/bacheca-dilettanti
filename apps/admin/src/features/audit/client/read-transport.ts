import {adminListHref, type AdminReadHref} from "../../dashboard/http-contract";
import {ADMIN_READ_STATUS, readAdminJson} from "../../dashboard/client/read-json";
import type {AuditDetailResult, AuditListResult} from "../read-contracts";
import type {AuditUrl} from "../read-url";

async function read<T extends AuditListResult | AuditDetailResult>(href: AdminReadHref, signal: AbortSignal): Promise<T> {
  const {status, body} = await readAdminJson(href, signal, ADMIN_READ_STATUS, "AUDIT_UNAVAILABLE");
  return (status === "denied" ? {status, code: "ACCESS_DENIED"} : body) as unknown as T;
}

export const auditTransport = {
  list: (q: AuditUrl, signal: AbortSignal) => read<AuditListResult>(adminListHref("/api/registro-attivita", q.href), signal),
  detail: (id: string, signal: AbortSignal) => read<AuditDetailResult>(`/api/registro-attivita/${encodeURIComponent(id)}`, signal),
};

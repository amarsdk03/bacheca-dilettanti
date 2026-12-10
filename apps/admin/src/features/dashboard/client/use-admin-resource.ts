"use client";

import {useEffect, useEffectEvent, useState} from "react";
import {useRouter} from "next/navigation";
import type {AdminReadHref} from "../http-contract";
import {readAdminJson} from "./read-json";

export function useAdminResource<T, Status extends string>(
  href: AdminReadHref | null,
  parse: (value: unknown) => T,
  statuses: Readonly<Record<Status | "ok", number>>,
) {
  const router = useRouter();
  const [revision, setRevision] = useState(0);
  const key = href === null ? null : `${href}:${revision}`;
  type Result = {status: "ok"; data: T} | {status: Exclude<Status, "ok" | "denied"> | "unavailable"; correlationId?: string};
  const [state, setState] = useState<{key: string | null; result: Result | null}>({key, result: null});
  if (state.key !== key) setState({key, result: null});
  const deliver = useEffectEvent((requestKey: string, result: Result | null) => {
    if (requestKey !== key) return;
    if (result === null) router.replace("/accesso");
    else setState({key: requestKey, result});
  });

  useEffect(() => {
    const restore = (event: PageTransitionEvent) => {if (event.persisted) setRevision(value => value + 1);};
    window.addEventListener("pageshow", restore);
    return () => window.removeEventListener("pageshow", restore);
  }, []);

  useEffect(() => {
    if (href === null || key === null) return;
    const abort = new AbortController();
    void (async () => {
      try {
        const {status, body} = await readAdminJson(href, abort.signal, statuses, "ADMIN_READ_UNAVAILABLE");
        if (abort.signal.aborted) return;
        if (status === "denied") deliver(key, null);
        else if (status === "ok") deliver(key, {status: "ok", data: parse(body?.data)});
        else deliver(key, {
          status: status as Exclude<Status, "ok" | "denied">,
          ...(typeof body?.correlationId === "string" ? {correlationId: body.correlationId} : {}),
        });
      } catch {
        if (!abort.signal.aborted) deliver(key, {status: "unavailable"});
      }
    })();
    return () => abort.abort();
  }, [href, key, parse, statuses]);

  const result = state.key === key ? state.result : null;
  return {
    pending: key !== null && result === null,
    result,
    refresh: () => setRevision(value => value + 1),
  };
}

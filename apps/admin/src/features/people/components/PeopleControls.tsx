"use client";

import {useAdminResource} from "@/features/dashboard/client/use-admin-resource";
import {ADMIN_DATA_STATUS} from "@/features/dashboard/client/read-json";
import type {PeopleKind, PeopleQuery} from "../contracts";

export function usePeopleRead<T>(kind: PeopleKind, query: PeopleQuery, parse: (value: unknown) => T, selected?: {id: string; type?: string} | null) {
  const params = new URLSearchParams();
  if (selected) {
    if (selected.type) params.set("type", selected.type);
  } else {
    for (const [key, value] of Object.entries(query)) {
      if (value !== undefined && value !== "" && value !== "all") params.set(key, String(value));
    }
  }
  const route = kind === "users" ? "/api/utenti" : "/api/profili";
  const href = selected === null ? null : selected
    ? `${route}/${encodeURIComponent(selected.id)}?${params}` as const
    : `${route}?${params}` as const;
  return useAdminResource(href, parse, ADMIN_DATA_STATUS);
}

export function Fact({label, children}: {label: string; children: React.ReactNode}) {
  return <div className="admin-fact"><dt>{label}</dt><dd>{children ?? "—"}</dd></div>;
}

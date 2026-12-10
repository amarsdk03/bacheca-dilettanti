"use client";

import {useEffect, useState} from "react";
import {adminListHref} from "@/features/dashboard/http-contract";
import {ADMIN_DATA_STATUS} from "@/features/dashboard/client/read-json";
import {useAdminResource} from "@/features/dashboard/client/use-admin-resource";
import {distributionHref, parseChannel, parsePage, parsePublication, parseQueueItem, type Channel, type Page, type Publication, type QueueItem, type Query, type Result} from "../contracts";
import {readDistributionChannels} from "../server/actions";

const parse: Record<Query["view"], (data: unknown) => Page<Channel | Publication | QueueItem>> = {
  channels: (data: unknown) => parsePage(data, parseChannel),
  publications: (data: unknown) => parsePage(data, parsePublication),
  queue: (data: unknown) => parsePage(data, parseQueueItem),
};
const STATUS = {...ADMIN_DATA_STATUS, not_allowed: 409, source_exists: 409, confirmation_required: 409} as const;

export function useDistributionData(query: Query, valid: boolean) {
  const href = distributionHref(query);
  const list = useAdminResource(
    valid ? adminListHref("/api/distribuzione", href) : null,
    parse[query.view],
    STATUS,
  );
  const [revision, setRevision] = useState(0);
  const [channels, setChannels] = useState<Result<Channel[]> | null>(null);

  useEffect(() => {
    const restore = (event: PageTransitionEvent) => {if (event.persisted) setRevision(value => value + 1);};
    window.addEventListener("pageshow", restore);
    return () => window.removeEventListener("pageshow", restore);
  }, []);

  useEffect(() => {
    let active = true;
    void readDistributionChannels().then(result => {
      if (active) setChannels(result);
    }).catch(() => {
      if (active) setChannels({status: "unavailable"});
    });
    return () => {active = false;};
  }, [revision]);

  function refresh() {
    setRevision(value => value + 1);
    list.refresh();
  }

  return {href, channels, result: list.result, pending: list.pending, refresh};
}

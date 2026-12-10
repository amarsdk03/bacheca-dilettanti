import "server-only";

import type {Database} from "@bacheca/database";
import {
  isInterestHistoryCursor, isInterestHistoryDirection, isInterestId, isInterestTimestamp, isModerationStatus,
  type InterestHistoryCursor, type InterestHistoryDirection, type InterestHistoryItem, type InterestHistoryPage,
  type InterestHistoryReference, type InterestQueueItem, type InterestQueuePage, type ModerationStatus,
} from "@bacheca/domain/interests";
import {isProfileType} from "@bacheca/domain/profiles";

const HISTORY_PAGE_SIZE = 20;
const QUEUE_PAGE_SIZE = 30;
const UUID = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/;
const DETAIL_LINK = /^\/dettagli-(profilo|annuncio)\?id=([0-9a-f-]{36})(?:&type=([a-z-]+))?$/;

type ReadRpc = "my_interest_history" | "admin_list_interests_v1";
type InterestReader<Name extends ReadRpc> = {
  rpc(name: Name, args: Database["public"]["Functions"][Name]["Args"]): PromiseLike<{data: unknown; error: unknown}>;
};

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isUuid(value: unknown): value is string {
  return typeof value === "string" && UUID.test(value);
}

function nullableText(value: unknown): value is string | null {
  return value === null || typeof value === "string";
}

function isTargetKind(value: unknown): value is "profilo" | "annuncio" {
  return value === "profilo" || value === "annuncio";
}

function parseReference(value: unknown, kind: "profilo" | "annuncio"): InterestHistoryReference | null {
  if (!isRecord(value) || typeof value.label !== "string" || !nullableText(value.href)) return null;
  const {label, href} = value;
  if (href === null) return {label, href};
  const match = DETAIL_LINK.exec(href);
  if (!match || match[1] !== kind || !isUuid(match[2]) ||
    (kind === "profilo" ? !match[3] || !isProfileType(match[3]) : match[3] !== undefined)) return null;
  return {label, href};
}

function parseHistoryItem(value: unknown, direction: InterestHistoryDirection): InterestHistoryItem | null {
  if (!isRecord(value)) return null;
  const {id, createdAt, senderType, targetKind, email, phone, message, moderationStatus, moderationReason} = value;
  if (!isInterestId(id) || !isInterestTimestamp(createdAt) || typeof senderType !== "string" || !isProfileType(senderType)
    || !isTargetKind(targetKind) || !nullableText(email) || !nullableText(phone) || !nullableText(message)
    || (moderationStatus !== undefined && moderationStatus !== null && !isModerationStatus(moderationStatus))
    || (moderationReason !== undefined && !nullableText(moderationReason))) return null;
  const sender = parseReference(value.sender, "profilo");
  const target = parseReference(value.target, targetKind);
  if (!sender || !target) return null;

  const item: InterestHistoryItem = {id, createdAt, senderType, sender, targetKind, target, email, phone, message};
  if (moderationStatus !== undefined) item.moderationStatus = direction === "inviate" ? moderationStatus : null;
  if (moderationReason !== undefined) item.moderationReason = direction === "inviate" ? moderationReason : null;
  return item;
}

function parseQueueItem(value: unknown): InterestQueueItem | null {
  if (!isRecord(value)) return null;
  const {id, createdAt, senderProfileId, senderType, targetId, targetKind, targetTitle, message, reason, decidedAt, decidedBy} = value;
  if (!isInterestId(id) || !isInterestTimestamp(createdAt) || !isUuid(senderProfileId) || typeof senderType !== "string"
    || !isUuid(targetId) || !isTargetKind(targetKind) || !nullableText(targetTitle) || !nullableText(message) || !nullableText(reason)
    || (decidedAt !== null && !isInterestTimestamp(decidedAt)) || (decidedBy !== null && !isUuid(decidedBy))) return null;
  return {id, createdAt, senderProfileId, senderType, targetId, targetKind, targetTitle, message, reason, decidedAt, decidedBy};
}

function parseItems<Item extends {id: string}>(value: unknown, limit: number, parse: (item: unknown) => Item | null): Item[] | null {
  if (!Array.isArray(value) || value.length > limit) return null;
  const items: Item[] = [];
  const ids = new Set<string>();
  for (const raw of value) {
    const item = parse(raw);
    if (!item || ids.has(item.id)) return null;
    ids.add(item.id);
    items.push(item);
  }
  return items;
}

export async function readInterestHistory(
  reader: InterestReader<"my_interest_history">,
  direction: InterestHistoryDirection,
  cursor: InterestHistoryCursor | null,
): Promise<InterestHistoryPage | null> {
  if (!isInterestHistoryDirection(direction) || (cursor !== null && !isInterestHistoryCursor(cursor))) return null;
  const {data, error} = await reader.rpc("my_interest_history", {
    p_direction: direction, p_cursor_date: cursor?.date ?? null, p_cursor_id: cursor?.id ?? null,
  });
  if (error || !isRecord(data)) return null;
  const items = parseItems(data.items, HISTORY_PAGE_SIZE, item => parseHistoryItem(item, direction));
  if (!items) return null;
  if (data.nextCursor === null) return {items, nextCursor: null};
  const last = items.at(-1);
  const next = data.nextCursor;
  if (!isInterestHistoryCursor(next) || items.length !== HISTORY_PAGE_SIZE || next.id !== last?.id || next.date !== last.createdAt) return null;
  return {items, nextCursor: {id: next.id, date: next.date}};
}

export async function readInterestQueue(
  reader: InterestReader<"admin_list_interests_v1">,
  status: ModerationStatus,
  cursor: string | null,
): Promise<InterestQueuePage | null> {
  if (!isModerationStatus(status) || (cursor !== null && !isInterestId(cursor))) return null;
  const {data, error} = await reader.rpc("admin_list_interests_v1", {p_status: status, p_before: cursor});
  if (error || !isRecord(data)) return null;
  const items = parseItems(data.items, QUEUE_PAGE_SIZE, parseQueueItem);
  if (!items) return null;
  const next = data.nextCursor;
  if (next !== null && (!isInterestId(next) || items.length !== QUEUE_PAGE_SIZE || next !== items.at(-1)?.id)) return null;
  return {items, nextCursor: next};
}

import type {ProfileType} from "./profiles/profile-types.ts";

export const INTEREST_HISTORY_DIRECTIONS = ["ricevute", "inviate"] as const;
export type InterestHistoryDirection = typeof INTEREST_HISTORY_DIRECTIONS[number];
export type InterestHistoryCursor = {date: string; id: string};
export type InterestHistoryReference = {label: string; href: string | null};

const MODERATION_STATUSES = ["pending", "approved", "rejected"] as const;
export type ModerationStatus = typeof MODERATION_STATUSES[number];
type TargetKind = "profilo" | "annuncio";

export type InterestTarget = {kind: "annuncio"; id: string} | {kind: "profilo"; id: string; profileType: ProfileType};
export const INTEREST_CONSENT_VERSION = "2026-10-05-v1";

export type InterestHistoryItem = {
  id: string;
  createdAt: string;
  senderType: ProfileType;
  sender: InterestHistoryReference;
  targetKind: TargetKind;
  target: InterestHistoryReference;
  email: string | null;
  phone: string | null;
  message: string | null;
  moderationStatus?: ModerationStatus | null;
  moderationReason?: string | null;
};

export type InterestHistoryPage = {items: InterestHistoryItem[]; nextCursor: InterestHistoryCursor | null};

export type InterestQueueItem = {
  id: string;
  createdAt: string;
  senderProfileId: string;
  senderType: string;
  targetId: string;
  targetKind: TargetKind;
  targetTitle: string | null;
  message: string | null;
  reason: string | null;
  decidedAt: string | null;
  decidedBy: string | null;
};

export type InterestQueuePage = {items: InterestQueueItem[]; nextCursor: string | null};

export function isInterestHistoryDirection(value: unknown): value is InterestHistoryDirection {
  return INTEREST_HISTORY_DIRECTIONS.some(direction => direction === value);
}

export function isModerationStatus(value: unknown): value is ModerationStatus {
  return MODERATION_STATUSES.some(status => status === value);
}

export function isInterestId(value: unknown): value is string {
  return typeof value === "string" && /^[1-9]\d{0,18}$/.test(value) && BigInt(value) <= BigInt("9223372036854775807");
}

export function isInterestTimestamp(value: unknown): value is string {
  return typeof value === "string" && /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{1,6})?(?:Z|[+-]\d{2}:\d{2})$/.test(value)
    && Number.isFinite(Date.parse(value))
    && new Date(value.slice(0, 10) + "T00:00:00Z").toISOString().slice(0, 10) === value.slice(0, 10);
}

export function isInterestHistoryCursor(value: unknown): value is InterestHistoryCursor {
  if (!value || typeof value !== "object" || !("date" in value) || !("id" in value)) return false;
  return isInterestTimestamp(value.date) && isInterestId(value.id);
}

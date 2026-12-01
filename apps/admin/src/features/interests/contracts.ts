import {canonicalUuid, record} from "@/features/annunci/validation";

export const INTEREST_MODERATION_LABELS = {
  pending: "In attesa",
  approved: "Approvata",
  rejected: "Rifiutata",
} as const;

export type ModerationStatus = keyof typeof INTEREST_MODERATION_LABELS;
export type InterestDecision = Exclude<ModerationStatus, "pending">;
export const INTEREST_REASON_LIMIT = 500;

type ModerationItem = {
  id: string;
  createdAt: string;
  senderProfileId: string;
  senderType: string;
  targetId: string;
  targetKind: "annuncio" | "profilo";
  targetTitle: string | null;
  message: string | null;
  reason: string | null;
  decidedAt: string | null;
  decidedBy: string | null;
};

export function isModerationStatus(value: unknown): value is ModerationStatus {
  return typeof value === "string" && Object.hasOwn(INTEREST_MODERATION_LABELS, value);
}

export function isInterestId(value: unknown): value is string {
  return typeof value === "string" && /^[1-9]\d{0,18}$/.test(value) && BigInt(value) <= BigInt("9223372036854775807");
}

function isDate(value: unknown): value is string {
  return typeof value === "string" && Number.isFinite(Date.parse(value));
}

function nullableText(value: unknown): value is string | null {
  return value === null || typeof value === "string";
}

function isModerationItem(value: unknown): value is ModerationItem {
  return record(value) && isInterestId(value.id) && isDate(value.createdAt)
    && canonicalUuid(value.senderProfileId) && typeof value.senderType === "string" && canonicalUuid(value.targetId)
    && (value.targetKind === "annuncio" || value.targetKind === "profilo")
    && nullableText(value.targetTitle) && nullableText(value.message) && nullableText(value.reason)
    && (value.decidedAt === null || isDate(value.decidedAt)) && (value.decidedBy === null || canonicalUuid(value.decidedBy));
}

export function parseInterestQueue(value: unknown) {
  if (!record(value) || !Array.isArray(value.items) || value.items.length > 30 || !value.items.every(isModerationItem)
    || (value.nextCursor !== null && !isInterestId(value.nextCursor))) return null;
  return {items: value.items, nextCursor: value.nextCursor};
}

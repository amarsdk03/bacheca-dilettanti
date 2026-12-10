import type {ModerationStatus} from "@bacheca/domain/interests";

export {isInterestId, isModerationStatus, type ModerationStatus} from "@bacheca/domain/interests";

export const INTEREST_MODERATION_LABELS = {
  pending: "In attesa",
  approved: "Approvata",
  rejected: "Rifiutata",
} as const;

export type InterestDecision = Exclude<ModerationStatus, "pending">;
export const INTEREST_REASON_LIMIT = 500;

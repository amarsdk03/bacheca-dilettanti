import type {ProfileType} from "@/features/profilo/profile-model";

export const INTEREST_HISTORY_RECEIVED_PATH = "/il-tuo-profilo?sezione=manifestazioni-interesse&interessi=ricevute";
export const INTEREST_HISTORY_DIRECTIONS = ["ricevute", "inviate"] as const;
export type InterestHistoryDirection = typeof INTEREST_HISTORY_DIRECTIONS[number];
export type InterestHistoryCursor = {date: string; id: string};
export type InterestHistoryReference = {label: string; href: string | null};
export type InterestHistoryItem = {
	id: string;
	createdAt: string;
	senderType: ProfileType;
	sender: InterestHistoryReference;
	targetKind: "profilo" | "annuncio";
	target: InterestHistoryReference;
	email: string | null;
	phone: string | null;
	message: string | null;
	moderationStatus?: "pending" | "approved" | "rejected" | null;
	moderationReason?: string | null;
};
export type InterestHistoryPage = {items: InterestHistoryItem[]; nextCursor: InterestHistoryCursor | null};

export function isInterestHistoryDirection(value: unknown): value is InterestHistoryDirection {
	return value === "ricevute" || value === "inviate";
}

export function isInterestHistoryCursor(value: unknown): value is InterestHistoryCursor {
	if (!value || typeof value !== "object" || !("date" in value) || !("id" in value)) return false;
	const {date, id} = value;
	return typeof date === "string" && /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{1,6})?(?:Z|[+-]\d{2}:\d{2})$/.test(date)
		&& Number.isFinite(Date.parse(date))
		&& typeof id === "string" && /^[1-9]\d{0,18}$/.test(id) && BigInt(id) <= BigInt("9223372036854775807");
}

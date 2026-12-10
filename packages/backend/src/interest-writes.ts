import "server-only";

import type {Database} from "@bacheca/database";
import {INTEREST_CONSENT_VERSION, type InterestTarget, type ModerationStatus} from "@bacheca/domain/interests";

type Functions = Database["public"]["Functions"];
type WriteRpc<Name extends "submit_manifestazione_interesse_v2" | "admin_decide_interest_v1"> =
  (args: Functions[Name]["Args"]) => PromiseLike<{data: Functions[Name]["Returns"] | null; error: {code: string} | null}>;

type InterestSubmission = {
  profileType: string;
  email: string | null;
  phone: string | null;
  message: string | null;
  ownershipConsent: boolean;
  sharingConsent: boolean;
};

export async function submitInterest(
  write: WriteRpc<"submit_manifestazione_interesse_v2">,
  senderId: string,
  target: InterestTarget,
  submission: InterestSubmission,
) {
  const {data, error} = await write({
    p_sender_user_uuid: senderId,
    p_sender_profile_type: submission.profileType,
    p_target_kind: target.kind,
    p_target_uuid: target.id.toLowerCase(),
    p_target_profile_type: target.kind === "profilo" ? target.profileType : null,
    p_email: submission.email,
    p_phone: submission.phone,
    p_message: submission.message,
    p_ownership_consent: submission.ownershipConsent,
    p_sharing_consent: submission.sharingConsent,
    p_consent_version: INTEREST_CONSENT_VERSION,
  });
  if (error) {
    console.error("[interests] Submission failed", {code: error.code});
    return null;
  }
  return data;
}

export async function decideInterest(
  writeAsAdmin: WriteRpc<"admin_decide_interest_v1">,
  id: string,
  status: Exclude<ModerationStatus, "pending">,
  reason: string,
) {
  const {data, error} = await writeAsAdmin({p_id: id, p_status: status, p_reason: reason.trim() || null});
  if (error?.code === "42501") return "denied";
  if (error?.code === "22023") return "invalid";
  if (!error && (data === "ok" || data === "conflict" || data === "not_found")) return data;
  return "unavailable";
}

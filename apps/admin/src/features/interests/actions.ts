"use server";

import {revalidatePath} from "next/cache";
import {decideInterest as recordInterestDecision} from "@bacheca/backend/interest-writes";
import {verifyAdminContext} from "@/features/auth/server/context";
import {createClient} from "@/lib/supabase/server";
import {INTEREST_REASON_LIMIT, isInterestId} from "./contracts";

export async function decideInterest(id: unknown, status: unknown, reason: unknown) {
  if (!isInterestId(id) || (status !== "approved" && status !== "rejected") || typeof reason !== "string"
    || [...reason].length > INTEREST_REASON_LIMIT || (status === "rejected") !== Boolean(reason.trim())) return "invalid";
  try {
    const client = await createClient();
    const context = await verifyAdminContext(async () => client);
    if (context.status !== "admin") return context.status === "unavailable" ? "unavailable" : "denied";
    const result = await recordInterestDecision(args => client.rpc("admin_decide_interest_v1", args), id, status, reason);
    if (result === "ok") revalidatePath("/manifestazioni-interesse");
    return result;
  } catch {
    return "unavailable";
  }
}

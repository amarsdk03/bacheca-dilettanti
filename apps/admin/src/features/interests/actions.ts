"use server";

import {revalidatePath} from "next/cache";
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
    const {data, error} = await client.rpc("admin_decide_interest_v1", {p_id: id, p_status: status, p_reason: reason.trim() || null});
    if (error) return error.code === "42501" ? "denied" : error.code === "22023" ? "invalid" : "unavailable";
    if (data === "ok") revalidatePath("/manifestazioni-interesse");
    return data === "ok" || data === "conflict" || data === "not_found" ? data : "unavailable";
  } catch {
    return "unavailable";
  }
}

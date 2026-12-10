import "server-only";

import {createHash} from "node:crypto";
import {AUTH_EMAIL_FLOW, createAuthEmailFlowMetadata} from "@/features/auth/email-flow";
import {getRegistrationEmailIdentity, setAuthEmailFlow} from "@/features/registrati/server/email-identity";
import {createAdminClient} from "@/lib/supabase/admin";
import {createClient, createOtpVerificationClient} from "@/lib/supabase/server";
import {logFailure, withDiagnostics} from "@/server/diagnostics";

type Operation = "registration_send" | "publication_send" | "otp_verify";
type Quota = {status: "allowed"; retryAt: string} |
  {status: "rate_limited"; limit: "daily" | "cooldown"; retryAt: string; message: string};

export async function consumeOtpQuota(email: string, operation: Operation): Promise<Quota> {
  const digest = createHash("sha256").update(email.trim().toLowerCase()).digest("hex");
  const admin = createAdminClient();
  const response = operation === "publication_send"
    ? await admin.rpc("consume_publish_email_otp_request_v1", {p_email_hash: digest})
    : await admin.rpc("consume_otp_attempt_v1", {p_operation: operation, p_email_hash: digest});
  const result = response.data;
  if (response.error || !result || typeof result !== "object" || Array.isArray(result)
    || typeof result.retryAt !== "string" || !Number.isFinite(Date.parse(result.retryAt))) {
    throw new Error("OTP_QUOTA_UNAVAILABLE");
  }
  const retryAt = new Date(result.retryAt).toISOString();
  if (result.status === "allowed") return {status: "allowed", retryAt};
  if (result.status !== "rate_limited" || !["daily","cooldown","window"].includes(String(result.limit))) {
    throw new Error("OTP_QUOTA_INVALID");
  }
  const limit = result.limit === "cooldown" ? "cooldown" : "daily";
  const message = operation === "otp_verify" ? "Troppi tentativi di verifica."
    : limit === "cooldown" ? "Attendi 60 secondi prima di richiedere un nuovo codice." : "Hai raggiunto le 5 richieste nelle ultime 24 ore.";
  return {status: "rate_limited", retryAt, limit, message: message + " Puoi riprovare alle " +
    new Intl.DateTimeFormat("it-IT", {dateStyle: "short", timeStyle: "medium", timeZone: "Europe/Rome"}).format(new Date(retryAt)) + " (ora italiana)."};
}

// The browser receives the same challenge even for identities which use a password
// or have an outstanding confirmation link. Only the mailbox receives the code.
export async function sendOtpChallenge(email: string, operation: "registration_send" | "publication_send", replaceSession = false) {
  return withDiagnostics(() => deliverChallenge(email, operation, replaceSession));
}

async function deliverChallenge(email: string, operation: "registration_send" | "publication_send", replaceSession: boolean) {
  const quota = await consumeOtpQuota(email, operation);
  if (quota.status === "rate_limited") return quota;
  if (replaceSession) {
    const client = await createClient();
    const {error} = await client.auth.signOut({scope: "local"});
    if (error) throw new Error("OTP_SESSION_UNAVAILABLE");
  }
  const accepted = {status: "sent" as const, retryAt: quota.retryAt,
    message: "Inserisci il codice ricevuto via email. Se hai già un link di conferma, aprilo. Se hai già un account, accedi."};
  try {
    const identity = await getRegistrationEmailIdentity(email);
    if (identity.status === "registered" || identity.status === "signup_pending") return accepted;
    const flow = operation === "registration_send" ? AUTH_EMAIL_FLOW.REGISTRATION_OTP : AUTH_EMAIL_FLOW.ANNOUNCEMENT_OTP;
    if (identity.status === "recovery_required") await setAuthEmailFlow(identity.authUserId, flow);
    const client = await createClient();
    const {error} = await client.auth.signInWithOtp({email, options: {
      shouldCreateUser: identity.status === "new_email", data: createAuthEmailFlowMetadata(flow),
    }});
    if (error) logFailure(operation, "OTP_DELIVERY_FAILED");
  } catch {
    logFailure(operation, "OTP_DELIVERY_FAILED");
  }
  return accepted;
}

export async function verifyEmailCode(email: string, code: string) {
  return withDiagnostics(() => verifyCode(email, code));
}

async function verifyCode(email: string, code: string) {
  try {
    const quota = await consumeOtpQuota(email, "otp_verify");
    if (quota.status === "rate_limited") return {status: quota.status, message: quota.message, retryAt: quota.retryAt};
    const {client, commit} = await createOtpVerificationClient();
    const {data, error} = await client.auth.verifyOtp({email, token: code, type: "email"});
    if (error) {
      if (error.code === "over_request_rate_limit") return {status: "rate_limited" as const, message: "Troppi tentativi. Riprova tra poco."};
      if (error.status && error.status >= 500) throw new Error("OTP_AUTH_UNAVAILABLE");
      return {status: "invalid" as const, message: "Il codice è scaduto o non è valido. Richiedine uno nuovo."};
    }
    let keepSession = false;
    try {
      if (!data.session || !data.user?.email_confirmed_at || data.user.email?.toLowerCase() !== email) {
        throw new Error("OTP_IDENTITY_MISMATCH");
      }
      const identity = await getRegistrationEmailIdentity(email);
      if (identity.status === "new_email" || identity.authUserId !== data.user.id) throw new Error("OTP_IDENTITY_MISMATCH");
      if (identity.status !== "recovery_required") {
        return {status: "already_registered" as const, message: "Questa email è già registrata. Accedi al tuo account."};
      }
      commit();
      keepSession = true;
      return {status: "verified" as const, email, message: "Indirizzo email verificato."};
    } finally {
      if (!keepSession) await client.auth.signOut({scope: "local"});
    }
  } catch {
    logFailure("otp_verify", "VERIFICATION_UNAVAILABLE");
    return {status: "error" as const, message: "Non è stato possibile verificare il codice. Riprova tra poco."};
  }
}

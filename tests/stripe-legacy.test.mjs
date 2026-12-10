import assert from "node:assert/strict";
import {createRequire} from "node:module";
import {test} from "node:test";
import {adminServerLoader} from "./helpers/admin-server-loader.mjs";
import {listId} from "./helpers/admin-announcements-fixture.mjs";
import {stripeLegacyFixture} from "./helpers/stripe-legacy-fixture.mjs";

const {NextRequest, NextResponse} = createRequire(import.meta.url)("next/server");
const completed = "checkout.session.completed";
const succeeded = "checkout.session.async_payment_succeeded";
const failed = "checkout.session.async_payment_failed";
const expired = "checkout.session.expired";

async function redirect(response) {
  const result = await response;
  assert.equal(result.status, 303);
  assert.equal(result.headers.get("cache-control"), "no-store");
  return new URL(result.headers.get("location"));
}

test("legacy Stripe routes reconcile signed local events through the Web RPCs", async t => {
  const f = await stripeLegacyFixture(t);
  const send = async (type, object, eventId, status = 200) => {
    const response = await f.webhook(f.eventRequest(type, object, eventId));
    assert.equal(response.status, status);
    if (status === 200) assert.deepEqual(await response.json(), {received: true});
  };
  await t.test("signature and configuration precede event validation, persistence and cache invalidation", async () => {
    const draft = await f.seed(8001);
    const original = await f.state(draft);
    const session = f.sessionFor(draft);
    const signed = f.eventRequest(completed, session);
    const body = await signed.text();
    const post = headers => new Request(signed.url, {method: "POST", headers, body: body.trimEnd() + "\n"});
    assert.equal((await f.webhook(post({}))).status, 503);
    assert.equal((await f.webhook(post(signed.headers))).status, 400);
    const secret = f.env.STRIPE_WEBHOOK_SECRET;
    try {
      delete f.env.STRIPE_WEBHOOK_SECRET;
      assert.equal((await f.webhook(f.eventRequest(completed, session))).status, 503);
    } finally {f.env.STRIPE_WEBHOOK_SECRET = secret;}
    await send("customer.updated", {id: "cus_fixture"});
    await send(completed, {...session, integration_identifier: "unrelated"});
    await send(completed, {...session, currency: "usd"}, "evt_currency", 400);
    await send(completed, {...session, amount_subtotal: 800}, "evt_subtotal", 400);
    await send(completed, {...session, client_reference_id: listId(999)}, "evt_reference", 400);
    assert.deepEqual(f.rpcCalls, []);
    assert.deepEqual(f.providerCalls, []);
    assert.deepEqual(f.invalidations, []);
    assert.deepEqual(await f.state(draft), original);
    await f.h.db.query("update private.announcement_submission set stripe_price_id='price_other' where submission_id=$1", [draft.submission]);
    const before = await f.state(draft);
    await send(completed, session, "evt_db", 500);
    assert.equal(f.rpcCalls.at(-1).name, "record_priority_checkout_event_v1");
    assert(f.rpcCalls.at(-1).error);
    assert.deepEqual(f.invalidations, []);
    assert.deepEqual(await f.state(draft), before);
  });

  await t.test("only the owner can start or complete a matching session; open checkout is reused", async () => {
    const draft = await f.seed(8002);
    const other = await f.seed(8099, true);
    const otherBefore = await f.state(other);
    assert.equal((await f.complete(other, "cs_test_other")).status, 404);
    const original = await f.state(draft);
    f.asOther(true);
    assert.equal((await f.complete(other, "cs_test_other")).status, 409);
    assert.equal((await redirect(f.create(draft))).searchParams.get("reason"), "not-found");
    assert.equal((await f.complete(draft, "cs_test_other")).status, 404);
    f.asOther(false);
    assert.equal((await f.complete(draft, "cs_test_other")).status, 409);
    assert.deepEqual(f.providerCalls, []);
    assert.deepEqual(await f.state(draft), original);

    f.price.unit_amount = 800;
    assert.equal((await redirect(f.create(draft))).searchParams.get("reason"), "price");
    assert.deepEqual(f.providerCalls.map(([name]) => name), ["price"]);
    assert.deepEqual(await f.state(draft), original);
    f.price.unit_amount = 799;
    const url = await redirect(f.create(draft));
    const receipt = await f.state(draft);
    assert.equal(receipt.total, 799);
    assert.equal(receipt.attempt, 1);
    assert.equal(receipt.status, "in_attesa_pagamento");
    assert.equal((await redirect(f.create(draft))).href, url.href);
    assert.equal(f.providerCalls.filter(([name]) => name === "create").length, 1);
    const session = f.sessions.get(receipt.session);
    Object.assign(session, {status:"complete", payment_status:"paid", payment_intent:"pi_browser_first", amount_total:499});
    const response = await f.complete(draft, session.id);
    assert.equal(response.status, 200);
    assert.equal((await response.json()).completed, true);
    const paid = await f.state(draft);
    assert(paid.paid);
    assert.equal(paid.total, 499);
    assert.equal(paid.status, "in_revisione");
    await send(completed, session);
    assert.deepEqual(await f.state(draft), paid);
    const calls = f.providerCalls.length;
    assert.equal((await redirect(f.create(draft))).pathname, "/pubblica-annuncio/conferma");
    assert.equal(f.providerCalls.length, calls);
    assert.deepEqual(await f.state(other), otherBefore);
  });

  await t.test("receipt write outage after remote creation reuses the same key on retry", async () => {
    const draft = await f.seed(8003);
    const before = await f.state(draft);
    const rpc = "public.record_priority_checkout_session_v1(uuid,uuid,text,text,integer,integer,text,text,integer)";
    const start = f.providerCalls.length;
    await f.h.db.exec(`revoke execute on function ${rpc} from service_role`);
    try {
      assert.equal((await redirect(f.create(draft))).searchParams.get("reason"), "database");
      assert.deepEqual(await f.state(draft), before);
    } finally {
      await f.h.db.exec(`grant execute on function ${rpc} to service_role`);
    }
    const url = await redirect(f.create(draft));
    const calls = f.providerCalls.slice(start).filter(([name]) => name === "create");
    assert.equal(calls.length, 2);
    assert.equal(calls[0][1], `priority-announcement-hosted-v1-${draft.submission}-price_local-1`);
    assert.equal(calls[0][1], calls[1][1]);
    const receipt = await f.state(draft);
    assert.equal(receipt.attempt, 1);
    assert.equal(url.pathname, "/fixture/" + receipt.session);
  });

  await t.test("missing receipt and superseded sessions are acknowledged; replay after receipt can settle", async () => {
    const draft = {id: listId(8004), submission: listId(18004)};
    const session = f.sessionFor(draft, {integration_identifier:"custom_embedded_web_0001"});
    await send(completed, session, "evt_early");
    assert.deepEqual(f.rpcCalls.at(-1).result, {status:"ignored", reason:"not_found"});
    assert.equal(await f.state(draft), undefined);
    await f.seed(8004);
    assert.equal((await f.state(draft)).paid, null);
    await send(completed, session, "evt_early");
    const paid = await f.state(draft);
    assert(paid.paid);
    assert.equal(paid.session, session.id);
    assert.equal(paid.attempt, 0);
    assert.equal(paid.status, "in_revisione");
    await send(completed, session, "evt_early");
    assert.deepEqual(await f.state(draft), paid);
    const calls = f.providerCalls.length;
    const response = await f.complete(draft, session.id);
    assert.equal(response.status, 200);
    assert.equal((await response.json()).completed, true);
    assert.equal(f.providerCalls.length, calls);
    await send(succeeded, {...session, id:"cs_test_stale"});
    assert.deepEqual(f.rpcCalls.at(-1).result, {status:"ignored", reason:"stale_session"});
    assert.deepEqual(await f.state(draft), paid);
  });

  await t.test("async failure, delayed completion, explicit retry, stale success and late expiry", async () => {
    const draft = await f.seed(8005);
    await redirect(f.create(draft));
    const initial = await f.state(draft);
    const session = f.sessionFor(draft, {id:initial.session, payment_status:"unpaid"});
    await send(completed, session);
    let receipt = await f.state(draft);
    assert.equal(receipt.checkout, "complete");
    assert.equal(receipt.paid, null);
    await send(failed, session);
    await send(completed, session);
    receipt = await f.state(draft);
    assert.equal(receipt.checkout, "async_payment_failed");
    assert.equal(receipt.status, "in_attesa_pagamento");
    const calls = f.providerCalls.length;
    assert.equal((await redirect(f.create(draft))).searchParams.get("result"), "failed");
    assert.equal(f.providerCalls.length, calls);
    await redirect(f.create(draft, true));
    const retry = await f.state(draft);
    assert.equal(retry.attempt, 2);
    assert.notEqual(retry.session, initial.session);
    await send(succeeded, {...session, payment_status:"paid"});
    assert.equal(f.rpcCalls.at(-1).result.reason, "stale_session");
    assert.deepEqual(await f.state(draft), retry);
    const current = f.sessionFor(draft, {id:retry.session, status:"expired", payment_status:"unpaid", payment_intent:"pi_second_attempt"});
    await send(expired, current);
    assert.equal((await f.state(draft)).checkout, "expired");
    await send(succeeded, {...current, status:"complete", payment_status:"paid"});
    const paid = await f.state(draft);
    assert.equal(paid.checkout, "complete");
    assert.equal(paid.payment, "paid");
    assert(paid.paid);
    assert.equal(paid.intent, session.payment_intent);
    await send("refund.created", {id:"re_second", payment_intent:current.payment_intent, amount:799, currency:"eur", status:"succeeded"});
    assert.equal(f.rpcCalls.at(-1).result.reason, "not_found");
    assert.deepEqual(await f.state(draft), paid);
    await send(expired, current);
    await send(failed, session);
    assert.deepEqual(await f.state(draft), paid);
  });

  await t.test("paid webhook arrives while the creating request still holds an open session response", async () => {
    const draft = await f.seed(8008);
    let early;
    f.duringCreate(async session => {
      await send(completed, {...session, status:"complete", payment_status:"paid", payment_intent:"pi_inflight"});
      early = await f.state(draft);
    });
    try {await redirect(f.create(draft));} finally {f.duringCreate(undefined);}
    const late = await f.state(draft);
    assert.equal(early.checkout, "complete");
    assert.equal(early.payment, "paid");
    assert(early.paid);
    assert.equal(late.session, early.session);
    assert.equal(late.attempt, 1);
    assert.equal(late.paid, early.paid);
    assert.equal(late.status, "in_revisione");
    assert.equal(late.checkout, "open");
    assert.equal(late.payment, "unpaid");
  });

  await t.test("zero-total checkout reflects Stripe payment status; the current overload respects an Admin hold", async () => {
    const draft = await f.seed(8006);
    const session = f.sessionFor(draft, {amount_total:0, payment_status:"no_payment_required", payment_intent:null});
    await send(completed, session);
    let receipt = await f.state(draft);
    assert.equal(receipt.total, 0);
    assert.equal(receipt.payment, "no_payment_required");
    assert.equal(receipt.paid, null);
    assert.equal(receipt.status, "in_attesa_pagamento");
    const detail = await f.h.detail(draft.id);
    assert.equal((await f.h.moderate(draft.id, "hide", detail.contentFingerprint, "Verifica bozza legacy")).status, "ok");
    await send(succeeded, {...session, payment_status:"paid"});
    receipt = await f.state(draft);
    assert(receipt.paid && receipt.held && receipt.hidden);
    assert.equal(receipt.total, 0);
    assert.equal(receipt.status, "in_revisione");
    assert.equal(receipt.required, null);
  });

  await t.test("early refunds, partial sums, full refund replay and out-of-order refund statuses", async () => {
    const draft = await f.seed(8007);
    const session = f.sessionFor(draft, {amount_total:599});
    const refund = {id:"re_full", payment_intent:session.payment_intent, amount:599, currency:"eur", status:"succeeded"};
    const initial = await f.state(draft);
    await send("refund.created", refund, "evt_early_refund");
    assert.equal(f.rpcCalls.at(-1).result.reason, "not_found");
    assert.deepEqual(await f.state(draft), initial);
    await send(completed, session);
    const paid = await f.state(draft);
    assert.equal(paid.refunded, null);
    for (const [id, amount] of [["re_part_a", 200], ["re_part_a", 200], ["re_part_b", 399]]) {
      await send("refund.created", {...refund, id, amount}, "evt_" + id);
      assert.equal(f.rpcCalls.at(-1).result.reason, "not_full_refund");
      assert.deepEqual(await f.state(draft), paid);
    }
    await send("refund.created", {...refund, status:"pending"});
    let row = await f.state(draft);
    assert.equal(row.refund_status, "pending");
    assert.equal(row.refunded, null);
    await send("refund.failed", {...refund, status:"failed"});
    row = await f.state(draft);
    assert.equal(row.refund_status, "failed");
    assert.equal(row.refunded, null);
    await send("refund.created", refund, "evt_early_refund");
    const settled = await f.state(draft);
    assert(settled.refunded);
    assert.equal(settled.refund, refund.id);
    assert.equal(settled.refund_status, "succeeded");
    assert.equal(settled.level, "gratuito");
    assert.equal(settled.active, false);
    assert.equal(settled.paid, paid.paid);
    await send("refund.created", refund, "evt_early_refund");
    assert.deepEqual(await f.state(draft), settled);
    await send(completed, session);
    assert.deepEqual(await f.state(draft), settled);
    await send("refund.failed", {...refund, status:"failed"});
    assert.deepEqual(await f.state(draft), {...settled, refund_status:"failed"});
    const calls = f.providerCalls.length;
    assert.equal((await redirect(f.create(draft))).searchParams.get("reason"), "refunded");
    assert.equal(f.providerCalls.length, calls);
    f.sessions.set(session.id, session);
    const response = await f.complete(draft, session.id);
    assert.equal(response.status, 200);
    assert.equal((await response.json()).completed, true);
    assert.deepEqual(await f.state(draft), {...settled, refund_status:"failed"});
  });
  await t.test("payment after rejection marks the manual refund once; the signed refund settles it", async () => {
    const draft = await f.seed(8009);
    await f.h.db.query("update public.annuncio set stato_annuncio='rifiutato' where uuid=$1", [draft.id]);
    const original = await f.state(draft);
    assert.equal(original.required, null);
    const session = f.sessionFor(draft);
    const calls = f.providerCalls.length;
    await send(completed, session);
    const pending = await f.state(draft);
    assert(pending.required && pending.paid);
    assert.equal(pending.refunded, null);
    assert.equal(pending.status, "rifiutato");
    await send(completed, session);
    assert.deepEqual(await f.state(draft), pending);
    await send("refund.updated", {id:"re_rejected", payment_intent:session.payment_intent, amount:799, currency:"eur", status:"succeeded"});
    const settled = await f.state(draft);
    assert(settled.refunded);
    assert.equal(settled.required, pending.required);
    assert.equal(settled.level, "gratuito");
    assert.equal(settled.status, "rifiutato");
    assert.equal(f.providerCalls.length, calls);
  });
  await t.test("legacy checkout origin accepts a non-HTTP protocol", () => {
    const original = f.env.NEXT_PUBLIC_SITE_URL;
    try {
      f.env.NEXT_PUBLIC_SITE_URL = "ftp://example.invalid/path";
      assert.equal(f.service.getCheckoutSiteUrl(), "ftp://example.invalid");
      f.env.NEXT_PUBLIC_SITE_URL = "not a URL";
      assert.throws(f.service.getCheckoutSiteUrl, f.service.StripeCheckoutConfigurationError);
    } finally {f.env.NEXT_PUBLIC_SITE_URL = original;}
  });
});

test("the Web proxy applies maintenance and the password gate before webhook dispatch", async () => {
  const url = "http://127.0.0.1:3100/api/stripe/webhook";
  for (const [maintenance, gate, expected] of [[false,false,"pass"], [false,true,"redirect"], [true,false,"rewrite"], [true,true,"rewrite"]]) {
    const load = adminServerLoader({env: {NEXT_PUBLIC_MAINTENANCE_MODE:String(maintenance), SITE_ACCESS_RESTRICTED:String(gate)},
      dependencies: {"next/server":{NextResponse}, "@/lib/supabase/proxy":{updateSession: async () => NextResponse.next()},
        "@/lib/site-access":{verifySiteAccessToken: async () => false, SITE_ACCESS_COOKIE:"bd_site_access"}}});
    const response = await load("apps/web/src/proxy.ts").default(new NextRequest(url, {method:"POST"}));
    if (expected === "redirect") {
      assert.equal(response.status, 307);
      assert.equal(new URL(response.headers.get("location")).pathname, "/accesso");
    } else if (expected === "rewrite") {
      assert.equal(new URL(response.headers.get("x-middleware-rewrite")).pathname, "/in-manutenzione");
    } else assert.equal(response.headers.get("x-middleware-next"), "1");
  }
});

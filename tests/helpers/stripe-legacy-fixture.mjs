import assert from "node:assert/strict";
import {createRequire} from "node:module";
import {createTrashFixture} from "./admin-trash-fixture.mjs";
import {listActor, listClaims, listId} from "./admin-announcements-fixture.mjs";
import {adminServerLoader} from "./admin-server-loader.mjs";

const require = createRequire(import.meta.url);
const Stripe = require("stripe");
const {NextResponse} = require("next/server");
const webhookSecret = "whsec_local_fixture_only";
const priceId = "price_local";
const origin = "http://127.0.0.1:3100";
const webhooks = new Stripe("sk_test_local_fixture_only").webhooks;
const checkoutModule = "@/features/pubblica-annuncio/server/stripe-checkout";
const signatures = {
  get_owned_priority_checkout_v1: "uuid",
  record_priority_checkout_session_v1: "uuid,uuid,text,text,integer,integer,text,text,integer",
  record_priority_checkout_event_v1: "uuid,uuid,text,text,integer,integer,text,text,text,boolean",
  record_priority_refund_v1: "text,text,text,integer,text",
};

export async function stripeLegacyFixture(t) {
  const h = await createTrashFixture();
  t.after(() => h.db.close());
  await h.reset();
  await h.db.query("insert into auth.users(id,email,email_confirmed_at) values ($1,'other@example.test',now())", [listId(3)]);
  await h.db.query("insert into public.utente(utente_uuid,auth_user_uuid,tipologia_utente,indirizzo_email) values ($1,$2,'Utente','other@example.test')", [listId(103),listId(3)]);
  await h.db.query("insert into auth.sessions(id,user_id) values($1,$2)", [listId(503), listId(3)]);
  await h.db.query("update public.utente set registrato_il=now() where utente_uuid in ($1,$2)", [listActor.authorId, listId(103)]);
  await h.db.query("insert into public.profilo(uuid,uuid_utente) values($1,$2)", [listId(203),listId(103)]);
  for (const [name, types] of Object.entries(signatures)) {
    const role = name === "get_owned_priority_checkout_v1" ? "authenticated" : "service_role";
    await h.db.exec(`revoke all on function public.${name}(${types}) from public,anon,authenticated,service_role;
      grant execute on function public.${name}(${types}) to ${role}`);
  }

  let actor = 2;
  const rpcCalls = [], providerCalls = [], invalidations = [];
  const sessions = new Map(), idempotentSessions = new Map();
  const price = {active: true, type: "one_time", currency: "eur", unit_amount: 799};
  let onCreate;
  const provider = {
    webhooks,
    prices: {retrieve(id) {providerCalls.push(["price", id]); return {...price};}},
    checkout: {sessions: {
      async create(params, {idempotencyKey}) {
        providerCalls.push(["create", idempotencyKey]);
        let session = idempotentSessions.get(idempotencyKey);
        if (!session) {
          const id = "cs_test_local_" + (sessions.size + 1);
          session = {...params, id, url: origin + "/fixture/" + id, currency: "eur", amount_subtotal: 799,
            amount_total: 799, status: "open", payment_status: "unpaid", payment_intent: null};
          sessions.set(id, session);
          idempotentSessions.set(idempotencyKey, session);
          if (onCreate) await onCreate({...session});
        }
        return {...session};
      },
      retrieve(id) {providerCalls.push(["retrieve", id]); assert(sessions.has(id)); return {...sessions.get(id)};},
      expire(id) {providerCalls.push(["expire", id]); sessions.get(id).status = "expired";},
    }},
  };
  // Solo le quattro firme Web possono raggiungere PostgreSQL, con il ruolo dell'ingresso.
  const client = role => ({async rpc(name, args) {
    assert(Object.hasOwn(signatures, name));
    const names = Object.keys(args);
    assert(names.every(key => /^p_[a-z_]+$/.test(key)));
    const bindings = names.map((key, index) => `${key} => $${index + 1}`).join(", ");
    const claims = role === "authenticated" ? listClaims({sub: listId(actor), session_id: listId(500 + actor)}) : {role};
    try {
      const {rows} = await h.callAs(role, claims, `select public.${name}(${bindings}) as result`, Object.values(args));
      rpcCalls.push({name, role, result: rows[0].result});
      return {data: rows[0].result, error: null};
    } catch (error) {
      rpcCalls.push({name, role, error: error.code});
      return {data: null, error: {code: error.code}};
    }
  }});
  const env = {STRIPE_SECRET_KEY: "sk_test_local_fixture_only", STRIPE_WEBHOOK_SECRET: webhookSecret,
    STRIPE_ANNUNCIO_PRIORITARIO_PRICE_ID: priceId, NEXT_PUBLIC_SITE_URL: origin};
  const dependencies = {
    stripe: {default: class {constructor() {return provider;}}},
    "@/lib/supabase/admin": {createAdminClient: () => client("service_role")},
    "@/lib/supabase/server": {createClient: async () => client("authenticated")},
    "next/server": {NextResponse},
    "next/cache": {revalidatePath: path => invalidations.push(path)},
  };
  const load = adminServerLoader({dependencies, env});
  const service = load("apps/web/src/features/pubblica-annuncio/server/stripe-checkout.ts");
  dependencies[checkoutModule] = service;
  const route = path => load(`apps/web/src/app/api/${path}/route.ts`).POST;
  const create = route("create-checkout-session");
  const complete = route("complete-checkout-session");
  const webhook = route("stripe/webhook");
  const seed = async (n, otherOwner = false) => {
    const id = listId(n), submission = listId(n + 10000);
    await h.insert(n, {status: "in_attesa_pagamento", private: true, profileId: otherOwner ? listId(203) : listActor.profileId});
    await h.child(id, "annuncio_giocatore");
    const user = otherOwner ? listId(103) : listActor.authorId;
    await h.db.query("update public.annuncio set livello_annuncio='prioritario', creato_da=$2 where uuid=$1", [id,user]);
    await h.db.query("insert into private.announcement_submission(submission_id,announcement_id,utente_id,requested_visibility) values($1,$2,$3,'prioritario')", [submission,id,user]);
    return {id, submission};
  };
  const state = async draft => (await h.db.query(`select stripe_checkout_session_id as session, stripe_checkout_attempt as attempt,
    stripe_checkout_status as checkout, stripe_payment_status as payment, stripe_payment_intent_id as intent,
    stripe_amount_total as total, paid_at::text as paid, refunded_at::text as refunded, refund_required_at::text as required,
    stripe_refund_id as refund, stripe_refund_status as refund_status, stato_annuncio as status,
    livello_annuncio as level, nascosto as hidden, oscurato_da_admin as held, privato as private, priorita_attiva as active
    from private.announcement_submission s join public.annuncio a on a.uuid=s.announcement_id where s.submission_id=$1`,
    [draft.submission])).rows[0];
  const sessionFor = (draft, overrides = {}) => ({
    id: "cs_test_" + draft.id.replaceAll("-", ""), metadata: {announcement_id: draft.id, submission_id: draft.submission, price_id: priceId},
    integration_identifier: "hosted_web_0001", client_reference_id: draft.submission, mode: "payment",
    currency: "eur", amount_subtotal: 799, amount_total: 799, status: "complete", payment_status: "paid",
    payment_intent: "pi_" + draft.submission, ...overrides,
  });
  const eventRequest = (type, object, eventId = "evt_local") => {
    const payload = JSON.stringify({id: eventId, object: "event", type, data: {object}}, null, 2);
    const signature = webhooks.generateTestHeaderString({payload, secret: webhookSecret});
    return new Request(origin + "/api/stripe/webhook", {method:"POST", headers:{"stripe-signature":signature}, body:payload});
  };
  return {
    h, env, service, price, sessions, providerCalls, rpcCalls, invalidations, state, seed, sessionFor, eventRequest, webhook,
    asOther(value) {actor = value ? 3 : 2;},
    duringCreate(callback) {onCreate = callback;},
    create: (draft, retry = false) => create(new Request(origin + "/api/create-checkout-session", {
      method: "POST", body: new URLSearchParams({announcementId: draft.id, retry: retry ? "1" : "0"}),
    })),
    complete: (draft, sessionId) => complete(new Request(origin + "/api/complete-checkout-session", {
      method: "POST", body: JSON.stringify({announcementId: draft.id, sessionId}),
    })),
  };
}

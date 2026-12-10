import {announcementKey, images} from "./helpers/media-fixtures.mjs";
import assert from "node:assert/strict";
import {createRequire} from "node:module";
import {test} from "node:test";
import {compareContracts, operations, readSpec, responseSchema, routeMethods, validateSchema} from "../scripts/ci/http-contracts.mjs";
import {adminServerLoader} from "./helpers/admin-server-loader.mjs";
import validateWebLookup from "../contracts/http/generated/web-team-lookup.ts";
import validateAdminLookup from "../contracts/http/generated/admin-team-lookup.ts";

const require = createRequire(import.meta.url);
const {NextRequest, NextResponse} = require("next/server");
const Stripe = require("stripe");
const id = "f0000000-0000-4000-8000-000000000001";
const timestamp = "2026-12-01T10:00:00Z";
const remote = "https://example.test";
const team = {profileId: id, name: "Società fixture", anonymousName: false, imageUrl: null, location: null};
const page = {items: [], hasMore: false};
const noQuery = () => assert.fail("Untrusted request reached a service");
const unavailable = () => { throw new Error("Synthetic transport failure"); };
const ctx = {params: Promise.resolve({id})};
const account = {utenteId: id, registeredAt: timestamp};
const specs = {web: await readSpec("web"), admin: await readSpec("admin")};
const exercised = {web: new Set(), admin: new Set()};

function route(app, path, dependencies, env = {}) {
  const load = adminServerLoader({dependencies: {"next/server": {NextResponse}, "next/cache": {revalidatePath() {}}, ...dependencies}, env});
  const file = path.replaceAll(/\{([^}]+)\}/g, "[$1]");
  return load(`apps/${app}/src/app${file}/route.ts`);
}

async function check(app, method, path, response, status) {
  const operation = specs[app].paths[path][method.toLowerCase()];
  exercised[app].add(method.toLowerCase() + " " + path);
  assert.equal(response.status, status, operation.operationId);
  const expected = operation.responses[status];
  assert(expected, `${operation.operationId} HTTP ${status}`);
  for (const [name, header] of Object.entries(expected.headers ?? {})) {
    const value = response.headers.get(name);
    if (header.required) assert.notEqual(value, null, name);
    assert(validateSchema(header.schema, value), `${operation.operationId}: ${name} = ${value}`);
  }
  if (!expected.content) {
    assert.equal(await response.text(), "");
    return null;
  }
  const mime = response.headers.get("content-type")?.split(";")[0];
  const schema = responseSchema(operation, status, mime);
  assert(schema, `${operation.operationId}: ${mime}`);
  if (mime.startsWith("image/")) {
    assert.deepEqual(new Uint8Array(await response.arrayBuffer()), new Uint8Array(images[mime]));
    return null;
  }
  const data = mime === "application/json" ? await response.json() : await response.text();
  assert(validateSchema(schema, data), `${operation.operationId}: ${JSON.stringify(data)}`);
  return data;
}

test("the two lookup contracts preserve query precedence, privileges, headers and result bounds", async () => {
  for (const app of ["web", "admin"]) {
    for (const kind of ["squadre", "tornei"]) {
      const path = "/api/profili/" + kind;
      const calls = [];
      let context = "admin", fail = false;
      const search = async (_reader, q) => { calls.push(q); if (fail) unavailable(); return [team]; };
      const resolve = async (_reader, ids) => { calls.push(ids); return [team]; };
      const {GET} = route(app, path, {
        "@/lib/supabase/admin": {createAdminClient: () => ({})},
        "@/lib/supabase/server": {createClient: async () => ({})},
        "@/lib/supabase/public-profile-lookup": {createPublicProfileLookupClient: () => ({})},
        "@/features/auth/server/context": {verifyAdminContext: async () => ({status: context})},
        "@bacheca/backend/public-team-profiles": {loadPublicTeamProfiles: resolve,
          searchPublicTeamProfiles: search, searchPublicTournamentProfiles: search},
      });
      const input = new NextRequest(remote + path + "?q=Fixture&ids=" + id);
      assert.deepEqual(await check(app, "GET", path, await GET(input), 200), {items: [team]});
      assert.deepEqual(calls.splice(0), [app === "web" && kind === "squadre" ? [id] : "Fixture"]);
      if (app === "admin") {
        context = "anonymous";
        assert.deepEqual(await check(app, "GET", path, await GET(input), 403), {items: []});
        assert.deepEqual(calls, []);
        context = "admin";
      }
      if (app === "web" && kind === "squadre") {
        assert.deepEqual(await check(app, "GET", path, await GET(new NextRequest(remote + path + "?q=x")), 200), {items: []});
        assert.deepEqual(calls, []);
      }
      fail = true;
      assert.deepEqual(await check(app, "GET", path, await GET(new NextRequest(remote + path + "?q=Fixture")),
        app === "web" && kind === "squadre" ? 500 : 503), {items: []});
    }
  }
  for (const validate of [validateWebLookup, validateAdminLookup]) {
    assert(validate({items: [team]}));
    assert(!validate({items: [{...team, profileId: "invalid"}]}));
    assert(!validate({items: [{...team, name: false}]}));
  }
  assert(validateWebLookup({items: Array(20).fill(team)}));
  assert(!validateAdminLookup({items: Array(11).fill(team)}));
});

test("notification handler contracts cover cursors, authorization and service failures", async () => {
  const path = "/api/notifiche";
  let viewer = account, failed = false;
  const {GET} = route("web", path, {
    "@/features/auth/server/queries": {getAuthenticatedViewer: async () => viewer},
    "@/features/notifiche/notification-model": {isNotificationType: t => t === "follower", isNotificationCursor: c => c.id === "7" && c.date === timestamp},
    "@/features/notifiche/server/queries": {getNotifications: async (limit, cursor, type) => {
      assert.deepEqual([limit, cursor, type], [3, {date: timestamp, id: "7"}, "follower"]);
      if (failed) unavailable();
      return {items: [], unreadCount: 1, nextCursor: null};
    }},
  });
  const request = new NextRequest(remote + path + "?limit=3&id=7&type=follower&date=" + encodeURIComponent(timestamp));
  await check("web", "GET", path, await GET(request), 200);
  await check("web", "GET", path, await GET(new NextRequest(remote + path + "?id=7")), 400);
  failed = true;
  await check("web", "GET", path, await GET(request), 503);
  viewer = null;
  await check("web", "GET", path, await GET(request), 401);
});

test("media handlers preserve empty 404s, private cache headers and actual binary bodies", async () => {
  const path = "/api/profili/immagine";
  const buckets = {immagini_profili: "image/webp", immagini_annunci: "image/jpeg", immagini_sponsor: "image/png"};
  const storage = {from: bucket => ({download: async () => ({data: new Blob([images[buckets[bucket]]]), error: null})})};
  const client = {rpc: async () => ({data: id + "/principale/" + id + ".webp", error: null}), storage};
  for (const app of ["web", "admin"]) {
    let authorized = true;
    const {GET} = route(app, path, {
      "@bacheca/announcements/features/annunci/announcement-model": {isValidAnnouncementId: value => value === id},
      "@bacheca/announcements/features/profilo/profile-image": {isProfileImageScope: value => value === "main"},
      "@/features/auth/server/queries": {getAuthenticatedViewer: async () => null,
        requireAdminSession: async () => { if (!authorized) unavailable(); }},
      "@/lib/supabase/admin": {createAdminClient: () => client},
      "@/lib/supabase/server": {createClient: async () => client},
    });
    const input = new Request(remote + path + "?type=main&id=" + id);
    await check(app, "GET", path, await GET(input), 200);
    await check(app, "GET", path, await GET(new Request(remote + path)), 404);
    if (app === "admin") {
      authorized = false;
      await check(app, "GET", path, await GET(input), 404);
    }
  }
  const sponsor = "/api/profili/sponsor";
  const sponsorGet = route("web", sponsor, {
    "@/features/auth/server/queries": {getAuthenticatedViewer: async () => null},
    "@/features/profilo/server/team-sponsors": {loadTeamSponsors: async () => ({items: [{imageId: id, mime: "image/png"}]})},
    "@/features/profilo/team-sponsors": {isSponsorId: value => value === id, TEAM_SPONSOR_BUCKET: "immagini_sponsor"},
    "@/lib/supabase/admin": {createAdminClient: () => client},
  }).GET;
  await check("web", "GET", sponsor, await sponsorGet(new Request(remote + sponsor + `?id=${id}&image=${id}`)), 200);
  await check("web", "GET", sponsor, await sponsorGet(new Request(remote + sponsor)), 404);
  const announcement = "/api/metadata/annuncio-immagine";
  const reader = {storage, rpc: async () => ({data: true}), from: () => ({select() {return this;}, is() {return this;}, eq() {return this;},
    in() {return this;}, maybeSingle: async () => ({data: {media_annuncio: [{formato_media: "image/jpeg", link_media: announcementKey("image/jpeg")}]}})})};
  const announcementGet = route("web", announcement, {
    "@/lib/supabase/server": {createClient: async () => reader},
    "@/lib/supabase/admin": {createAdminClient: () => reader},
    "@/features/category-availability": {availableAnnouncementTypes: ["annuncio_giocatore"]},
    "@/features/annunci/announcement-model": {isValidAnnouncementId: value => value === id},
  }).GET;
  await check("web", "GET", announcement, await announcementGet(new Request(remote + announcement + "?id=" + id)), 200);
  await check("web", "GET", announcement, await announcementGet(new Request(remote + announcement)), 404);
});

test("checkout preserves redirect, JSON and the original signed webhook body", async () => {
  const base = "@/features/pubblica-annuncio/server/stripe-checkout";
  const sessionId = "cs_test_Fixture";
  const deps = {isValidAnnouncementId: value => value === id, isValidCheckoutSessionId: value => value === sessionId,
    getCheckoutSiteUrl: () => remote, getOwnedPriorityCheckoutContext: async () => ({paidAt: timestamp, announcementId: id, checkoutSessionId: sessionId})};
  const create = "/api/create-checkout-session";
  const createPost = route("web", create, {[base]: deps}).POST;
  const redirect = await createPost(new Request(remote + create, {method: "POST", body: new URLSearchParams({announcementId: id})}));
  assert.equal(redirect.headers.get("location"), remote + "/pubblica-annuncio/conferma?id=" + id);
  await check("web", "POST", create, redirect, 303);
  const complete = "/api/complete-checkout-session";
  const completePost = route("web", complete, {[base]: deps}).POST;
  await check("web", "POST", complete, await completePost(new Request(remote + complete, {method: "POST", body: "{"})), 400);
  assert.deepEqual(await check("web", "POST", complete, await completePost(new Request(remote + complete, {method: "POST",
    body: JSON.stringify({announcementId: id, sessionId})})), 200), {completed: true, announcement_id: id});
  class CheckoutConfigurationError extends Error {}
  const unavailablePost = route("web", complete, {[base]: {
    ...deps,
    getOwnedPriorityCheckoutContext: async () => ({announcementId: id, checkoutSessionId: sessionId}),
    getStripeClient() {throw new CheckoutConfigurationError("Synthetic operator detail");},
    StripeCheckoutConfigurationError: CheckoutConfigurationError,
    StripeCheckoutPersistenceError: class extends Error {},
  }}).POST;
  assert.deepEqual(await check("web", "POST", complete, await unavailablePost(new Request(remote + complete, {method: "POST",
    body: JSON.stringify({announcementId: id, sessionId})})), 503),
    {error: "Il pagamento è temporaneamente non disponibile. Riprova più tardi o contatta l’assistenza."});

  const webhook = "/api/stripe/webhook";
  const secret = "whsec_fixture_only";
  const stripe = new Stripe("sk_test_fixture_only");
  const post = route("web", webhook, {[base]: {
    getStripeClient: () => stripe, StripeCheckoutConfigurationError: class extends Error {},
    StripeCheckoutMismatchError: class extends Error {},
  }}, {STRIPE_WEBHOOK_SECRET: secret}).POST;
  const payload = '{\n  "type": "synthetic.ignored", "data": {"object": {}}\n}';
  const signature = stripe.webhooks.generateTestHeaderString({payload, secret});
  const signed = body => new Request(remote + webhook, {method: "POST", headers: {"stripe-signature": signature}, body});
  assert.deepEqual(await check("web", "POST", webhook, await post(signed(payload)), 200), {received: true});
  await check("web", "POST", webhook, await post(signed(JSON.stringify(JSON.parse(payload)))), 400);
  await check("web", "POST", webhook, await post(new Request(remote + webhook, {method: "POST", body: payload})), 503);
});

test("guarded Admin handlers preserve section-specific envelopes and query errors", async () => {
  const base = {"@/lib/supabase/server": {createClient: noQuery}};
  const entries = [
    ["/api/home/summary", "", "200", {createHomeQueries: () => ({summary: async () => ({
      status: "ok", summary: {asOf: timestamp, users: 1, announcements: 2, pending: 0, profits: {available: false}},
    })})}],
    ["/api/home/activity", "", "200", {createHomeQueries: () => ({activity: async () => ({status: "ok", page: {...page, nextCursor: null}})})}],
    ["/api/home/charts", "?metric=profits", "200", {createHomeQueries: () => ({chart: async metric => ({
      status: "ok", chart: {asOf: timestamp, metric, timezone: "Europe/Rome", limitations: [], available: false, reason: "FINANCIAL_SOURCE_NOT_CONFIGURED"},
    })})}],
    ["/api/annunci", "", "200", {createAnnouncementQueries: () => ({list: async () => ({status: "ok", page: {...page, nextCursor: null}})})}],
    ["/api/annunci/{id}", "", "404", {createAnnouncementQueries: () => ({detail: async actual => {
      assert.equal(actual, id); return {status: "not_found", code: "ANNOUNCEMENT_NOT_FOUND"};
    }})}],
  ];
  for (const [path, query, status, service] of entries) {
    const {GET} = route("admin", path, {...base, "./service": service});
    await check("admin", "GET", path, await GET(new Request(remote + path.replace("{id}", id) + query), ctx), Number(status));
    if (!path.includes("{")) await check("admin", "GET", path, await GET(new Request(remote + path + "?unexpected=1"), ctx), 400);
  }
  for (const [path, detail] of [["/api/registro-attivita", false], ["/api/registro-attivita/{id}", true]]) {
    const row = {id, occurredAt: "2026-12-01T10:00:00.123456Z", actor: {authId: id, userId: id, email: null}, action: "auth.login", outcome: "success"};
    let authorized = true;
    const {GET} = route("admin", path, {"@/lib/supabase/server": {createClient: async () => ({
      auth: {getClaims: async () => ({data: authorized ? {claims: {sub: id, session_id: id, role: "authenticated", exp: 4102444800}} : null, error: null})},
      rpc: async (method, args) => {
        if (!detail) {
          assert.equal(method, "admin_list_audit_events_v1");
          return {data: {items: [row], hasMore: false, nextCursor: null}, error: null};
        }
        assert.equal(method, "admin_get_audit_event_v1");
        assert.equal(args.p_id, id);
        return {data: {...row, resourceType: "session", resourceId: null, correlationId: id,
          reason: null, failureCode: null, changes: {}, export: null}, error: null};
      },
    })}});
    const url = remote + path.replace("{id}", id);
    await check("admin", "GET", path, await GET(new Request(url), ctx), 200);
    authorized = false;
    await check("admin", "GET", path, await GET(new Request(url), ctx), 403);
    if (!detail) await check("admin", "GET", path, await GET(new Request(url + "?unexpected=1"), ctx), 400);
  }
  for (const slug of ["utenti", "profili", "segnalazioni", "codici-invito", "distribuzione"]) {
    for (const suffix of ["", "/{id}"]) {
      const path = "/api/" + slug + suffix;
      const service = () => ({list: async () => ({status: "ok", data: page}), detail: async () => ({status: "not_found"})});
      const {GET} = route("admin", path, {...base, "./index": {peopleService: service, communityService: service},
        "@/features/distribution/server": {distributionService: service}});
      const url = remote + path.replace("{id}", id);
      const query = slug === "profili" && suffix ? "?type=squadra" : "";
      await check("admin", "GET", path, await GET(new Request(url + query), ctx), suffix ? 404 : 200);
      await check("admin", "GET", path, await GET(new Request(url + "?offset=1&offset=2"), ctx), 400);
    }
  }
  const path = "/api/annunci/export";
  const csv = "Titolo,Autore\r\nFixture,Autore fixture\r\n";
  const {POST} = route("admin", path, {...base, "@/features/audit/server": {createAdminAuditService: noQuery},
    "./export-service": {createAnnouncementExport: () => async input => {
      assert.equal(input.selection[0].id, id);
      assert.equal(input.query.limit, 30);
      return {status: "ok", csv};
    }},
  });
  const exportRequest = origin => new Request(remote + path, {method: "POST",
    headers: {"content-type": "application/json", origin}, body: JSON.stringify({query: {limit: 30}, selection: [{id, rowFingerprint: "a".repeat(32), authorName: "Fixture"}]})});
  const response = await POST(exportRequest(remote));
  assert.match(response.headers.get("content-disposition"), /^attachment; filename=/);
  assert.equal(await check("admin", "POST", path, response, 200), csv);
  await check("admin", "POST", path, await POST(exportRequest("https://elsewhere.test")), 403);
});

test("every declared method has an HTTP fixture and the compatibility check rejects a changed wire contract", () => {
  for (const [app, spec] of Object.entries(specs)) {
    const methods = operations(spec).map(({method, path}) => method + " " + path).sort();
    assert.deepEqual(methods, routeMethods(app));
    assert.deepEqual([...exercised[app]].sort(), methods);
    const next = structuredClone(spec);
    next.paths["/api/profili/squadre"].get.description = "Revised documentation";
    assert.doesNotThrow(() => compareContracts(spec, next));
    next.paths["/api/profili/squadre"].get.responses[200].headers["Cache-Control"].schema.const = "public";
    assert.throws(() => compareContracts(spec, next), /Existing HTTP contract changed/);
    delete next.paths["/api/profili/squadre"];
    assert.throws(() => compareContracts(spec, next), /Existing HTTP contract changed/);
  }
});

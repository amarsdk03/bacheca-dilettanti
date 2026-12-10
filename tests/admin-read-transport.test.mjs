import assert from "node:assert/strict";
import {test} from "node:test";
import {adminServerLoader} from "./helpers/admin-server-loader.mjs";

const transportModule = "apps/admin/src/features/dashboard/client/read-json.ts";

test("a superseded read discards a late denial before it reaches navigation", async () => {
  let reply;
  const {readAdminJson, ADMIN_READ_STATUS} = adminServerLoader({
    fetch: () => new Promise(resolve => {reply = resolve;}),
  })(transportModule);
  const controller = new AbortController();
  const result = readAdminJson("/api/distribuzione?view=channels", controller.signal, ADMIN_READ_STATUS, "TEST_UNAVAILABLE");
  controller.abort();
  reply(new Response(null, {status: 403}));
  await assert.rejects(result, {name: "AbortError"});
});

test("aborting while reading the body discards a late valid result", async () => {
  let finish;
  const body = new Promise(resolve => {finish = resolve;});
  let reading;
  const started = new Promise(resolve => {reading = resolve;});
  const {readAdminJson, ADMIN_READ_STATUS} = adminServerLoader({
    fetch: async () => ({
      status: 200, headers: new Headers({"Content-Type": "application/json"}),
      json: () => {reading(); return body;},
    }),
  })(transportModule);
  const controller = new AbortController();
  const result = readAdminJson("/api/profili", controller.signal, ADMIN_READ_STATUS, "TEST_UNAVAILABLE");
  await started;
  controller.abort();
  finish({status: "ok", data: []});
  await assert.rejects(result, {name: "AbortError"});
});

test("valid HTTP errors retain their reference and mismatched envelopes fail", async () => {
  const request = new AbortController().signal;
  let response = Response.json({status: "unavailable", correlationId: "fixture"}, {status: 503});
  const {readAdminJson, ADMIN_READ_STATUS} = adminServerLoader({fetch: async () => response})(transportModule);
  assert.deepEqual(await readAdminJson("/api/distribuzione", request, ADMIN_READ_STATUS, "TEST_UNAVAILABLE"), {
    status: "unavailable", body: {status: "unavailable", correlationId: "fixture"},
  });
  response = Response.json({status: "ok"}, {status: 503});
  await assert.rejects(readAdminJson("/api/distribuzione", request, ADMIN_READ_STATUS, "TEST_UNAVAILABLE"), /TEST_UNAVAILABLE/);
});

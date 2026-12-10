import assert from "node:assert/strict";
import {createRequire} from "node:module";
import {test} from "node:test";
import {adminServerLoader} from "./helpers/admin-server-loader.mjs";

const require = createRequire(import.meta.url);
require("next/dist/server/node-environment-baseline");
const {NextRequest, NextResponse} = require("next/server");
const {unstable_doesMiddlewareMatch} = require("next/experimental/testing/server");

const origin = "http://127.0.0.1:3001";
const adminCookie = "bacheca-admin-auth-token.0=fixture-session";
const unavailable = {status: "unavailable", code: "ADMIN_MAINTENANCE"};

function loadProxy(env, updateSession = () => assert.fail("Maintenance must run before session refresh")) {
  return adminServerLoader({
    env,
    dependencies: {"./lib/supabase/proxy": {updateSession}},
  })("apps/admin/src/proxy.ts");
}

test("Admin maintenance uses only the server-side Admin flag and delegates when disabled", async () => {
  const request = new NextRequest(origin + "/annunci", {headers: {cookie: adminCookie}});
  for (const adminFlag of [undefined, "false", "TRUE"]) {
    let calls = 0;
    const sessionResponse = NextResponse.next();
    const {proxy} = loadProxy({ADMIN_MAINTENANCE_MODE: adminFlag, NEXT_PUBLIC_MAINTENANCE_MODE: "true"}, async received => {
      assert.equal(received, request);
      calls++;
      return sessionResponse;
    });
    assert.equal(await proxy(request), sessionResponse);
    assert.equal(calls, 1);
  }
});

test("Admin maintenance returns a non-cacheable page for anonymous and existing sessions", async () => {
  const {proxy} = loadProxy({ADMIN_MAINTENANCE_MODE: "true", NEXT_PUBLIC_MAINTENANCE_MODE: "false"});
  for (const [path, headers] of [
    ["/accesso", {}],
    ["/", {cookie: adminCookie}],
    ["/annunci/crea-annuncio?step=2", {cookie: adminCookie}],
    ["/annunci?_rsc=fixture", {cookie: adminCookie, RSC: "1"}],
  ]) {
    const request = new NextRequest(origin + path, {headers});
    const response = await proxy(request);
    assert.equal(response.status, 503, path);
    assert.equal(response.headers.get("location"), null);
    assert.equal(response.headers.get("set-cookie"), null);
    assert.match(response.headers.get("cache-control"), /no-store/);
    assert.match(response.headers.get("x-robots-tag"), /noindex/);
    assert.match(response.headers.get("content-type"), /^text\/html\b/);
    const html = await response.text();
    assert.match(html, /<h1>Manutenzione in corso<\/h1>/);
    assert.match(html, /<img\b[^>]*src="\/apple-touch-icon\.png"[^>]*alt="Bacheca Dilettanti"/);
  }
});

test("Admin maintenance returns 503 JSON for API calls and writes and omits HEAD bodies", async () => {
  const {proxy} = loadProxy({ADMIN_MAINTENANCE_MODE: "true"});
  for (const [path, method, headers = {}] of [
    ["/api", "GET"],
    ["/api/home/summary", "GET"],
    ["/api/profili/immagine?id=fixture", "GET"],
    ["/api/annunci/export", "POST"],
    ["/api/annunci/fixture", "PATCH"],
    ["/annunci", "POST", {"Next-Action": "fixture-action"}],
    ["/accesso", "POST"],
  ]) {
    const response = await proxy(new NextRequest(origin + path, {method, headers: {cookie: adminCookie, ...headers}}));
    assert.equal(response.status, 503, `${method} ${path}`);
    assert.match(response.headers.get("cache-control"), /no-store/);
    assert.equal(response.headers.get("set-cookie"), null);
    assert.match(response.headers.get("content-type"), /^application\/json\b/);
    assert.deepEqual(await response.json(), unavailable);
  }
  for (const [path, contentType] of [["/annunci", "text/html"], ["/api/home/summary", "application/json"]]) {
    const response = await proxy(new NextRequest(origin + path, {method: "HEAD"}));
    assert.equal(response.status, 503);
    assert.equal(response.headers.get("content-type"), contentType + "; charset=utf-8");
    assert.equal(await response.text(), "");
  }
});

test("the Admin matcher covers pages and APIs and leaves maintenance assets accessible", () => {
  const {config} = loadProxy({});
  const matches = (url, headers) => unstable_doesMiddlewareMatch({config, url, headers});
  for (const path of ["/", "/accesso", "/annunci/crea-annuncio", "/api", "/api/annunci/export", "/api/profili/immagine", "/api/profili/logo.png"]) {
    assert.equal(matches(path), true, path);
  }
  assert.equal(matches("/annunci?_rsc=fixture", {RSC: "1"}), true);
  assert.equal(matches("/annunci", {"Next-Action": "fixture-action"}), true);
  for (const path of ["/apple-touch-icon.png", "/logo.png", "/favicon.ico", "/manifest.json", "/_next/static/chunks/main.js", "/_next/image?url=%2Flogo.png&w=32&q=75"]) {
    assert.equal(matches(path), false, path);
  }
});

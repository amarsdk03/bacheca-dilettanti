import assert from "node:assert/strict";
import {test} from "node:test";
import {fileURLToPath} from "node:url";
import {createClient} from "@supabase/supabase-js";
import {adminServerLoader} from "./helpers/admin-server-loader.mjs";

const service = adminServerLoader()(fileURLToPath(import.meta.resolve("@bacheca/backend/public-team-profiles")));
const visible = "123e4567-e89b-42d3-a456-426614174000";
const hidden = "123e4567-e89b-42d3-a456-426614174001";
function fixture(reply) {
  return createClient("http://127.0.0.1:54321", "fixture", {
    auth: {persistSession: false, autoRefreshToken: false, detectSessionInUrl: false},
    global: {fetch: async input => {
      const url = new URL(input);
      return Response.json(reply(url.pathname.split("/").at(-1), url.searchParams));
    }},
  });
}

test("public team lookup keeps owner, visibility, anonymity and image projection", async () => {
  const client = fixture((table, query) => {
    if (table === "profilo") {
      assert.equal(query.get("nascosto"), "eq.false");
      assert.equal(query.get("uuid_utente"), "not.is.null");
      return [hidden, visible].map(uuid => ({
        uuid, profile_type_state: uuid === hidden ? [] : [{profile_type: "squadra", admin_hidden: false}],
        localita_profilo: [{sottoprofilo: "squadra", citta: "Roma", regione: "Lazio"}],
      }));
    }
    if (table === "profilo_squadra") {
      assert.equal(query.get("nascosto"), "eq.false");
      return [hidden, visible].map(uuid_profilo => ({
        uuid_profilo, id: 1, nome_societa: "Nome riservato", nominativo_anonimo: true,
        categoria_attuale: null, torneo_attuale_nome: null,
      }));
    }
    assert.equal(table, "media_profilo");
    return [{uuid_profilo: visible, sottoprofilo: "squadra", link_media: ""}];
  });
  assert.deepEqual(await service.loadPublicTeamProfiles(client, [visible, hidden, visible, "invalid"]), [{
    profileId: visible, name: "Squadra", anonymousName: true, subprofileId: 1,
    currentCategory: null, tournamentName: null, imageUrl: null, location: "Roma, Lazio",
  }]);
});

test("search enforces minimum length and preserves the public team and tournament filters", async () => {
  const requests = [];
  const client = fixture((table, query) => {
    requests.push(table);
    assert.equal(query.get("nascosto"), "eq.false");
    if (table === "profilo_squadra") {
      assert.equal(query.get("nominativo_anonimo"), "eq.false");
      assert.equal(query.get("nome_societa"), "ilike.%Roma%");
    } else {
      assert.equal(query.get("profilo.nascosto"), "eq.false");
      assert.equal(query.get("profilo.uuid_utente"), "not.is.null");
      assert.equal(query.get("nome_organizzazione"), "ilike.%Roma%");
    }
    return [];
  });
  for (const search of [service.searchPublicTeamProfiles, service.searchPublicTournamentProfiles]) {
    assert.deepEqual(await search(client, "r"), []);
    assert.deepEqual(await search(client, "Roma_%"), []);
  }
  assert.deepEqual(requests, ["profilo_squadra", "profilo_torneo_evento"]);
});

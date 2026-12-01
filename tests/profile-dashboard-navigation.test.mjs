import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {test} from "node:test";
import ts from "typescript";

function loadProfileModule(filename, require) {
	const mod = {exports: {}};
	const {outputText} = ts.transpileModule(readFileSync(new URL(`../apps/web/src/features/profilo/${filename}.ts`, import.meta.url), "utf8"), {
		compilerOptions: {module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022},
	});
	new Function("require", "module", "exports", outputText)(require, mod, mod.exports);
	return mod.exports;
}

const dashboardSection = loadProfileModule("profile-dashboard-section");

test("dashboard URL resolution opens settings for legacy FAQ links and password confirmations", () => {
	const {isDashboardSection, resolveDashboardSection} = dashboardSection;
	assert.equal(resolveDashboardSection("info", false), "impostazioni");
	assert.equal(isDashboardSection("info"), false);
	assert.equal(resolveDashboardSection("salvati", true), "impostazioni");
	assert.equal(resolveDashboardSection("salvati", false), "salvati");
	assert.equal(resolveDashboardSection(undefined, false), "profilo");
});

test("dashboard sections update history immediately and restore on back/forward", () => {
	const previousWindow = globalThis.window;
	const listeners = new Map();
	const entries = [new URL("http://localhost/il-tuo-profilo?sezione=info&extra=1#scheda")];
	let index = 0;
	let state = "impostazioni";
	let cleanup;
	const browser = {
		get location() {return entries[index];},
		addEventListener: (name, listener) => listeners.set(name, listener),
		removeEventListener: (name, listener) => {if (listeners.get(name) === listener) listeners.delete(name);},
		history: {pushState: (_state, _title, href) => {
			entries.splice(index + 1);
			entries.push(new URL(href, entries[index]));
			index++;
		}},
	};
	let mounted = false;
	const profileNavigation = loadProfileModule("useProfileDashboardSection", name => {
		if (name === "./profile-dashboard-section") return dashboardSection;
		assert.equal(name, "react");
		return {
			useState: () => [state, value => {state = value;}],
			useEffect: effect => {if (!mounted) {cleanup = effect(); mounted = true;}},
		};
	});
	globalThis.window = browser;
	const render = () => profileNavigation.useProfileDashboardSection("impostazioni");
	const move = delta => {index += delta; listeners.get("popstate")();};
	try {
		render()[1]("profilo");
		assert.equal(state, "profilo");
		assert.equal(browser.location.search, "?sezione=profilo&extra=1");
		assert.equal(browser.location.hash, "#scheda");
		render()[1]("salvati");
		assert.equal(state, "salvati");
		assert.equal(browser.location.searchParams.get("sezione"), "salvati");
		const length = entries.length;
		render()[1]("salvati");
		render()[1]("info");
		render()[1]("invalid");
		render()[1](null);
		assert.equal(entries.length, length);
		move(-1);
		assert.equal(state, "profilo");
		move(-1);
		assert.equal(state, "impostazioni");
		assert.equal(browser.location.searchParams.get("sezione"), "info");
		move(1);
		assert.equal(state, "profilo");
		move(1);
		assert.equal(state, "salvati");
		for (const search of ["?sezione=unknown", ""]) {
			entries[index] = new URL(`http://localhost/il-tuo-profilo${search}`);
			listeners.get("popstate")();
			assert.equal(state, "profilo");
		}
		entries[index] = new URL("http://localhost/il-tuo-profilo?sezione=salvati&password=aggiornata&extra=1#scheda");
		listeners.get("popstate")();
		assert.equal(state, "impostazioni");
		render()[1]("profilo");
		assert.equal(browser.location.search, "?sezione=profilo&extra=1");
		assert.equal(browser.location.hash, "#scheda");
	} finally {
		cleanup?.();
		assert.equal(listeners.size, 0);
		if (previousWindow === undefined) delete globalThis.window;
		else globalThis.window = previousWindow;
	}
});

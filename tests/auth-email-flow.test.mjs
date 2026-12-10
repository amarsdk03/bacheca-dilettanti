import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import path from "node:path";
import {createRequire} from "node:module";
import {fileURLToPath} from "node:url";
import {test} from "node:test";
import ts from "typescript";

const diagModule = {current:null};
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const tokenHash = "a".repeat(64);
const authCode = "b".repeat(48);
const verifiedUser = {id: "user-1", email_confirmed_at: "2026-09-24T12:00:00Z"};

function loadServerModule(relativePath, dependencies) {
	const file = path.join(root, relativePath);
	const {outputText} = ts.transpileModule(readFileSync(file, "utf8"), {
		fileName: file,
		compilerOptions: {module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022, esModuleInterop: true},
	});
	const loaded = {exports: {}};
	new Function("require", "module", "exports", outputText)((specifier) => {
		if (specifier === "server-only") return {};
		if (specifier === "node:crypto" || specifier === "node:net" || specifier === "node:async_hooks") return createRequire(import.meta.url)(specifier);
		if (specifier === "@/server/diagnostics") return diagModule.current ??= loadServerModule("apps/web/src/server/diagnostics.ts", {});
		if (Object.hasOwn(dependencies, specifier)) return dependencies[specifier];
		if (specifier === "@/features/auth/errors") return loadServerModule("apps/web/src/features/auth/errors.ts", {});
		if (specifier === "@/features/registrati/server/provisioning" || specifier === "./registration-transport") {
			return loadServerModule("apps/web/src/features/registrati/server/" + specifier.split("/").at(-1) + ".ts", dependencies);
		}
		if (specifier.startsWith("@/")) return {};
		throw new Error(`Unexpected dependency: ${specifier}`);
	}, loaded, loaded.exports);
	return loaded.exports;
}

const {isEmailLinkCredentialValue, parseEmailLinkCredential} = loadServerModule("apps/web/src/features/auth/email-link.ts", {});
const {getAuthCallbackUrl, getAuthConfirmUrl, getSiteUrl} = loadServerModule("apps/web/src/features/auth/utils.ts", {});

function recoveryForm(name = "token_hash", value = tokenHash) {
	const formData = new FormData();
	formData.set(name, value);
	return formData;
}

test("Auth email URLs reject missing, malformed and production-localhost origins", () => {
	const originalSiteUrl = process.env.NEXT_PUBLIC_SITE_URL;
	const originalNodeEnv = process.env.NODE_ENV;
	try {
		process.env.NODE_ENV = "production";
		delete process.env.NEXT_PUBLIC_SITE_URL;
		assert.throws(getSiteUrl, /NEXT_PUBLIC_SITE_URL/);
		process.env.NEXT_PUBLIC_SITE_URL = "http://localhost:3000";
		assert.throws(getSiteUrl, /trusted site origin/);
		process.env.NEXT_PUBLIC_SITE_URL = "https://www.bachecadilettanti.it/path";
		assert.throws(getSiteUrl, /trusted site origin/);
		process.env.NEXT_PUBLIC_SITE_URL = "https://www.bachecadilettanti.it/";
		assert.equal(getAuthCallbackUrl(), "https://www.bachecadilettanti.it/auth/callback");
		assert.equal(getAuthConfirmUrl(), "https://www.bachecadilettanti.it/auth/confirm");
		process.env.NODE_ENV = "development";
		process.env.NEXT_PUBLIC_SITE_URL = "http://localhost:3000";
		assert.equal(getAuthCallbackUrl(), "http://localhost:3000/auth/callback");
	} finally {
		if (originalSiteUrl === undefined) delete process.env.NEXT_PUBLIC_SITE_URL;
		else process.env.NEXT_PUBLIC_SITE_URL = originalSiteUrl;
		if (originalNodeEnv === undefined) delete process.env.NODE_ENV;
		else process.env.NODE_ENV = originalNodeEnv;
	}
});

test("email links accept only an unambiguous recovery or signup credential", () => {
	assert.deepEqual(parseEmailLinkCredential({token_hash: tokenHash, type: "recovery"}, "recovery"), {kind: "token_hash", value: tokenHash});
	assert.deepEqual(parseEmailLinkCredential({token_hash: tokenHash, type: "email"}, "email"), {kind: "token_hash", value: tokenHash});
	assert.deepEqual(parseEmailLinkCredential({code: authCode, next: "/reimposta-password"}, "recovery"), {kind: "code", value: authCode});
	assert.deepEqual(parseEmailLinkCredential({code: authCode, type: "recovery"}, "recovery"), {kind: "code", value: authCode});
	assert.equal(parseEmailLinkCredential({token_hash: tokenHash, type: "email"}, "recovery"), null);
	assert.equal(parseEmailLinkCredential({token_hash: tokenHash, code: authCode, type: "recovery"}, "recovery"), null);
	assert.equal(parseEmailLinkCredential({token_hash: [tokenHash], type: "recovery"}, "recovery"), null);
	assert.equal(isEmailLinkCredentialValue("bad/credential"), false);
});

test("recovery verifies the token hash on the server and opens the password form", async () => {
	const calls = [];
	const supabase = {auth: {
		verifyOtp: async (input) => {
			calls.push(input);
			return {data: {user: verifiedUser, session: {access_token: "session"}}, error: null};
		},
		getUser: async () => ({data: {user: verifiedUser}, error: null}),
	}};
	const actions = loadServerModule("apps/web/src/features/auth/server/email-link-actions.ts", {
		"next/cache": {revalidatePath: (...args) => calls.push(args)},
		"next/navigation": {redirect: (destination) => { throw Object.assign(new Error("redirect"), {destination}); }},
		"@/features/auth/email-link": {isEmailLinkCredentialValue},
		"@/lib/supabase/server": {createClient: async () => supabase},
	});
	await assert.rejects(actions.completePasswordRecovery({status: "idle"}, recoveryForm()), (error) => error.destination === "/reimposta-password");
	assert.deepEqual(calls[0], {token_hash: tokenHash, type: "recovery"});
	assert.deepEqual(calls[1], ["/", "layout"]);
});

test("expired recovery links leave an existing session untouched", async () => {
	let signedOut = false;
	const actions = loadServerModule("apps/web/src/features/auth/server/email-link-actions.ts", {
		"next/cache": {},
		"next/navigation": {},
		"@/features/auth/email-link": {isEmailLinkCredentialValue},
		"@/lib/supabase/server": {createClient: async () => ({auth: {
			verifyOtp: async () => ({data: {session: null, user: null}, error: {code: "otp_expired"}}),
			signOut: async () => {signedOut = true;},
		}})},
	});
	const state = await actions.completePasswordRecovery({status: "idle"}, recoveryForm());
	assert.equal(state.status, "error");
	assert.equal(signedOut, false);
});

test("signup confirmation uses email verification rather than recovery verification", async () => {
	let verifiedType;
	const actions = loadServerModule("apps/web/src/features/auth/server/email-link-actions.ts", {
		"next/cache": {revalidatePath: () => {}},
		"next/navigation": {redirect: (destination) => { throw Object.assign(new Error("redirect"), {destination}); }},
		"@/features/auth/email-link": {isEmailLinkCredentialValue},
		"@/lib/supabase/server": {createClient: async () => ({auth: {
			verifyOtp: async (input) => {
				verifiedType = input.type;
				return {data: {user: verifiedUser, session: {access_token: "session"}}, error: null};
			},
			getUser: async () => ({data: {user: verifiedUser}, error: null}),
		}})},
	});
	await assert.rejects(actions.completeSignupConfirmation({status: "idle"}, recoveryForm()), (error) => error.destination === "/il-tuo-profilo");
	assert.equal(verifiedType, "email");
});

test("password reset requests report provider failures without claiming an email was sent", async () => {
	let redirectTo;
	let providerError = {code: "smtp_error"};
	const actions = loadServerModule("apps/web/src/features/auth/server/actions.ts", {
		"next/cache": {},
		"next/navigation": {},
		"@/features/auth/utils": {getAuthCallbackUrl: () => "https://www.bachecadilettanti.it/auth/callback"},
		"@/features/auth/validation": {
			validateEmailPassword: () => ({email: "user@example.com", fieldErrors: {password: "required"}}),
			hasFieldErrors: (errors) => Object.keys(errors).length > 0,
		},
		"@/lib/supabase/server": {createClient: async () => ({auth: {
			resetPasswordForEmail: async (_email, options) => {
				redirectTo = options.redirectTo;
				return {error: providerError};
			},
		}})},
	});
	const failed = await actions.requestPasswordReset({status: "idle"}, recoveryForm("email", "user@example.com"));
	assert.equal(failed.status, "error");
	assert.equal(redirectTo, "https://www.bachecadilettanti.it/auth/callback");
	providerError = null;
	const sent = await actions.requestPasswordReset({status: "idle"}, recoveryForm("email", "user@example.com"));
	assert.equal(sent.status, "success");
});

test("password update rejects a session whose claims and verified user do not match", async () => {
	let updated = false;
	const actions = loadServerModule("apps/web/src/features/auth/server/actions.ts", {
		"next/cache": {},
		"next/navigation": {},
		"@/features/auth/validation": {
			validateNewPassword: () => ({password: "NewLongPassword123", fieldErrors: {}}),
			hasFieldErrors: () => false,
		},
		"@/lib/supabase/server": {createClient: async () => ({auth: {
			getClaims: async () => ({data: {claims: {sub: "other-user"}}, error: null}),
			getUser: async () => ({data: {user: verifiedUser}, error: null}),
			updateUser: async () => {updated = true;},
		}})},
	});
	const result = await actions.updatePassword({status: "idle"}, recoveryForm("password", "NewLongPassword123"));
	assert.equal(result.status, "error");
	assert.equal(updated, false);
});

test("a successful password update returns a registered user to the profile", async () => {
	let updatedPassword;
	const actions = loadServerModule("apps/web/src/features/auth/server/actions.ts", {
		"next/cache": {revalidatePath: () => {}},
		"next/navigation": {redirect: (destination) => { throw Object.assign(new Error("redirect"), {destination}); }},
		"@/features/auth/validation": {
			validateNewPassword: () => ({password: "NewLongPassword123", fieldErrors: {}}),
			hasFieldErrors: () => false,
		},
		"@/lib/supabase/server": {createClient: async () => ({
			auth: {
				getClaims: async () => ({data: {claims: {sub: verifiedUser.id}}, error: null}),
				getUser: async () => ({data: {user: verifiedUser}, error: null}),
				updateUser: async ({password}) => {updatedPassword = password; return {error: null};},
			},
			from: () => ({select: () => ({eq: () => ({maybeSingle: async () => ({data: {registrato_il: "2026-09-24"}, error: null})})})}),
		})},
	});
	await assert.rejects(actions.updatePassword({status: "idle"}, recoveryForm("password", "NewLongPassword123")), (error) => error.destination === "/il-tuo-profilo?password=aggiornata");
	assert.equal(updatedPassword, "NewLongPassword123");
});

test("the recovery template sends the user to the app with a recovery token hash", () => {
	const template = readFileSync(path.join(root, "supabase/templates/recovery.html"), "utf8");
	assert.ok(template.includes('href="{{ .RedirectTo }}?token_hash={{ .TokenHash }}&amp;type=recovery"'));
	assert.equal(template.includes("{{ .ConfirmationURL }}"), false);
});

test("Auth 500 responses retain safe diagnostics without consuming or altering the HTTP response", async t => {
	const messages = [];
	t.mock.method(console, "error", (...args) => messages.push(args));
	const {createAuthDiagnosticFetch} = loadServerModule("apps/web/src/lib/supabase/auth-fetch.ts", {});
	const body = {code: "unexpected_failure", msg: "Database error saving new user user@example.com password=secret-value https://example.com/?token=private-value", token: "never-log-this"};
	let requests = 0;
	const diagnosticFetch = createAuthDiagnosticFetch("https://project.supabase.co", async () => {
		requests++;
		return Response.json(body, {status: 500, headers: {"sb-request-id": "request-id-123"}});
	});
	const response = await diagnosticFetch("https://project.supabase.co/auth/v1/signup?redirect_to=private-url", {method: "POST", body: "password=private-body"});
	assert.equal(response.status, 500);
	assert.deepEqual(await response.json(), body);
	assert.equal(requests, 1); // Never retry signup automatically: it sends emails.
	assert.equal(messages.length, 1);
	const [logged] = messages[0];
	assert.deepEqual(Object.keys(logged).sort(), ["code","correlationId","operation","outcome"]);
	assert.equal(logged.code, "AUTH_HTTP_5XX");
	assert.match(logged.correlationId, /^[0-9a-f-]{36}$/);
	assert.doesNotMatch(JSON.stringify(messages), /Database error|user@example|request-id-123|secret-value|private-value|never-log-this|private-body|private-url/);
});

test("Auth diagnostics tolerate non-JSON gateway errors and ignore other services", async t => {
	const messages = [];
	t.mock.method(console, "error", (...args) => messages.push(args));
	const {createAuthDiagnosticFetch} = loadServerModule("apps/web/src/lib/supabase/auth-fetch.ts", {});
	const diagnosticFetch = createAuthDiagnosticFetch("https://project.supabase.co", async () => new Response("<html>Bad gateway</html>", {status: 502}));
	const response = await diagnosticFetch(new Request("https://project.supabase.co/auth/v1/verify", {method: "POST"}));
	assert.equal(await response.text(), "<html>Bad gateway</html>");
	assert.equal(messages.length, 1);
	assert.equal(messages[0][0].code, "AUTH_HTTP_5XX");
	await diagnosticFetch("https://other.example.com/auth/v1/signup");
	await diagnosticFetch("https://project.supabase.co/rest/v1/utente");
	assert.equal(messages.length, 1);
});

test("signup and recovery links do not claim expiration when the Auth service returns 500", async t => {
	t.mock.method(console, "error", () => {});
	for (const complete of ["completeSignupConfirmation", "completePasswordRecovery"]) {
		let signedOut = false;
		const actions = loadServerModule("apps/web/src/features/auth/server/email-link-actions.ts", {
			"next/cache": {},
			"next/navigation": {},
			"@/features/auth/email-link": {isEmailLinkCredentialValue},
			"@/lib/supabase/server": {createClient: async () => ({auth: {
				verifyOtp: async () => ({data: {user: null, session: null}, error: {name: "AuthRetryableFetchError", status: 500}}),
				signOut: async () => {signedOut = true;},
			}})},
		});
		const result = await actions[complete]({status: "idle"}, recoveryForm());
		assert.equal(result.status, "error");
		assert.match(result.message, /momentaneamente non disponibile/);
		assert.doesNotMatch(result.message, /scaduto/);
		assert.equal(signedOut, false);
	}
});

function signupActions(account, failure = null, completionErrors = []) {
	const calls = [];
	const email = "signup@example.test";
	const actions = loadServerModule("apps/web/src/features/auth/server/actions.ts", {
		"next/cache": {revalidatePath() {}},
		"next/navigation": {redirect: path => {throw Error("redirect " + path);}},
		"@/features/auth/validation": {
			validateRegistration: () => ({email, password: "SecurePassword123", fieldErrors: {}}),
			hasFieldErrors: () => false,
		},
		"@/features/category-availability": {isSuspendedProfile: () => false},
		"@/features/registrati/registration-payload": {PRIMARY_REGISTRATION_PAYLOAD_VERSION: 2},
		"@/features/registrati/server/registration": {parseRegistrationPayload: () => ({version: 2, selectedProfileTypes: ["staff-sportivo"]})},
		"@/features/auth/email-flow": {AUTH_EMAIL_FLOW: {ACCOUNT_SIGNUP: "account_signup"}, createAuthEmailFlowMetadata: () => ({email_flow: "account_signup"})},
		"@/features/auth/server/queries": {getAuthenticatedViewer: async () => account},
		"@/lib/supabase/admin": {createAdminClient: () => ({rpc: async name => {
			calls.push(name); return {data: "intent-token", error: null};
		}})},
		"@/lib/supabase/server": {createClient: async () => ({
			auth: {updateUser: async () => {calls.push("set-password"); return {error: failure};}},
			rpc: async name => {calls.push(name); return {error: completionErrors.shift() ?? null};},
		})},
	});
	return {submit: () => actions.signUpWithPassword({status: "idle"}, new FormData()), calls};
}

test("unverified direct signup always requires email proof before creating an intent", async () => {
	const {submit,calls} = signupActions(null);
	assert.equal((await submit()).reason,"email_verification_required");
	assert.deepEqual(calls,[]);
});

test("registration rejects a mismatched verified email before setting a password", async () => {
	const {submit,calls} = signupActions({viewer:{email:"other@example.test"}});
	assert.equal((await submit()).status,"error");
	assert.deepEqual(calls,[]);
});

test("verified signup completes through the existing account and releases its intent", async () => {
	const {submit,calls} = signupActions({viewer:{email:"signup@example.test"}});
	await assert.rejects(submit,/redirect \/il-tuo-profilo/);
	assert.deepEqual(calls,["prepare_registration_v2","set-password","complete_registration_v1","cancel_registration"]);
});

test("failed verified password setup releases its intent without completing the profile", async () => {
	const {submit,calls} = signupActions({viewer:{email:"signup@example.test"}}, {code:"weak_password"});
	assert.equal((await submit()).status,"error");
	assert.deepEqual(calls,["prepare_registration_v2","set-password","cancel_registration"]);
});

test("retry after a failed completion accepts the existing password and releases both intents", async () => {
	const {submit, calls} = signupActions({viewer: {email: "signup@example.test"}}, {code: "same_password"}, [{code: "fixture_failure"}]);
	const first = await submit();
	assert.equal(first.status, "error");
	assert.equal(first.step, 3);
	await assert.rejects(submit, /redirect \/il-tuo-profilo/);
	const attempt = ["prepare_registration_v2", "set-password", "complete_registration_v1", "cancel_registration"];
	assert.deepEqual(calls, [...attempt, ...attempt]);
});

function otpFixture(status, {quotaError, deliveryError, lookupError} = {}) {
	const calls = [];
	const email = "test@example.test";
	const deps = {
		"@/features/auth/email-flow": loadServerModule("apps/web/src/features/auth/email-flow.ts", {}),
		"@/lib/supabase/admin": {createAdminClient: () => ({rpc: async (name,args) => {
			calls.push([name,args]); return {error: quotaError, data: {status:"allowed",retryAt:"2026-12-05T12:00:00Z"}};
		}})},
		"@/features/registrati/server/email-identity": {
			getRegistrationEmailIdentity: async () => {calls.push(["lookup"]); if (lookupError) throw lookupError; return {status,authUserId:"account"};},
			setAuthEmailFlow: async (...args) => {calls.push(["metadata",...args]);},
		},
		"@/lib/supabase/server": {createClient: async () => ({auth: {
			signInWithOtp: async args => {calls.push(["delivery",args]);return {error: deliveryError};},
			verifyOtp: async () => {calls.push(["verify"]); return {data:{session:{},user:{id:"account",email,email_confirmed_at:"today"}}};},
			signOut: async () => {calls.push(["signOut"]);},
		}})},
	};
	const clients = deps["@/lib/supabase/server"];
	clients.createOtpVerificationClient = async () => ({client: await clients.createClient(),commit:()=>calls.push(["commit"])});
	return {calls,email,...loadServerModule("apps/web/src/features/auth/server/otp.ts",deps)};
}

test("OTP requests give each email identity the same challenge and send only the appropriate code", async () => {
	for (const op of ["registration_send","publication_send"]) {
		const replies = [];
		for (const status of ["new_email","registered","signup_pending","recovery_required"]) {
			const f = otpFixture(status);
			replies.push(await f.sendOtpChallenge(f.email,op));
			assert.equal(f.calls[0][0],op === "registration_send" ? "consume_otp_attempt_v1" : "consume_publish_email_otp_request_v1");
			assert.match(f.calls[0][1].p_email_hash,/^[0-9a-f]{64}$/);
			assert.equal(f.calls[1][0],"lookup");
			const delivery = f.calls.find(([action]) => action === "delivery");
			if (["registered","signup_pending"].includes(status)) assert.equal(delivery,undefined);
			else {
				assert.equal(delivery[1].options.shouldCreateUser,status === "new_email");
				assert.equal(delivery[1].options.data.email_flow,op === "registration_send" ? "registration_otp" : "announcement_otp");
			}
		}
		for (const reply of replies) assert.deepEqual(reply,replies[0]);
		assert.equal(replies[0].status,"sent");
	}
});

test("OTP service failures stop before Auth and identity-specific delivery failures stay private", async t => {
	const logs = [];t.mock.method(console,"error",event => logs.push(event));
	const f = otpFixture("new_email",{quotaError:{message:"secret@example.test"}});
	await assert.rejects(() => f.sendOtpChallenge(f.email,"publication_send",true));
	assert.equal((await f.verifyEmailCode(f.email,"123456")).status,"error");
	assert.equal(f.calls.length,2);
	const failing = otpFixture("new_email",{deliveryError:{message:"secret@example.test 123456"}});
	const registered = otpFixture("registered");
	assert.deepEqual(await failing.sendOtpChallenge(f.email,"registration_send"),await registered.sendOtpChallenge(f.email,"registration_send"));
	assert.doesNotMatch(JSON.stringify(logs),/secret@example|123456/);
});

test("verification shares one counter across flows and clears any unaccepted OTP session", async () => {
	for (const status of ["recovery_required","registered","signup_pending","new_email"]) {
		const f = otpFixture(status);
		const result = await f.verifyEmailCode(f.email,"123456");
		assert.equal(f.calls[0][1].p_operation,"otp_verify");
		assert.equal(result.status,status === "new_email" ? "error" : status === "recovery_required" ? "verified" : "already_registered");
		assert.equal(f.calls.some(([op])=>op === "signOut"),status !== "recovery_required");
		assert.equal(f.calls.some(([op])=>op === "commit"),status === "recovery_required");
	}
});

test("report attribution stops on session errors before reading the anonymous cookie", async () => {
	for (const claims of [
		{data:null,error:{name:"AuthRetryableFetchError"}}, {data:{claims:{}},error:null},
		{data:{claims:{sub:"account"}},error:null}, {data:null,error:{name:"AuthSessionMissingError"}},
	]) {
		let cookiesRead = false;
		const {submitReport} = loadServerModule("apps/web/src/features/segnalazioni/server/actions.ts",{
			"./report-source":{}, "next/headers":{cookies:async()=>({
				getAll:()=>[{name:"sb-fixture-auth-token.0",value:"stale"}],get:()=>{cookiesRead=true;},
			})},
			"@/features/segnalazioni/report-model": {isReportTarget:()=>true,normalizeReportReason:()=>({valid:true,reason:null})},
			"@/lib/supabase/server":{createClient: async()=>({auth:{
				getClaims:async()=>claims, getUser:async()=>({data:{user:null},error:{code:"session_not_found"}}),
			}})},
		});
		assert.equal((await submitReport({kind:"profilo",id:"target"},null,new FormData())).status,"error");
		assert.equal(cookiesRead,false);
	}
});

test("report network quota uses the configured Vercel ingress and overlapping daily pseudonyms", async t => {
	const original = Object.fromEntries(["REPORT_SOURCE_MODE","REPORT_SOURCE_HMAC_KEY","VERCEL"].map(key=>[key,process.env[key]]));
	t.after(()=>{for (const [k,v] of Object.entries(original)) {if (v===undefined) delete process.env[k]; else process.env[k]=v;}});
	let trusted = "192.0.2.1";
	const h = {get:name=>name==="x-vercel-forwarded-for" ? trusted : "203.0.113.1"};
	const {anonymousReportSource} = loadServerModule("apps/web/src/features/segnalazioni/server/report-source.ts",{"next/headers":{headers:async()=>h}});
	process.env.REPORT_SOURCE_MODE="off"; assert.equal(await anonymousReportSource(),null);
	process.env.REPORT_SOURCE_MODE="vercel-direct"; process.env.VERCEL="1";process.env.REPORT_SOURCE_HMAC_KEY="ab".repeat(32);
	let time=Date.parse("2026-12-05T23:59:59Z");t.mock.method(Date,"now",()=>time);
	const first=await anonymousReportSource();assert.match(first.p_source_today,/^[0-9a-f]{64}$/);
	trusted="::ffff:192.0.2.1";time+=2000;
	assert.equal((await anonymousReportSource()).p_source_yesterday,first.p_source_today);
	for (trusted of [null,"", "192.0.2.1, 203.0.113.2"]) await assert.rejects(anonymousReportSource);
	process.env.VERCEL="0";trusted="192.0.2.1";await assert.rejects(anonymousReportSource);
});

test("an OTP verification client publishes staged cookies only at explicit commit", async () => {
	const writes = [];
	const {createOtpVerificationClient} = loadServerModule("apps/web/src/lib/supabase/server.ts", {
		"@supabase/ssr":{createServerClient: (_url,_key,options) => options.cookies},
		"next/headers":{cookies:async()=>({getAll:()=>[{name:"session",value:"previous"}],set:(...args)=>writes.push(args)})},
		"@/lib/supabase/auth-fetch":{createAuthDiagnosticFetch:()=>()=>{}},
	});
	const rejected = await createOtpVerificationClient();
	rejected.client.setAll([{name:"session",value:"rejected",options:{}}]);
	assert.equal(rejected.client.getAll()[0].value,"rejected");
	const accepted = await createOtpVerificationClient();
	assert.equal(accepted.client.getAll()[0].value,"previous");
	accepted.client.setAll([{name:"session",value:"accepted",options:{httpOnly:true}}]);
	assert.deepEqual(writes,[]);
	accepted.commit();
	assert.deepEqual(writes,[["session","accepted",{httpOnly:true}]]);
});

test("parallel operations log different IDs and nested transport failures retain the operation ID", async t => {
	const events=[];t.mock.method(console,"error",event=>events.push(event));
	const {withDiagnostics,logFailure} = loadServerModule("apps/web/src/server/diagnostics.ts",{});
	await Promise.all(["a","b"].map(op=>withDiagnostics(async()=>{
		logFailure(op,"FIRST");await Promise.resolve();await withDiagnostics(async()=>logFailure(op,"SECOND"));
	})));
	const ids=op=>new Set(events.filter(e=>e.operation===op).map(e=>e.correlationId));
	assert.equal(ids("a").size,1);assert.equal(ids("b").size,1);assert.notDeepEqual(ids("a"),ids("b"));
});

test("anonymous reports use the historical RPC until ingress activation and authenticated reports keep their owner", async () => {
	for (const mode of ["off","active","authenticated","unavailable"]) {
		const calls = [];
		const authenticated = mode === "authenticated";
		const source = {p_source_today:"a".repeat(64),p_source_yesterday:"b".repeat(64)};
		const {submitReport} = loadServerModule("apps/web/src/features/segnalazioni/server/actions.ts",{
			"./report-source":{anonymousReportSource:async()=>{
				if (authenticated) assert.fail("Authenticated reports must not consult the network rule");
				if (mode==="unavailable") throw Error("offline");
				return mode==="active" ? source : null;
			}},
			"next/headers":{cookies:async()=>({getAll:()=>[],get:()=>undefined,set:()=>{}})},
			"@/features/segnalazioni/report-model":{isReportTarget:()=>true,normalizeReportReason:()=>({valid:true,reason:null}),readReportRpcResult:x=>x},
			"@/lib/supabase/server":{createClient:async()=>({auth:{
				getClaims:async()=>({data:authenticated?{claims:{sub:"fixture"}}:null,error:null}),
				getUser:async()=>({data:{user:{id:"fixture",email_confirmed_at:"today"}}}),
			}})},
			"@/lib/supabase/admin":{createAdminClient:()=>({
				from:()=>({select(){return this;},eq(){return this;},maybeSingle:async()=>({data:{utente_uuid:"internal"}})}),
				rpc:async(name,args)=>{calls.push([name,args]);return {data:{status:"success"}};},
			})},
		});
		const result=await submitReport({kind:"profilo",id:"target"},null,new FormData());
		if (mode==="unavailable") {
			assert.equal(result.status,"error");assert.equal(calls.length,0);continue;
		}
		assert.equal(result.status,"success");assert.equal(calls.length,1);
		const [name,args]=calls[0];
		assert.equal(name,mode==="active"?"submit_anonymous_report_v2":"submit_segnalazione_v1");
		if (authenticated) assert.equal(args.p_reporter_user_uuid,"internal");
		else assert.match(args.p_anonymous_key_hash,/^[0-9a-f]{64}$/);
	}
});

import "server-only";

import {createServerClient, type CookieMethodsServer, type CookieOptions} from "@supabase/ssr";
import {cookies} from "next/headers";

import type {Database} from "@/server/supabase";
import {createAuthDiagnosticFetch} from "@/lib/supabase/auth-fetch";

function sessionClient(cookieMethods: CookieMethodsServer) {
	return createServerClient<Database>(
		process.env.NEXT_PUBLIC_SUPABASE_URL!,
		process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY!,
		{global: {fetch: createAuthDiagnosticFetch(process.env.NEXT_PUBLIC_SUPABASE_URL!)}, cookies: cookieMethods},
	);
}

export async function createClient() {
	const store = await cookies();
	return sessionClient({
		getAll: () => store.getAll(),
		setAll(updates) {
			try {
				for (const {name, value, options} of updates) store.set(name, value, options);
			} catch {
				// Server Components cannot write cookies; the proxy refreshes them.
			}
		},
	});
}

// Auth issues a session before the application's account classification runs.
// Stage writes within this request and release them only after both checks pass.
export async function createOtpVerificationClient() {
	const store = await cookies();
	const current = new Map(store.getAll().map(({name,value}) => [name,value]));
	const pending = new Map<string,{value: string; options: CookieOptions}>();
	const client = sessionClient({
		getAll: () => Array.from(current, ([name,value]) => ({name,value})),
		setAll(updates) {
			for (const {name,value,options} of updates) {
				if (options.maxAge === 0) current.delete(name);
				else current.set(name,value);
				pending.set(name,{value,options});
			}
		},
	});
	return {client, commit() {
		for (const [name,{value,options}] of pending) store.set(name,value,options);
		pending.clear();
	}};
}

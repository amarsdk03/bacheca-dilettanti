import "server-only";
import {logFailure} from "@/server/diagnostics";

export function createAuthDiagnosticFetch(supabaseUrl: string, fetcher: typeof fetch = fetch): typeof fetch {
	const origin = new URL(supabaseUrl).origin;
	return async (input, init) => {
		const response = await fetcher(input, init);
		if (response.status < 500) return response;

		const url = new URL(input instanceof Request ? input.url : input.toString());
		if (url.origin !== origin || !url.pathname.startsWith("/auth/v1/")) return response;

		logFailure("supabase.auth", "AUTH_HTTP_5XX");
		return response;
	};
}

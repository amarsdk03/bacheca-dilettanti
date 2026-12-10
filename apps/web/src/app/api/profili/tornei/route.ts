import {NextRequest, NextResponse} from "next/server";
import type {operations} from "../../../../../../../contracts/http/generated/web";
import {createAdminClient} from "@/lib/supabase/admin";
import {searchPublicTournamentProfiles} from "@bacheca/backend/public-team-profiles";

export const dynamic = "force-dynamic";
export async function GET(request: NextRequest) {
	const headers = {"Cache-Control": "no-store"};
	try {
		const items = await searchPublicTournamentProfiles(createAdminClient(), request.nextUrl.searchParams.get("q") ?? "");
		return NextResponse.json({items} satisfies operations["webTornei"]["responses"][200]["content"]["application/json"], {headers});
	} catch {
		return NextResponse.json({items: []}, {status: 503, headers});
	}
}

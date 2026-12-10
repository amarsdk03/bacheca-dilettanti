import {type NextRequest, NextResponse} from "next/server";
import type {operations} from "../../../../../../../contracts/http/generated/admin";
import {createClient} from "@/lib/supabase/server";
import {createPublicProfileLookupClient} from "@/lib/supabase/public-profile-lookup";
import {verifyAdminContext} from "@/features/auth/server/context";
import {searchPublicTournamentProfiles} from "@bacheca/backend/public-team-profiles";

export const dynamic = "force-dynamic";
export async function GET(request:NextRequest) {
  const headers={"Cache-Control":"private, no-store"};
  try {
  const client=await createClient(),context=await verifyAdminContext(async()=>client);
  if(context.status!=="admin")return NextResponse.json({items:[]},{status:context.status==="unavailable"?503:403,headers});
  const items = await searchPublicTournamentProfiles(createPublicProfileLookupClient(), request.nextUrl.searchParams.get("q") ?? "");
  return NextResponse.json({items} satisfies operations["adminTornei"]["responses"][200]["content"]["application/json"], {headers});}
  catch {return NextResponse.json({items:[]},{status:503,headers});}
}

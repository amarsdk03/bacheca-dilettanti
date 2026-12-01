import "server-only";
import {isProfileType, type ProfileType} from "@/features/profilo/profile-model";
import type {AnnouncementContacts} from "@/features/pubblica-annuncio/publish-model";
import type {createClient} from "@/lib/supabase/server";

export async function loadContactDefaults(client: Awaited<ReturnType<typeof createClient>>) {
	const defaults: Partial<Record<ProfileType, AnnouncementContacts>> = {};
	const {data, error} = await client.rpc("my_publication_contacts");
	if (error) throw new Error("PUBLICATION_CONTACT_DEFAULTS_UNAVAILABLE");
	for (const row of data ?? []) {
		if (isProfileType(row.profile_type)) defaults[row.profile_type] = {email: row.email ?? "", phone: row.phone ?? "", contactRole: row.contact_role ?? ""};
	}
	return defaults;
}

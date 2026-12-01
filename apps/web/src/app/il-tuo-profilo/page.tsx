import type {Metadata} from "next";
import {redirect} from "next/navigation";

import Footer from "@/components/navigation/Footer";
import Navbar from "@/components/navigation/Navbar";
import {requireAuthenticatedViewer} from "@/features/auth/server/queries";
import IlTuoProfilo from "@/features/profilo/IlTuoProfilo";
import {resolveDashboardSection} from "@/features/profilo/profile-dashboard-section";
import {getProfileDashboardData} from "@/features/profilo/server/queries";
import {dynamicMetadata} from "@/server/metadata";

export const metadata: Metadata = dynamicMetadata({
	title: "Il tuo profilo",
	description: "Gestisci profili, annunci e impostazioni del tuo account.",
	canonicalPath: "/il-tuo-profilo",
	index: false,
	follow: false,
});
export const dynamic = "force-dynamic";

interface IlTuoProfiloPageProps {
	searchParams: Promise<{
		password?: string | string[];
		sezione?: string | string[];
	}>;
}

export default async function IlTuoProfiloPage({searchParams}: IlTuoProfiloPageProps) {
	const [account, params] = await Promise.all([requireAuthenticatedViewer(), searchParams]);
	if (!account.registeredAt || !account.utenteId) redirect("/registrati");
	const dashboardData = await getProfileDashboardData(account.utenteId);
	const passwordParam = Array.isArray(params.password) ? params.password[0] : params.password;
	const passwordUpdated = passwordParam === "aggiornata";
	const sectionParam = Array.isArray(params.sezione) ? params.sezione[0] : params.sezione;
	const initialSection = resolveDashboardSection(sectionParam, passwordUpdated);

	return (
		<>
			<Navbar />
			<IlTuoProfilo
				key={initialSection}
				viewer={account.viewer}
				data={dashboardData}
				passwordUpdated={passwordUpdated}
				initialSection={initialSection}
			/>
			<Footer whiteBackground />
		</>
	);
}

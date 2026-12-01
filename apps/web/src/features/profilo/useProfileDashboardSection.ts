"use client";

import {useEffect, useState} from "react";
import {isDashboardSection, resolveDashboardSection} from "./profile-dashboard-section";
import type {ProfileDashboardSection} from "./types";

export function useProfileDashboardSection(initialSection: ProfileDashboardSection) {
	const [section, setSection] = useState(initialSection);

	useEffect(() => {
		const restoreSection = () => {
			const params = new URLSearchParams(window.location.search);
			setSection(resolveDashboardSection(params.get("sezione"), params.get("password") === "aggiornata"));
		};
		window.addEventListener("popstate", restoreSection);
		return () => window.removeEventListener("popstate", restoreSection);
	}, []);

	function changeSection(value: string | null) {
		if (!isDashboardSection(value) || value === section) return;
		const url = new URL(window.location.href);
		url.searchParams.set("sezione", value);
		if (url.searchParams.get("password") === "aggiornata") url.searchParams.delete("password");
		window.history.pushState(null, "", `${url.pathname}${url.search}${url.hash}`);
		setSection(value);
	}

	return [section, changeSection] as const;
}

import React, {Suspense} from "react";
import "./globals.css";

import type {Metadata} from "next";
import {dynamicMetadata, getSiteUrl, SITE_DESCRIPTION, SITE_NAME} from "@/server/metadata";
import {Analytics} from "@vercel/analytics/next";
import {SpeedInsights} from "@vercel/speed-insights/next"

import {TooltipProvider} from "@/components/ui/tooltip";
import {Toaster} from "@/components/ui/toast";
import {interFont, latoFont, oswaldFont} from "@/app/fonts";
import JsonLd from "@/components/seo/JsonLd";
import SupportBubble from "@/components/support/SupportBubble";
import Script from "next/script";
import SkipToContent from "@/components/navigation/SkipToContent";

export const metadata: Metadata = dynamicMetadata();

const websiteStructuredData = [
	{
		"@context": "https://schema.org",
		"@type": "Organization",
		"@id": `${getSiteUrl()}#organization`,
		name: SITE_NAME,
		url: getSiteUrl(),
		logo: getSiteUrl("/logo.png"),
	},
	{
		"@context": "https://schema.org",
		"@type": "WebSite",
		"@id": `${getSiteUrl()}#website`,
		name: SITE_NAME,
		description: SITE_DESCRIPTION,
		url: getSiteUrl(),
		inLanguage: "it-IT",
		publisher: {"@id": `${getSiteUrl()}#organization`},
	},
];

export default function RootLayout(
	{
		children,
	} : Readonly<{
		children: React.ReactNode;
	}>
) {
	return (
		<html
			lang="it"
			className={`${interFont.variable} ${oswaldFont.variable} ${latoFont.variable} font-sans`}
		>
			<head>
				<Script id="google-tag-init" strategy="beforeInteractive">
					{`
						window.dataLayer = window.dataLayer || [];
						function gtag(){dataLayer.push(arguments);}
						gtag('consent', 'default', {
							analytics_storage: 'denied',
							ad_storage: 'denied',
							ad_user_data: 'denied',
							ad_personalization: 'denied',
							wait_for_update: 500
						});
						gtag('js', new Date());
					`}
				</Script>
				<Script
					type="text/javascript"
					src="https://app.legalblink.it/api/scripts/cmp/loader.js"
					data-license-id="6a96dd034295910029c0bcd2"
					data-blocking-mode="auto"
					data-consent-mode="true"
					data-tcf-enabled="true"
					strategy="beforeInteractive"
					style={{"height": "50vh"}}
				/>
				<Script
					id="google-tag-manager"
					async
					src="https://www.googletagmanager.com/gtm.js?id=GTM-56N8B5LQ"
					strategy="beforeInteractive"
				/>
			</head>
			<body className="min-h-full flex flex-col">
				<SkipToContent />
				<JsonLd data={websiteStructuredData} />
				<TooltipProvider>
					<main id="contenuto-principale" tabIndex={-1}>{children}</main>
				</TooltipProvider>
				<Toaster />
				<Suspense fallback={null}>
					<SupportBubble />
				</Suspense>
				<Analytics />
				<SpeedInsights />
			</body>
		</html>
	);
}

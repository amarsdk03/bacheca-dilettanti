"use client";

import {useEffect, useState} from "react";
import Link from "next/link";
import {useSearchParams} from "next/navigation";
import {Alert, AlertDescription} from "@/components/ui/alert";
import {Badge} from "@/components/ui/badge";
import {Button} from "@/components/ui/button";
import {Card, CardContent, CardDescription, CardHeader, CardTitle} from "@/components/ui/card";
import {Empty, EmptyHeader, EmptyTitle} from "@/components/ui/empty";
import {Tabs, TabsContent, TabsList, TabsTrigger} from "@/components/ui/tabs";
import {PROFILE_OPTIONS} from "@/features/profilo/profile-model";
import {
	INTEREST_HISTORY_DIRECTIONS, type InterestHistoryCursor, type InterestHistoryDirection,
	type InterestHistoryItem, type InterestHistoryPage, type InterestHistoryReference, isInterestHistoryDirection,
} from "./history-model";
import {loadInterestHistory} from "./server/history";

const DATE_FORMAT = new Intl.DateTimeFormat("it-IT", {dateStyle: "medium", timeStyle: "short", timeZone: "Europe/Rome"});
const LABELS = {ricevute: "Ricevute", inviate: "Inviate"} as const;
const MODERATION = {pending: "In attesa", approved: "Approvata", rejected: "Rifiutata"} as const;

function HistoryReference({reference}: {reference: InterestHistoryReference}) {
	return reference.href ? <Link className="underline underline-offset-4" href={reference.href}>{reference.label}</Link> : reference.label;
}

function HistoryCard({item, direction}: {item: InterestHistoryItem; direction: InterestHistoryDirection}) {
	const senderType = PROFILE_OPTIONS.find(option => option.value === item.senderType)?.label;
	const status = direction === "inviate" ? item.moderationStatus : null;
	return (
		<Card size="sm" className="wrap-anywhere">
			<CardHeader>
				<CardTitle><HistoryReference reference={item.target} /></CardTitle>
				<CardDescription>
					{item.targetKind === "annuncio" ? "Annuncio" : "Profilo"} · <time dateTime={item.createdAt}>{DATE_FORMAT.format(new Date(item.createdAt))}</time>
				</CardDescription>
			</CardHeader>
			<CardContent className="flex flex-col gap-3">
				{status && <Badge variant={status === "rejected" ? "destructive" : "secondary"}>{MODERATION[status]}</Badge>}
				{status === "rejected" && item.moderationReason && <div>
					<strong>Motivazione del rifiuto</strong>
					<p className="whitespace-pre-wrap">{item.moderationReason}</p>
				</div>}
				<p><strong>Da</strong> <HistoryReference reference={item.sender} />{senderType && item.sender.label !== senderType && ` · ${senderType}`}</p>
				<div className="flex flex-wrap items-baseline gap-x-3 gap-y-1">
					<strong>Recapiti condivisi</strong>
					{item.email && <a className="underline underline-offset-4" href={`mailto:${item.email}`}>{item.email}</a>}
					{item.phone && <a className="underline underline-offset-4" href={`tel:${item.phone.replace(/[^+\d]/g, "")}`}>{item.phone}</a>}
				</div>
				{item.message && <div><strong>Messaggio</strong><p className="whitespace-pre-wrap">{item.message}</p></div>}
			</CardContent>
		</Card>
	);
}

function HistoryList({direction}: {direction: InterestHistoryDirection}) {
	const [request, setRequest] = useState<{cursor: InterestHistoryCursor | null}>({cursor: null});
	const [result, setResult] = useState<{request: typeof request; page: InterestHistoryPage | null; failed: boolean} | null>(null);
	const loading = result?.request !== request;
	const page = result?.page;

	useEffect(() => {
		let active = true;
		const fail = () => {
			if (active) setResult(previous => ({request, page: previous?.page ?? null, failed: true}));
		};
		void loadInterestHistory(direction, request.cursor).then(response => {
			if (response.status === "unavailable") {
				fail();
				return;
			}
			if (active) setResult(previous => ({
				request,
				page: {
					items: request.cursor ? [...(previous?.page?.items ?? []), ...response.page.items] : response.page.items,
					nextCursor: response.page.nextCursor,
				},
				failed: false,
			}));
		}, fail);
		return () => { active = false; };
	}, [direction, request]);

	return (
		<div className="flex flex-col gap-4" aria-busy={loading}>
			{page?.items.length ? (
				<ul className="grid gap-3">{page.items.map(item => <li key={item.id}><HistoryCard item={item} direction={direction} /></li>)}</ul>
			) : page && (
				<Empty className="border"><EmptyHeader><EmptyTitle>Nessuna manifestazione {direction === "ricevute" ? "ricevuta" : "inviata"}</EmptyTitle></EmptyHeader></Empty>
			)}
			{loading && <p role="status" className="text-muted-foreground">Caricamento…</p>}
			{!loading && result?.failed && (
				<Alert variant="destructive">
					<AlertDescription>
						<p>Non è stato possibile caricare le manifestazioni d’interesse.</p>
						<Button type="button" variant="outline" size="sm" className="mt-2 self-start" onClick={() => setRequest({cursor: request.cursor})}>Riprova</Button>
					</AlertDescription>
				</Alert>
			)}
			{page?.nextCursor && !result?.failed && <Button type="button" variant="outline" className="self-center"
				disabled={loading} onClick={() => setRequest({cursor: page.nextCursor})}>Mostra altro</Button>}
		</div>
	);
}

export default function InterestHistorySection() {
	const params = useSearchParams();
	const selected = params.get("interessi");
	const direction = isInterestHistoryDirection(selected) ? selected : "ricevute";

	function changeDirection(value: unknown) {
		if (!isInterestHistoryDirection(value) || value === direction) return;
		const url = new URL(window.location.href);
		url.searchParams.set("interessi", value);
		window.history.pushState(null, "", url);
	}

	return (
		<section aria-labelledby="interest-history-heading" className="flex flex-col gap-4">
			<h2 id="interest-history-heading" className="text-xl font-semibold">Manifestazioni d’interesse</h2>
			<Tabs value={direction} onValueChange={changeDirection} className="gap-4">
				<TabsList aria-label="Direzione delle manifestazioni">
					{INTEREST_HISTORY_DIRECTIONS.map(direction => <TabsTrigger key={direction} value={direction}>{LABELS[direction]}</TabsTrigger>)}
				</TabsList>
				{INTEREST_HISTORY_DIRECTIONS.map(direction => (
					<TabsContent key={direction} value={direction}><HistoryList direction={direction} /></TabsContent>
				))}
			</Tabs>
		</section>
	);
}

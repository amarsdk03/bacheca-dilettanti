"use client";

import {createContext, type ReactNode, useContext, useEffect, useRef, useState} from "react";
import dynamic from "next/dynamic";
import Link from "next/link";
import {LoaderCircle, SquareArrowOutUpRight} from "lucide-react";
import {Button} from "@/components/ui/button";
import {toast} from "@/components/ui/toast";
import type {InterestContext} from "@/features/interessi/interest-model";
import {loadAnnouncementCardActions, openAnnouncementCardInterest} from "@/features/interessi/server/card-actions";

type Action = "bacheca" | "interest" | "unavailable";
const CardActions = createContext<Record<string, Action>>({});
const InterestDialog = dynamic(() => import("@/features/interessi/InterestDialog").then(module => module.InterestDialogProvider), {ssr: false});

export function AnnouncementCardActionsProvider({ids, children}: {ids: string[]; children: ReactNode}) {
	const key = ids.join(",");
	const [result, setResult] = useState<{key: string; actions: Record<string, Action>} | null>(null);
	useEffect(() => {
		if (!key) return;
		let active = true;
		const requested = key.split(",");
		const requests = [];
		for (let offset = 0; offset < requested.length; offset += 50) {
			requests.push(loadAnnouncementCardActions(requested.slice(offset, offset + 50)));
		}
		void Promise.allSettled(requests).then(responses => {
			if (active) setResult({key, actions: Object.assign({}, ...responses.flatMap(response => response.status === "fulfilled" ? [response.value] : []))});
		});
		return () => {active = false;};
	}, [key]);
	return <CardActions.Provider value={result?.key === key ? result.actions : {}}>{children}</CardActions.Provider>;
}

export default function AnnouncementCardActions({id, title, href}: {id: string; title: string; href: string}) {
	const actions = useContext(CardActions);
	const [override, setOverride] = useState<Action>();
	const [pending, setPending] = useState(false);
	const [dialog, setDialog] = useState<InterestContext | null>(null);
	const button = useRef<HTMLButtonElement>(null);
	const detail = useRef<HTMLAnchorElement>(null);
	const inFlight = useRef(false);
	const action = override ?? actions[id.toLowerCase()];
	const label = action === "bacheca" ? "Contatta" : action === "interest" ? "Mi candido" : null;

	async function activate() {
		if (inFlight.current || dialog) return;
		inFlight.current = true;
		setPending(true);
		try {
			const context = await openAnnouncementCardInterest(id);
			if (context.status === "error") throw new Error("INTEREST_UNAVAILABLE");
			const current = context.status === "unavailable" ? "unavailable" : context.status === "bacheca" ? "bacheca" : "interest";
			if (current !== action) {
				if (current === "unavailable" && document.activeElement === button.current) detail.current?.focus();
				setOverride(current);
				toast.add({type: "info", title: current === "unavailable" ? "Contatto non più disponibile" : "L’azione per questo annuncio è cambiata"});
				return;
			}
			setDialog(context);
		} catch {
			toast.add({type: "error", title: "Non è stato possibile aprire il dialog. Riprova."});
		} finally {
			inFlight.current = false;
			setPending(false);
		}
	}

	return (
		<>
			{label && <Button ref={button} variant={"default"} type="button" aria-haspopup="dialog" aria-disabled={pending || undefined} aria-busy={pending || undefined}
				onClick={() => void activate()} className="min-h-11 min-w-0 flex-1 uppercase text-lg tracking-wide font-home-display font-medium whitespace-normal">
				{pending && <LoaderCircle data-icon="inline-start" className="animate-spin" aria-hidden="true" />}{label}
			</Button>}
			<Button nativeButton={false} variant="outline" size="icon" className="ml-auto size-11 shrink-0"
				render={<Link ref={detail} href={href} target="_blank" rel="noopener noreferrer" prefetch={false}
					aria-label={`Apri ${title} in una nuova scheda`} />}>
				<SquareArrowOutUpRight aria-hidden="true" />
			</Button>
			{dialog && <InterestDialog target={{kind: "annuncio", id}} title={title} href={href}
				context={dialog} initiallyOpen returnFocus={button} onDismiss={() => setDialog(null)} />}
		</>
	);
}

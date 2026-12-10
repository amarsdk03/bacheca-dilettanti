import {useCallback, useEffect, useRef, useState} from "react";
import {getCreationReceipt, submitAnnouncement} from "./actions";
import type {AuthorProfile, CreateTab, CreationInput, CreationResult, FieldIssue} from "./contracts";
import {validateCreation} from "./domain";
import {useAnnouncementDraft, useDraftField, useOptionalAnnouncementDraft, type LocalDraft} from "./store";
import {isCreationLocked} from "./wizard-draft";

export function useCreationSubmission({
	activeTab, hydrated, ownerKey, draftKey, draft, input, profile, submissionId, currentSource, showIssues,
}: {
	activeTab: CreateTab;
	hydrated: boolean;
	ownerKey: string;
	draftKey: string;
	draft: LocalDraft;
	input: CreationInput | null;
	profile?: AuthorProfile;
	submissionId: string;
	currentSource: boolean;
	showIssues: (issues: FieldIssue[]) => void;
}) {
	const store = useOptionalAnnouncementDraft()!;
	const [, setSubmissionIds] = useDraftField("submissionIds");
	const [, setReceipts] = useDraftField("receipts");
	const [, setResults] = useDraftField("results");
	const [, setIssues] = useDraftField("issues");
	const [, setDirty] = useDraftField("dirty");
	const [, setActiveTab] = useDraftField("activeTab");
	const [attempted, setAttempted] = useDraftField("attempted");
	const receipt = useAnnouncementDraft(state => state.receipts[draftKey]);
	const result = useAnnouncementDraft(state => state.results[draftKey] ?? null);
	const locked = Boolean(receipt) || isCreationLocked(result);
	const pending = useRef(false);
	const [busy, setBusy] = useState(false);

	const setResult = useCallback((next: CreationResult | null) => {
		setResults(previous => ({...previous, [draftKey]: next}));
	}, [draftKey, setResults]);

	const rememberReceipt = useCallback((response: Extract<CreationResult, {status: "ok"}>) => {
		setReceipts(previous => ({...previous, [draftKey]: response.receipt}));
		setResult(response);
	}, [draftKey, setReceipts, setResult]);

	useEffect(() => {
		if (hydrated && ownerKey && !submissionId) {
			setSubmissionIds(previous => previous[draftKey] ? previous : {...previous, [draftKey]: crypto.randomUUID()});
		}
	}, [hydrated, ownerKey, draftKey, submissionId, setSubmissionIds]);

	useEffect(() => {
		if (!hydrated || !submissionId) return;
		let active = true;
		const restoredReceipt = store.getState().receipts[draftKey];
		void getCreationReceipt(submissionId).then(response => {
			if (!active) return;
			if (response.status === "ok") rememberReceipt(response);
			if (response.status === "absent" && restoredReceipt) setReceipts(previous => {
				if (previous[draftKey] !== restoredReceipt) return previous;
				const next = {...previous};
				delete next[draftKey];
				return next;
			});
		}).catch(() => {});
		return () => {active = false;};
	}, [hydrated, submissionId, draftKey, store, setReceipts, rememberReceipt]);

	async function save() {
		if (activeTab !== "review" || pending.current || locked) return;
		setAttempted(true);
		setIssues([]);
		setResult(null);
		if (!input) {
			showIssues([{path: "author.profileId", severity: "error", code: "REQUIRED", message: "Seleziona autore e profilo.", tab: "author"}]);
			return;
		}
		const issues = validateCreation(input, profile);
		if (!currentSource) issues.unshift({path: "author._form", severity: "error", code: "WHATSAPP_STALE", message: "Analizza il messaggio aggiornato prima dell’invio.", tab: "author"});
		if (!draft.image && draft.imageMeta) issues.push({path: "announcement.image", severity: "error", code: "RESELECT_IMAGE", message: "Seleziona nuovamente l’immagine oppure rimuovila.", tab: "contacts"});
		if (issues.some(issue => issue.severity === "error")) {
			showIssues(issues);
			return;
		}
		pending.current = true;
		setBusy(true);
		try {
			const request = {...input};
			if (draft.image) {
				const bytes = await draft.image.arrayBuffer();
				const digest = await crypto.subtle.digest("SHA-256", bytes);
				const hash = Array.from(new Uint8Array(digest), byte => byte.toString(16).padStart(2, "0")).join("");
				request.image = {hash, mime: draft.image.type, size: draft.image.size};
			}
			store.getState().setField("lastRequest", request);
			const data = new FormData();
			data.set("input", JSON.stringify(request));
			if (draft.image) data.set("image", draft.image);
			const response = await submitAnnouncement(data);
			if (response.status === "ok") {
				rememberReceipt(response);
				setDirty(false);
				setActiveTab("review");
			} else {
				setResult(response);
				if (response.status === "invalid") showIssues(response.issues);
			}
		} catch {
			setResult({status: "unknown"});
		} finally {
			pending.current = false;
			setBusy(false);
		}
	}

	async function verifyReceipt() {
		if (!submissionId || pending.current) return;
		pending.current = true;
		setBusy(true);
		try {
			const response = await getCreationReceipt(submissionId);
			if (response.status === "ok") rememberReceipt(response);
			else setResult(response.status === "absent" ? null : response);
		} catch {
			setResult({status: "unknown"});
		} finally {
			pending.current = false;
			setBusy(false);
		}
	}

	return {attempted, busy, locked, receipt, result, save, verifyReceipt};
}

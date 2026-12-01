"use client";

import {type SubmitEvent, useId, useRef, useState} from "react";
import {useRouter} from "next/navigation";
import {Alert, AlertDescription} from "@/components/ui/alert";
import {
  AlertDialog, AlertDialogCancel, AlertDialogContent, AlertDialogDescription, AlertDialogFooter,
  AlertDialogHeader, AlertDialogTitle, AlertDialogTrigger,
} from "@/components/ui/alert-dialog";
import {Button} from "@/components/ui/button";
import {Field, FieldDescription, FieldGroup, FieldLabel} from "@/components/ui/field";
import {Textarea} from "@/components/ui/textarea";
import {decideInterest} from "./actions";
import {INTEREST_REASON_LIMIT, type InterestDecision} from "./contracts";

const FAILURE = {
  conflict: "Questa richiesta è già stata gestita.",
  not_found: "La richiesta non è più disponibile.",
  invalid: "Controlla la motivazione e riprova.",
  denied: "L’accesso Admin è scaduto. Accedi di nuovo alla Dashboard.",
  unavailable: "Non è stato possibile verificare l’esito. Riprova con la stessa decisione.",
} as const;

function DecisionButton({id, decision}: {id: string; decision: InterestDecision}) {
  const router = useRouter();
  const reasonId = useId();
  const [open, setOpen] = useState(false);
  const [reason, setReason] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<keyof typeof FAILURE | null>(null);
  const inFlight = useRef(false);
  const rejected = decision === "rejected";
  const label = rejected ? "Rifiuta" : "Approva";
  const reasonLength = [...reason].length;
  const exceedsLimit = reasonLength > INTEREST_REASON_LIMIT;
  const invalid = rejected && (!reason.trim() || exceedsLimit);
  const stale = error === "conflict" || error === "not_found";

  async function submit(event: SubmitEvent<HTMLFormElement>) {
    event.preventDefault();
    if (invalid || stale || inFlight.current) return;
    inFlight.current = true;
    setBusy(true);
    setError(null);
    try {
      const result = await decideInterest(id, decision, reason);
      if (result === "ok") {
        setOpen(false);
        router.refresh();
      } else {
        setError(result);
      }
    } catch {
      setError("unavailable");
    } finally {
      inFlight.current = false;
      setBusy(false);
    }
  }

  return <AlertDialog open={open} onOpenChange={next => {
    if (inFlight.current) return;
    if (next) {setReason(""); setError(null);}
    setOpen(next);
  }}>
    <AlertDialogTrigger render={<Button type="button" size="sm" variant={rejected ? "outline" : "default"} />}>{label}</AlertDialogTrigger>
    <AlertDialogContent className="max-h-[calc(100dvh-2rem)] overflow-y-auto">
      <form className="grid gap-4" onSubmit={submit} aria-busy={busy}>
        <AlertDialogHeader>
          <AlertDialogTitle>{rejected ? "Rifiutare la manifestazione?" : "Approvare la manifestazione?"}</AlertDialogTitle>
          <AlertDialogDescription>{rejected ? "Il mittente vedrà la motivazione in Inviate." : "Il destinatario vedrà la richiesta in Ricevute e riceverà una notifica."}</AlertDialogDescription>
        </AlertDialogHeader>
        {rejected && <FieldGroup><Field data-invalid={exceedsLimit}>
          <FieldLabel htmlFor={reasonId}>Motivazione del rifiuto</FieldLabel>
          <Textarea id={reasonId} aria-describedby={reasonId + "-limit"} required disabled={busy}
            aria-invalid={exceedsLimit} value={reason} onChange={event => setReason(event.target.value)} />
          <FieldDescription id={reasonId + "-limit"}>{reasonLength}/{INTEREST_REASON_LIMIT} caratteri</FieldDescription>
        </Field></FieldGroup>}
        {error && <Alert variant="danger" role="alert"><AlertDescription>{FAILURE[error]}</AlertDescription></Alert>}
        <AlertDialogFooter>
          <AlertDialogCancel type="button" disabled={busy}>Annulla</AlertDialogCancel>
          {stale
            ? <Button type="button" onClick={() => {setOpen(false); router.refresh();}}>Aggiorna elenco</Button>
            : <Button type="submit" variant={rejected ? "destructive" : "default"} disabled={busy || invalid}>{label}</Button>}
        </AlertDialogFooter>
      </form>
    </AlertDialogContent>
  </AlertDialog>;
}

export function ModerationActions({id}: {id: string}) {
  return <div className="flex flex-wrap gap-2">
    <DecisionButton id={id} decision="approved" />
    <DecisionButton id={id} decision="rejected" />
  </div>;
}

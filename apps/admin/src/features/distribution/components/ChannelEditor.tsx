"use client";

import {useRef, useState} from "react";
import {Button} from "@/components/ui/button";
import {Checkbox} from "@/components/ui/checkbox";
import {Field, FieldGroup, FieldLabel} from "@/components/ui/field";
import {Input} from "@/components/ui/input";
import {Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle} from "@/components/ui/dialog";
import {AlertDialog, AlertDialogContent, AlertDialogDescription, AlertDialogFooter, AlertDialogHeader, AlertDialogTitle} from "@/components/ui/alert-dialog";
import {Alert, AlertDescription} from "@/components/ui/alert";
import {Choice} from "@/features/community/components/CommunityControls";
import {channelKey, REGIONS, type Channel} from "../contracts";
import {saveDistributionChannel} from "../server/actions";
import {FAILURE, useDistributionExit} from "./DistributionDialog";

export function ChannelEditor({value,onClose,onSaved,finalFocus}:{value:Channel|null;onClose:()=>void;onSaved:()=>void;finalFocus:()=>HTMLElement|null}) {
  const initial={name:value?.name??"",url:value?.url??"",region:value?.region??"",active:value?.active??true};
  const [draft,setDraft]=useState(initial),[busy,setBusy]=useState(false),[error,setError]=useState(""),[discard,setDiscard]=useState(false);
  const request=useRef<{key:string;id:string}|null>(null), saving=useRef(false), dirty=JSON.stringify(initial)!==JSON.stringify(draft);
  useDistributionExit(dirty||busy);
  const close=()=>{if(busy)return;if(dirty)setDiscard(true);else onClose();};
  const set=(patch:Partial<typeof draft>)=>{setDraft(v=>({...v,...patch}));setError("");};
  return <><Dialog open onOpenChange={open=>{if(!open)close();}}><DialogContent finalFocus={finalFocus}>
    <DialogHeader><DialogTitle>{value?"Modifica canale":"Aggiungi canale WhatsApp"}</DialogTitle><DialogDescription>Registra una destinazione per le condivisioni manuali.</DialogDescription></DialogHeader>
    <form onSubmit={async e=>{e.preventDefault();if(saving.current||!draft.name.trim()||!channelKey(draft.url))return;const payload={...(value?{id:value.id}:{}),...draft,region:draft.region||null,version:value?.version??0};const key=JSON.stringify(payload);if(request.current?.key!==key)request.current={key,id:crypto.randomUUID()};saving.current=true;setBusy(true);try{const result=await saveDistributionChannel({...payload,requestId:request.current.id});if(result.status==="ok"){onSaved();onClose();}else setError(FAILURE[result.status]);}catch{setError(FAILURE.unavailable);}finally{saving.current=false;setBusy(false);}}}>
      <FieldGroup><Field><FieldLabel htmlFor="channel-name">Nome <span className="admin-required">*</span></FieldLabel><Input id="channel-name" required maxLength={120} value={draft.name} disabled={busy} onChange={e=>set({name:e.target.value})}/></Field>
      <Field data-invalid={!!draft.url&&!channelKey(draft.url)}><FieldLabel htmlFor="channel-url">URL del canale <span className="admin-required">*</span></FieldLabel><Input id="channel-url" required maxLength={2048} inputMode="url" value={draft.url} disabled={busy} placeholder="https://www.whatsapp.com/channel/…" aria-invalid={!!draft.url&&!channelKey(draft.url)} onChange={e=>set({url:e.target.value})}/><p className="admin-note">Per cambiare la destinazione di un canale già utilizzato, aggiungi un nuovo canale.</p></Field>
      <Choice id="channel-region" label="Ambito" value={draft.region||"national"} options={{national:"Nazionale",...Object.fromEntries(REGIONS.map(r=>[r,r]))}} disabled={busy} onChange={region=>set({region:region==="national"?"":region})}/>
      <Field orientation="horizontal"><Checkbox id="channel-active" checked={draft.active} disabled={busy} onCheckedChange={active=>set({active})}/><FieldLabel htmlFor="channel-active">Canale attivo</FieldLabel></Field>
      </FieldGroup>{error&&<Alert variant="warning"><AlertDescription role="alert">{error}</AlertDescription></Alert>}
      <DialogFooter><Button type="button" variant="outline" disabled={busy} onClick={close}>Annulla</Button><Button type="submit" disabled={busy||!draft.name.trim()||!channelKey(draft.url)}>{busy?"Salvataggio…":"Salva modifiche"}</Button></DialogFooter>
    </form>
  </DialogContent></Dialog><AlertDialog open={discard} onOpenChange={setDiscard}><AlertDialogContent><AlertDialogHeader><AlertDialogTitle>Modifiche non salvate!</AlertDialogTitle><AlertDialogDescription>Vuoi scartare le modifiche al canale?</AlertDialogDescription></AlertDialogHeader><AlertDialogFooter><Button variant="outline" onClick={()=>setDiscard(false)}>Continua a modificare</Button><Button variant="destructive" onClick={onClose}>Scarta modifiche</Button></AlertDialogFooter></AlertDialogContent></AlertDialog></>;
}

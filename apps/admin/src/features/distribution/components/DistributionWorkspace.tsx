"use client";
import {useRef, useState} from "react";
import {useRouter} from "next/navigation";
import {Eye, Plus, RefreshCw, RotateCcw, Search, Send, Settings} from "lucide-react";
import {Button} from "@/components/ui/button";
import {Badge} from "@/components/ui/badge";
import {Checkbox} from "@/components/ui/checkbox";
import {Card, CardContent, CardHeader, CardTitle} from "@/components/ui/card";
import {Field, FieldGroup, FieldLabel} from "@/components/ui/field";
import {Input} from "@/components/ui/input";
import {Table, TableBody, TableCell, TableHead, TableHeader, TableRow} from "@/components/ui/table";
import {Tabs, TabsContent, TabsList, TabsTrigger} from "@/components/ui/tabs";
import {Alert, AlertDescription} from "@/components/ui/alert";
import {EmptyState} from "@/features/dashboard/components/ContentStates";
import {TableSkeleton} from "@/features/dashboard/components/ContentSkeletons";
import {Choice, communityDate, Pagination} from "@/features/community/components/CommunityControls";
import {useFilterDraft} from "@/features/dashboard/useFilterDraft";
import {typeLabel} from "@/features/annunci/presentation";
import {WHATSAPP_LABELS} from "@/features/annunci/whatsapp/model";
import {ADMIN_ANNOUNCEMENT_TYPES} from "@/features/annunci/contracts";
import {distributionHref, parseQuery, REGIONS, STATES, type Channel, type DetailInput, type Query, type QueueItem, type View} from "../contracts";
import {useDistributionData} from "../client/use-distribution-data";
import {useDistributionSelection} from "../client/use-distribution-selection";
import {DistributionDialog, FAILURE} from "./DistributionDialog";
import {ChannelEditor} from "./ChannelEditor";

const TITLES={queue:"Da condividere",publications:"Pubblicazioni",channels:"Canali"};
function Status({state}:{state:keyof typeof STATES}){return <Badge variant={state==="published"?"success":["stale","unavailable","unassigned"].includes(state)?"warning":"neutral"}>{STATES[state]}</Badge>;}
export function DistributionWorkspace({initialUrl}:{initialUrl:{valid:boolean;query:Query}}) {
  const query = initialUrl.query;
  const router = useRouter();
  const {href, result, pending, channels, refresh} = useDistributionData(query, initialUrl.valid);
  const filters = useFilterDraft(query, parseQuery, distributionHref, refresh);
  const draft = filters.draft;
  const [dialog, setDialog] = useState<{kind: "channel"; value: Channel | null} | {kind: "publication"; items: DetailInput[]} | null>(null);
  const heading = useRef<HTMLHeadingElement>(null);
  const trigger = useRef<HTMLElement | null>(null);
  const choices = channels?.status === "ok" ? channels.data : [];
  const rows = result?.status === "ok" ? result.data.items : [];
  const queue = rows.filter((row): row is QueueItem => "destinations" in row);
  const selection = useDistributionSelection(href, queue);
  const {selected} = selection;
  const stateOptions: Record<string, string> = query.view === "channels"
    ? {all: "Tutti", active: "Attivi", archived: "Archiviati"}
    : query.view === "queue"
      ? {pending: "Da lavorare", all: "Tutti", unprepared: STATES.unprepared, draft: STATES.draft, published: STATES.published, stale: STATES.stale, source: STATES.source}
      : {all: "Tutti", ...STATES};
  const canAddChannel = query.view === "channels" || (query.view === "queue" && result?.status === "ok" && !rows.length && channels?.status === "ok" && !choices.length);
  const listFailure = initialUrl.valid ? result?.status !== "ok" ? result : null : {status: "invalid" as const};
  const open = (next: NonNullable<typeof dialog>, element: HTMLElement) => {
    trigger.current = element;
    setDialog(next);
  };
  const finalFocus = () => trigger.current?.isConnected ? trigger.current : heading.current;
  const queueInput = (row: QueueItem): DetailInput => {
    const channelId = query.channel || row.destinations[0]?.channelId;
    const recordId = row.destinations.find(destination => destination.channelId === channelId)?.recordId;
    return {announcementId: row.announcementId, channelId, ...(recordId ? {recordId} : {})};
  };
  return <div className="admin-workspace admin-community-workspace admin-distribution-workspace">
    <Tabs value={query.view} onValueChange={value=>{selection.clear();router.push(distributionHref(parseQuery({view:value as View})),{scroll:false});}}><div className="admin-workspace-toolbar"><TabsList aria-label="Sezioni distribuzione">{Object.entries(TITLES).map(([value,label])=><TabsTrigger key={value} value={value}>{label}</TabsTrigger>)}</TabsList></div>
    <TabsContent value={query.view}>
      <Card className="admin-filters-card"><CardContent><form className="admin-filter-form" onSubmit={e=>{e.preventDefault();filters.submit();}}><FieldGroup className="admin-standard-filters">
        <div className="admin-filter-search-row"><Field><FieldLabel htmlFor="distribution-search">{query.view==="channels"?"Cerca canale":"Cerca annuncio"}</FieldLabel><Input id="distribution-search" value={draft.search} maxLength={200} placeholder={query.view==="channels"?"Nome canale o UUID":"Titolo annuncio o UUID annuncio"} onChange={e=>filters.search(e.target.value)}/></Field><div className="admin-action-list admin-filter-actions"><Button type="submit"><Search data-icon="inline-start" aria-hidden="true"/>Filtra</Button><Button variant="outline" type="button" onClick={()=>filters.reset(parseQuery({view:query.view}))}><RotateCcw data-icon="inline-start" aria-hidden="true"/>Azzera</Button></div></div>
        {query.view!=="channels"&&<Choice id="distribution-filter-channel" label="Canale" value={draft.channel||"all"} options={{all:"Tutti",...Object.fromEntries(choices.map(c=>[c.id,c.name]))}} onChange={channel=>filters.filter({channel:channel==="all"?"":channel})}/>}
        {query.view!=="publications"&&<Choice id="distribution-filter-region" label="Regione" value={draft.region||"all"} options={{all:"Tutte",...Object.fromEntries(REGIONS.map(r=>[r,r]))}} onChange={region=>filters.filter({region:region==="all"?"":region})}/>}
        {query.view==="queue"&&<Choice id="distribution-filter-type" label="Tipologia" value={draft.type||"all"} options={{all:"Tutte",...Object.fromEntries(ADMIN_ANNOUNCEMENT_TYPES.map(t=>[t,typeLabel(t)]))}} onChange={type=>filters.filter({type:type==="all"?"":type})}/>}
        <Choice id="distribution-filter-state" label="Stato" value={draft.state} options={stateOptions} onChange={state=>filters.filter({state})}/>
        {query.view==="publications"&&<><Field><FieldLabel htmlFor="distribution-from">Dal</FieldLabel><Input id="distribution-from" type="date" value={draft.from} onChange={e=>filters.filter({from:e.target.value})}/></Field><Field><FieldLabel htmlFor="distribution-to">Al</FieldLabel><Input id="distribution-to" type="date" value={draft.to} onChange={e=>filters.filter({to:e.target.value})}/></Field></>}
      </FieldGroup>{filters.error&&<p role="alert" className="admin-filter-error">{filters.error}</p>}</form></CardContent></Card>
      {channels?.status!=="ok"&&channels&&<Alert variant="warning"><AlertDescription>{FAILURE[channels.status]}</AlertDescription></Alert>}
      <Card className="admin-results-card"><CardHeader><div className="admin-workspace-toolbar"><CardTitle><h2 ref={heading} tabIndex={-1}>{TITLES[query.view]}</h2></CardTitle><div className="admin-action-list">{canAddChannel&&<Button onClick={e=>open({kind:"channel",value:null},e.currentTarget)}><Plus data-icon="inline-start" aria-hidden="true"/>Aggiungi canale</Button>}{query.view==="queue"&&<Button disabled={!selected.length||pending} onClick={e=>open({kind:"publication",items:selected.map(queueInput)},e.currentTarget)}><Send data-icon="inline-start" aria-hidden="true"/>Prepara selezionati{selected.length?` (${selected.length})`:""}</Button>}<Button variant="outline" disabled={pending} onClick={refresh}><RefreshCw data-icon="inline-start" aria-hidden="true"/>Aggiorna</Button></div></div></CardHeader><CardContent className="admin-results-body" aria-busy={pending}>
        {listFailure?<Alert variant="warning"><AlertDescription>{FAILURE[listFailure.status]}{"correlationId" in listFailure&&listFailure.correlationId&&<p className="admin-note">Riferimento: {listFailure.correlationId}</p>}<Button variant="outline" onClick={refresh}>Ricarica</Button></AlertDescription></Alert>:pending?<TableSkeleton columns={6}/>:!rows.length?<EmptyState title={query.view==="queue"&&!choices.length?"Aggiungi il primo canale":"Nessun risultato"} description={query.view==="queue"&&!choices.length?"Registra i canali WhatsApp per iniziare a preparare le condivisioni.":"Non ci sono elementi corrispondenti ai filtri."}/>:<>
          <Table className="admin-community-table" aria-label={TITLES[query.view]}><TableHeader><TableRow>{(query.view==="queue"?["Seleziona","Annuncio","Regioni","Origine","Destinazioni","Azioni"]:query.view==="channels"?["Canale","Ambito","Stato","Azioni"]:["Annuncio","Canale","Stato","Pubblicato il","Dettagli"]).map(h=><TableHead key={h}>{h==="Seleziona"?<Checkbox aria-label="Seleziona la pagina" checked={!!queue.length&&selected.length===queue.length} onCheckedChange={selection.togglePage}/>:h}</TableHead>)}</TableRow></TableHeader><TableBody>
          {rows.map(row=><TableRow key={row.id}>{"destinations"in row?<><TableCell><Checkbox aria-label={`Seleziona: ${row.title}`} checked={selection.has(row.id)} onCheckedChange={checked=>selection.toggle(row.id,checked)}/></TableCell><TableCell><strong>{row.title}</strong><p className="admin-profile-type">{typeLabel(row.type)}</p><p className="admin-note">{communityDate(row.createdAt)}</p></TableCell><TableCell>{row.regions.join(", ")||"—"}</TableCell><TableCell>{WHATSAPP_LABELS[row.origin as keyof typeof WHATSAPP_LABELS]??"N/A"}{row.unassigned&&<p className="admin-note">Esportazione da assegnare</p>}</TableCell><TableCell><div className="admin-distribution-destinations">{row.destinations.map(d=><div key={d.channelId}><span>{d.name}</span><Status state={d.state}/></div>)}</div></TableCell><TableCell><Button size="icon-sm" variant="ghost" aria-label={`Prepara: ${row.title}`} title="Prepara messaggio" onClick={e=>open({kind:"publication",items:[queueInput(row)]},e.currentTarget)}><Send aria-hidden="true"/></Button></TableCell></>:"active"in row?<><TableCell><strong>{row.name}</strong><p className="admin-technical-text">{row.url}</p></TableCell><TableCell>{row.region??"Nazionale"}</TableCell><TableCell><Badge variant={row.active?"success":"neutral"}>{row.active?"Attivo":"Archiviato"}</Badge></TableCell><TableCell><Button size="icon-sm" variant="ghost" aria-label={`Modifica: ${row.name}`} title="Modifica canale" onClick={e=>open({kind:"channel",value:row},e.currentTarget)}><Settings aria-hidden="true"/></Button></TableCell></>:<><TableCell><strong>{row.title}</strong>{row.superseded&&<p className="admin-note">Condivisione precedente</p>}</TableCell><TableCell>{row.channelName??"Da assegnare"}</TableCell><TableCell><Status state={row.state}/>{row.confirmed&&<p className="admin-note admin-distribution-status-note">{row.manual?"Confermato senza link":"Confermato con link"}</p>}</TableCell><TableCell>{communityDate(row.postedAt)}</TableCell><TableCell><Button size="icon-sm" variant="ghost" aria-label={`Dettagli: ${row.title}`} title="Dettagli pubblicazione" onClick={e=>open({kind:"publication",items:[{recordId:row.id,...(row.announcementId?{announcementId:row.announcementId}:{}),...(row.channelId?{channelId:row.channelId}:{})}]},e.currentTarget)}><Eye aria-hidden="true"/></Button></TableCell></>}</TableRow>)}
          </TableBody></Table>
        </>}
        {result?.status==="ok"&&<Pagination offset={query.offset} more={result.data.hasMore} busy={pending} onChange={offset=>{selection.clear();router.push(distributionHref({...query,offset}),{scroll:false});}}/>}
      </CardContent></Card>
    </TabsContent></Tabs>
    {dialog?.kind==="channel"&&<ChannelEditor value={dialog.value} onClose={()=>setDialog(null)} onSaved={refresh} finalFocus={finalFocus}/>}
    {dialog?.kind==="publication"&&<DistributionDialog input={dialog.items[0]} items={dialog.items} onClose={()=>setDialog(null)} onSaved={()=>{selection.clear();refresh();}} finalFocus={finalFocus}/>}
  </div>;
}

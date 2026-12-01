import {Alert, AlertDescription} from "@/components/ui/alert";
import {Badge} from "@/components/ui/badge";
import {Card, CardContent, CardDescription, CardHeader, CardTitle} from "@/components/ui/card";
import {Empty, EmptyHeader, EmptyTitle} from "@/components/ui/empty";
import {SectionHeading} from "@/features/dashboard/components/SectionHeading";
import {requireAdminPageContext} from "@/features/dashboard/server/guard";
import {findDashboardSection} from "@/features/dashboard/sections";
import {GuardedLink} from "@/features/navigation/UnsavedChanges";
import {INTEREST_MODERATION_LABELS, isInterestId, isModerationStatus, parseInterestQueue} from "@/features/interests/contracts";
import {ModerationActions} from "@/features/interests/ModerationActions";
import {createReadClient} from "@/lib/supabase/server";

const PATH = "/manifestazioni-interesse";
const DATE = new Intl.DateTimeFormat("it-IT", {dateStyle: "medium", timeStyle: "short", timeZone: "Europe/Rome"});

export default async function InterestModerationPage({searchParams}: {
  searchParams: Promise<Record<string, string | string[] | undefined>>;
}) {
  await requireAdminPageContext();
  const params = await searchParams;
  const status = isModerationStatus(params.stato) ? params.stato : "pending";
  const cursor = isInterestId(params.prima) ? params.prima : null;
  const href = PATH + "?stato=" + status;
  const client = await createReadClient();
  const {data, error} = await client.rpc("admin_list_interests_v1", {p_status: status, p_before: cursor});
  const queue = error ? null : parseInterestQueue(data);

  return <section className="admin-page">
    <SectionHeading section={findDashboardSection("manifestazioni-interesse")!} />
    <nav aria-label="Stato delle manifestazioni" className="flex flex-wrap gap-4">
      {Object.entries(INTEREST_MODERATION_LABELS).map(([key, title]) =>
        <GuardedLink key={key} href={PATH + "?stato=" + key} prefetch={false}
          aria-current={key === status ? "page" : undefined} className="underline underline-offset-4 aria-[current=page]:font-semibold">{title}</GuardedLink>)}
    </nav>
    {!queue && <Alert variant="warning">
      <AlertDescription>Non è stato possibile caricare le manifestazioni d’interesse. Ricarica la pagina per riprovare.</AlertDescription>
    </Alert>}
    {queue && queue.items.length === 0 && <Empty className="border"><EmptyHeader><EmptyTitle>Nessuna manifestazione in questa selezione</EmptyTitle></EmptyHeader></Empty>}
    {queue && queue.items.length > 0 && <ul className="grid gap-3">
      {queue.items.map(item => <li key={item.id}>
        <Card className="wrap-anywhere">
          <CardHeader>
            <CardTitle>{item.targetTitle?.trim() || (item.targetKind === "annuncio" ? "Annuncio" : "Profilo")}</CardTitle>
            <CardDescription><time dateTime={item.createdAt}>{DATE.format(new Date(item.createdAt))}</time> · Richiesta {item.id}</CardDescription>
          </CardHeader>
          <CardContent className="grid gap-3">
            <Badge variant={status === "pending" ? "warning" : status === "approved" ? "success" : "danger"}>
              {status === "approved" && !item.decidedAt ? "Consegnata prima della moderazione" : INTEREST_MODERATION_LABELS[status]}
            </Badge>
            <dl className="grid gap-2 text-sm sm:grid-cols-2">
              <div><dt className="font-medium">Profilo mittente · {item.senderType}</dt><dd>{item.senderProfileId}</dd></div>
              <div><dt className="font-medium">Destinazione · {item.targetKind}</dt><dd>{item.targetId}</dd></div>
              {item.decidedAt && <div><dt className="font-medium">Decisa il</dt><dd><time dateTime={item.decidedAt}>{DATE.format(new Date(item.decidedAt))}</time></dd></div>}
              {item.decidedBy && <div><dt className="font-medium">ID Admin</dt><dd>{item.decidedBy}</dd></div>}
            </dl>
            {item.message && <div><strong>Messaggio</strong><p className="whitespace-pre-wrap">{item.message}</p></div>}
            {item.reason && <div><strong>Motivazione del rifiuto</strong><p className="whitespace-pre-wrap">{item.reason}</p></div>}
            {status === "pending" && <ModerationActions id={item.id} />}
          </CardContent>
        </Card>
      </li>)}
    </ul>}
    {(cursor || queue?.nextCursor) && <nav aria-label="Paginazione delle manifestazioni" className="flex flex-wrap gap-4">
      {cursor && <GuardedLink className="underline" href={href} prefetch={false}>Prima pagina</GuardedLink>}
      {queue?.nextCursor && <GuardedLink className="underline" href={href + "&prima=" + queue.nextCursor} prefetch={false}>Pagina successiva</GuardedLink>}
    </nav>}
  </section>;
}

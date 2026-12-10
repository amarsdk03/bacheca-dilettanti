"use client";

import {useState} from "react";
import {Badge} from "@/components/ui/badge";
import {Card, CardContent, CardDescription, CardHeader, CardTitle} from "@/components/ui/card";
import {Empty, EmptyHeader, EmptyTitle} from "@/components/ui/empty";
import {Field, FieldGroup, FieldLabel} from "@/components/ui/field";
import {Input} from "@/components/ui/input";
import {Select, SelectContent, SelectGroup, SelectItem, SelectTrigger, SelectValue} from "@/components/ui/select";
import {filterChanges, groupChanges, type Catalog} from "./catalog-view";

const scopes = [
  {value: "", label: "Tutti gli ambiti"},
  {value: "frontend", label: "Frontend"},
  {value: "backend", label: "Backend"},
  {value: "entrambi", label: "Frontend e backend"},
];
const types = ["Aggiunta", "Modifica", "Miglioramento", "Correzione", "Deprecazione", "Rimozione"];
const changeTypes = [{value: "", label: "Tutti i tipi"}, ...types.map(label => ({value: label.toLowerCase(), label}))];
const date = new Intl.DateTimeFormat("it-IT", {dateStyle: "long", timeZone: "UTC"});
const timestamp = new Intl.DateTimeFormat("it-IT", {dateStyle: "medium", timeStyle: "short", timeZone: "UTC"});

function Filter({id, label, options, value, onChange}: {
  id: string; label: string; options: {value: string; label: string}[]; value: string; onChange: (value: string) => void;
}) {
  return (
    <Field>
      <FieldLabel htmlFor={id}>{label}</FieldLabel>
      <Select items={options} value={value} onValueChange={next => onChange(next ?? "")}>
        <SelectTrigger id={id} className="w-full"><SelectValue /></SelectTrigger>
        <SelectContent>
          <SelectGroup>
            {options.map(option => <SelectItem key={option.value} value={option.value}>{option.label}</SelectItem>)}
          </SelectGroup>
        </SelectContent>
      </Select>
    </Field>
  );
}

function ChangeGroups({changes}: {changes: Catalog["unreleased"]}) {
  return (
    <div className="flex flex-col gap-4">
      {[...groupChanges(changes)].map(([category, items]) => (
        <div key={category} className="flex flex-col gap-2">
          <h3 className="font-medium">{category}</h3>
          <ul className="flex flex-col gap-2">
            {items.map(item => (
              <li key={item.id} className="flex flex-wrap items-baseline gap-2">
                <Badge variant="secondary">{item.type}</Badge>
                <Badge variant="outline">{item.scope === "entrambi" ? "frontend e backend" : item.scope}</Badge>
                <span>{item.text}</span>
              </li>
            ))}
          </ul>
        </div>
      ))}
    </div>
  );
}

export function VersionCatalog({catalog, capturedAt}: {catalog: Catalog; capturedAt?: string}) {
  const [search, setSearch] = useState("");
  const [scope, setScope] = useState("");
  const [type, setType] = useState("");
  const upcoming = filterChanges(catalog.unreleased, search, scope, type);
  const releases = catalog.releases
    .map(release => ({...release, changes: filterChanges(release.changes, search, scope, type, release.version)}))
    .filter(release => release.changes.length);
  const deployment = catalog.latestDeployment;

  return (
    <div className="flex flex-col gap-6">
      <Card>
        <CardHeader>
          <CardTitle><h2>{deployment ? `Ultima release Web confermata · ${deployment.version}` : "Deploy Web da confermare"}</h2></CardTitle>
          <CardDescription>
            {capturedAt && <>Registro incluso nell’artefatto Admin il <time dateTime={capturedAt}>{timestamp.format(new Date(capturedAt))} UTC</time>.</>}
          </CardDescription>
        </CardHeader>
        {deployment && <CardContent className="flex flex-col gap-1">
          <p>Confermata da {deployment.confirmedBy} il <time dateTime={deployment.confirmedAt}>{timestamp.format(new Date(deployment.confirmedAt))} UTC</time>.</p>
          <p>Revisione <code className="break-all">{deployment.revision}</code></p>
        </CardContent>}
      </Card>
      <FieldGroup className="grid gap-4 md:grid-cols-[2fr_1fr_1fr]">
        <Field>
          <FieldLabel htmlFor="version-search">Cerca nelle versioni</FieldLabel>
          <Input type="search" id="version-search" value={search} onChange={event => setSearch(event.target.value)} />
        </Field>
        <Filter id="version-scope" label="Ambito" options={scopes} value={scope} onChange={setScope} />
        <Filter id="version-type" label="Tipo di modifica" options={changeTypes} value={type} onChange={setType} />
      </FieldGroup>
      <div className="flex flex-col gap-4" aria-live="polite">
        <Card>
          <CardHeader><CardTitle><h2>In preparazione</h2></CardTitle></CardHeader>
          <CardContent>{upcoming.length ? <ChangeGroups changes={upcoming} /> : <p className="text-muted-foreground">
            {catalog.unreleased.length ? "Nessuna modifica in preparazione corrisponde ai filtri." : "Nessuna modifica in preparazione."}
          </p>}</CardContent>
        </Card>
        {!releases.length && <Empty><EmptyHeader><EmptyTitle>Nessuna versione corrisponde ai filtri.</EmptyTitle></EmptyHeader></Empty>}
        {releases.map(release => (
          <Card key={release.version}>
            <CardHeader>
              <CardTitle><h2>Versione {release.version}</h2></CardTitle>
              <CardDescription>
                {release.pushDate && <>Push del <time dateTime={release.pushDate}>{date.format(new Date(release.pushDate))}</time> · </>}
                {release.releaseDate ? <>Rilascio del <time dateTime={release.releaseDate}>{date.format(new Date(release.releaseDate))}</time></> : "Data di rilascio sconosciuta"}
                <span className="block">Fonte {release.source}</span>
              </CardDescription>
            </CardHeader>
            <CardContent><ChangeGroups changes={release.changes} /></CardContent>
          </Card>
        ))}
      </div>
    </div>
  );
}
